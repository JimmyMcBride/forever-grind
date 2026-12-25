local addonName, FG = ...

function FG.ItemID(link)
    return tonumber(link:match("item:(%d+)")) or C_Item.GetItemInfoInstant(link:gsub("^%[", ""):gsub("%]$", ""))
end

local MW = "Forever Market Watch"

local function LiveAPI()
    local api = ForeverMarketWatchAPI and ForeverMarketWatchAPI.Pricing
    if type(api) == "table" and api.version == 1 and type(api.GetPrice) == "function" then return api end
end

local function MarketSnapshot()
    if UnitFactionGroup("player") ~= "Alliance" then return nil, "Market Watch prices are for US Normal Alliance." end
    -- Respect the older addon's market checks when available. Never bypass
    -- the live API's market isolation by reading its raw companion data.
    if ForeverMarketWatchAPI and ForeverMarketWatchAPI.Pricing then return end
    local data = FMWData
    if ForeverMarketWatchAPI and type(ForeverMarketWatchAPI.GetMarketSnapshot) == "function" then
        local ok, result = pcall(ForeverMarketWatchAPI.GetMarketSnapshot)
        data = ok and result
    end
    if type(data) ~= "table" then return nil, "Market Watch snapshot unavailable." end
    local snapshot = data.snapshot
    if data.market ~= "US Normal Alliance" or type(data.items) ~= "table" or type(snapshot) ~= "number"
        or snapshot <= 0 or snapshot > time() + 300 then
        return nil, "No usable Market Watch snapshot. Sync the companion and reload WoW."
    end
    return data, nil, math.max(0, time() - snapshot) / 86400
end

local providers = { "Forever Market Watch", "Auctionator", "TradeSkillMaster", "Auctioneer",
    "AHDB", "Naowh Forever", "Forever Ledger" }

local function AuctionatorAPI()
    return Auctionator and Auctionator.API and Auctionator.API.v1
end

local function Available(name)
    if name == MW then return LiveAPI() ~= nil or MarketSnapshot() ~= nil end
    if name == "Auctionator" then
        local api = AuctionatorAPI()
        return api and type(api.GetAuctionPriceByItemLink) == "function" and type(api.GetAuctionAgeByItemLink) == "function"
    end
    if name == "TradeSkillMaster" then return TSM_API and type(TSM_API.GetCustomPriceValue) == "function" end
    if name == "AHDB" then
        return AuctionDB and type(AuctionDB.LastPrice) == "function" and type(AuctionDB.ViewHouse) == "function"
    end
    if name == "Naowh Forever" then return NaowhForever and type(NaowhForever.AuctionPrice) == "function" end
    if name == "Forever Ledger" then
        return ForeverLedgerAPI and ForeverLedgerAPI.version == 1 and type(ForeverLedgerAPI.GetPrice) == "function"
    end
    if name == "Auctioneer" then return AucAdvanced and AucAdvanced.API and type(AucAdvanced.API.GetMarketValue) == "function" end
end

function FG.PriceSource(preference)
    if Available(preference) then return preference end
    local fallback
    if preference and preference ~= "Auto" then fallback = preference .. " unavailable." end
    if LiveAPI() then return MW, fallback end
    local data, _, age = MarketSnapshot()
    if data and age <= FG.db.settings.maxPriceAge then return MW, fallback end
    for i = 2, #providers do
        if Available(providers[i]) then
            return providers[i], fallback or (data and "Market Watch snapshot stale." or nil)
        end
    end
    if data then return MW, fallback end
    return "Vendor", fallback or "No compatible AH source."
end

function FG.PriceOptions()
    local labels, order = { Auto = "Auto (" .. FG.PriceSource("Auto") .. ")" }, { "Auto" }
    for _, name in ipairs(providers) do
        if Available(name) then
            labels[name] = name
            order[#order + 1] = name
        end
    end
    return labels, order
end

function FG.SetPriceSource(name)
    FG.db.settings.priceSource = name
    FG.Changed()
    FG.UI.Refresh()
end

local function Age(timestamp)
    timestamp = FG.Plain(timestamp)
    if type(timestamp) == "number" and timestamp > 0 and timestamp <= time() + 300 then
        return math.max(0, time() - timestamp) / 86400
    end
end

local function Lookup(entry, source)
    if source == "Auctionator" then
        local api = AuctionatorAPI()
        return api.GetAuctionPriceByItemLink(addonName, entry.link), api.GetAuctionAgeByItemLink(addonName, entry.link)
    elseif source == "Auctioneer" then
        return (AucAdvanced.API.GetMarketValue(entry.link))
    end
    local id = entry.itemID or FG.ItemID(entry.link)
    if not id then return end
    if source == "TradeSkillMaster" then
        return (TSM_API.GetCustomPriceValue("first(DBMinBuyout, DBMarket)", "i:" .. id))
    elseif source == "AHDB" then
        local point = AuctionDB:LastPrice(id, AuctionDB:ViewHouse())
        if point then return point[2], Age(point[1]) end
    elseif source == "Naowh Forever" then
        local price, timestamp = NaowhForever.AuctionPrice(id)
        return price, Age(timestamp)
    elseif source == "Forever Ledger" then
        local price, _, _, timestamp = ForeverLedgerAPI.GetPrice(id)
        return price, Age(timestamp)
    end
end

local function MarketQuote(entry)
    local id = entry.itemID or FG.ItemID(entry.link)
    local api = LiveAPI()
    local q
    if api then
        local link = entry.link
        q = api.GetPrice(id, link and link:find("item:%d+") and link or nil)
    else
        local data = MarketSnapshot()
        local item = data and data.items[id]
        if not item then return nil end
        q = { source = "snapshot", checked = data.snapshot, marketLabel = data.market,
            ask = item.ask, total = item.listed, snapshotTime = data.snapshot, sales24h = item.vol24 }
    end
    if type(q) ~= "table" then return { source = MW, fallback = "No Market Watch quote" } end
    local quote = { source = MW, observation = q.source, age = Age(q.checked), snapshotAge = Age(q.snapshotTime) }
    for _, key in ipairs({ "checked", "status", "marketLabel", "verified", "quantity", "total", "limited",
        "gap", "stale", "empty", "lastKnown", "allVariants", "snapshotTime", "snapshotStale", "sales24h" }) do
        quote[key] = FG.Plain(q[key])
    end
    local ask = FG.Plain(q.ask)
    if api and not quote.verified then quote.fallback = "Market unverified"
    elseif quote.allVariants then quote.fallback = "No exact variant price"
    elseif quote.empty then quote.fallback = "No active listings"
    elseif quote.stale or quote.status == "Stale" then quote.fallback = "Stale Market Watch quote"
    elseif type(ask) ~= "number" or not (ask >= 1 and ask < math.huge) then quote.fallback = "No Market Watch price"
    elseif not quote.age then quote.fallback = "Unknown quote age"
    else quote.price = math.floor(ask) end
    return quote
end

function FG.Quote(entry, source)
    if not FG.db.settings.marketWatch then return end
    source = source or FG.PriceSource(FG.db.settings.priceSource)
    if source == "Vendor" then return end
    if source == MW then
        local ok, quote = pcall(MarketQuote, entry)
        if ok then return quote end
        return { source = MW, fallback = "Market Watch lookup failed" }
    end
    local ok, price, age = pcall(Lookup, entry, source)
    if not ok then return { source = source, fallback = source .. " lookup failed" } end
    price, age = FG.Plain(price), FG.Plain(age)
    if type(price) ~= "number" or not (price >= 1 and price < math.huge) then return end
    if not FG.Value.Undated(source) and (type(age) ~= "number" or not (age >= 0 and age < math.huge)) then
        return { source = source, fallback = "Unknown quote age. Using vendor value." }
    end
    return { price = math.floor(price), age = age, source = source }
end

function FG.MarketStatus()
    local settings = FG.db.settings
    if not settings.marketWatch then return "AH estimates disabled." end
    local source, fallback = FG.PriceSource(settings.priceSource)
    local note = fallback and fallback .. " " or ""
    if source == "Vendor" then return note .. "Using vendor estimates." end
    if FG.Value.Undated(source) then return note .. "Quote age unknown. Age limit does not apply." end
    local limit = FG.Value.QuoteAge(settings.maxPriceAge)
    if source == MW and LiveAPI() then
        return note .. "Live · Vendor fallback for missing or stale prices. Limit " .. limit .. "."
    elseif source == MW then
        local data, reason, age = MarketSnapshot()
        if not data then return reason end
        return note .. data.market .. " · Snapshot " .. FG.Value.QuoteAge(age) .. " old"
            .. (age > settings.maxPriceAge and " (stale, using vendor)." or ".")
    end
    if source == "Auctionator" then note = note .. "Scan to refresh. Ages in whole days. " end
    return note .. "Vendor fallback after " .. limit .. "."
end

-- One quote per link per journal refresh, even when several farms share loot.
function FG.JournalPrices()
    local settings = FG.db.settings
    local source = FG.PriceSource(settings.priceSource)
    if not settings.marketWatch or source == "Vendor" then return end
    local quotes = {}
    local function quoteFor(entry)
        if quotes[entry.link] == nil then quotes[entry.link] = FG.Quote(entry, source) or false end
        return quotes[entry.link] or nil
    end
    local function lookup(entry)
        if not entry.auctionable or entry.bindingPending or FG.Value.Remaining(entry) <= 0 then return end
        return quoteFor(entry)
    end
    local function reprice(record)
        local pricing = FG.Value.Settings(settings)
        if record.pricing then pricing.ahCut = record.pricing.ahCut or pricing.ahCut end
        -- Reuse live valuation without touching the saved receipts or their quotes.
        local replay = { items = {}, active = record.active, coin = record.coin, xp = record.xp }
        for key, entry in pairs(record.items) do
            -- Older bag scans missed reagents. Only infer eligibility for items that never bind.
            if entry.bindingPending and not entry.receiptBound and select(14, C_Item.GetItemInfo(entry.link)) == 0 then
                entry = setmetatable({ bindingPending = false, auctionable = true }, { __index = entry })
            end
            replay.items[key] = entry
        end
        local total = FG.Value.Total(replay, pricing, lookup, source)
        for _, row in ipairs(total.rows) do
            if row.remaining > 0 and (row.entry.bindingPending or (row.entry.auctionable and not row.value.demand)) then
                return total.goldHour, true
            end
        end
        return total.goldHour, false
    end
    return reprice, quoteFor
end

local unsubscribe
function FG.WatchPrices(enabled)
    if not enabled then
        if unsubscribe then pcall(unsubscribe) end
        unsubscribe = nil
        return
    end
    local api = LiveAPI()
    if unsubscribe or not api or type(api.Subscribe) ~= "function" then return end
    local ok, cancel = pcall(api.Subscribe, function(_, id)
        local record, settings = FG.character.current, FG.db.settings
        if not settings.marketWatch or FG.PriceSource(settings.priceSource) ~= MW then return end
        local ui = FG.UI
        if ui.journal:IsShown() and ((ui.reportVisible and ui.selected.closed)
            or (not ui.reportVisible and ui.tab ~= "current")) then
            FG.Changed()
            FG.UI.Refresh()
            return
        end
        if not record or record.closed then return end
        for _, entry in pairs(record.items) do
            if not id or (entry.itemID or FG.ItemID(entry.link)) == id then
                FG.Changed()
                FG.UI.Refresh()
                return
            end
        end
    end)
    if ok and type(cancel) == "function" then unsubscribe = cancel end
end
