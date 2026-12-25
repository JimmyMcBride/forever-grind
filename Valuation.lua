local _, FG = ...
local Value = {}
FG.Value = Value

function Value.Settings(settings)
    return { marketWatch = Value.MarketEnabled(settings), ahCut = settings.ahCut, maxPriceAge = settings.maxPriceAge,
        requestedSource = settings.priceSource }
end

function Value.MarketEnabled(settings)
    if settings.marketWatch ~= nil then return settings.marketWatch end
    return settings.auctionator -- Pricing stored before the provider changed.
end

function Value.Undated(source)
    return source == "TradeSkillMaster" or source == "Auctioneer"
end

function Value.QuoteAge(days)
    if days == nil then return "Unknown" end
    if days < 1 / 24 then return string.format("%d min", math.floor(days * 1440)) end
    if days < 1 then return string.format("%.1f hours", days * 24) end
    return string.format("%.1f days", days)
end

local function nonnegative(n)
    return type(n) == "number" and n >= 0 and n < math.huge
end

-- Use Market Watch's most conservative supply band. Compare the player's
-- whole haul as well as visible stock. Neither number represents sales.
local function demand(quote, quantity, limit)
    local sales = quote.sales24h
    if not nonnegative(sales) or quote.snapshotStale then return "Unknown" end
    if (quote.snapshotTime or quote.snapshotAge) and
        (not nonnegative(quote.snapshotAge) or quote.snapshotAge > limit) then return "Unknown" end
    if sales == 0 then return "Low", "No estimated sales in 24 hours. Using vendor value." end
    if quantity > 4 * sales then return "Low", "Loot exceeds four days of estimated sales. Using vendor value." end
    if nonnegative(quote.total) and quote.total > 4 * sales then
        return "Low", "Listed supply exceeds four days of estimated sales. Using vendor value."
    end
    return "Observed"
end

function Value.QuoteIssue(quote, maxAge)
    if not quote or not nonnegative(quote.price) or quote.price == 0 then
        return quote and quote.fallback or "No cached AH quote. Using vendor value."
    elseif not nonnegative(quote.age) and not (quote.age == nil and Value.Undated(quote.source)) then
        return "Unknown quote age. Using vendor value."
    elseif quote.age and quote.age > maxAge then return "Stale quote. Using vendor value." end
end

function Value.Item(entry, settings, quote, haul)
    local vendor = entry.vendor
    if vendor == nil then return { route = "pending", reason = "Waiting for item information", pending = entry.quantity } end
    local result = { vendor = vendor * entry.quantity, route = "vendor", ah = 0, upside = 0 }
    if not Value.MarketEnabled(settings) then result.reason = "Market estimates disabled"
    elseif entry.bindingPending then result.reason = "Receipt binding unknown; vendor fallback"
    elseif not entry.auctionable then result.reason = "Bound or not auctionable"
    else result.reason = Value.QuoteIssue(quote, settings.maxPriceAge) end
    if not result.reason then
        result.demand, result.reason = demand(quote, haul or entry.quantity, settings.maxPriceAge)
        if result.demand == "Low" then return result end
        local proceeds = math.floor(quote.price * entry.quantity * (1 - settings.ahCut / 100))
        if proceeds > result.vendor then
            result.route, result.ah = "AH", proceeds
            result.upside = proceeds - result.vendor
            result.reason = "Cached AH proceeds exceed vendor value after cut"
        else result.reason = "Vendor value meets or exceeds AH proceeds" end
    end
    return result
end

function Value.Remaining(entry)
    return entry.quantity - (entry.discarded or 0) - (entry.sold or 0) - (entry.used or 0)
end

function Value.Total(record, settings, quoteProvider, source, fallback)
    local total = { discarded = 0, consumed = 0, sales = 0, baseline = 0, vendor = 0, ah = 0, projected = 0, pending = 0, quantity = 0, rows = {},
        coin = record.coin.loot + record.coin.quest, lowDemand = 0, lowDemandVendor = 0,
        unknownDemand = 0, unknownAge = 0, sources = { loot = 0, gathering = 0, quest = 0 } }
    if record.closed then
        settings = record.pricing or settings
        -- Older records predate the distinction between requested and active.
        -- Never fill that gap with the player's current selection.
        if record.pricing then
            total.requestedSource, total.fallback = settings.requestedSource, settings.fallback
            total.priceSource = settings.priceSource or (settings.marketWatch ~= nil and "Forever Market Watch" or "Auctionator")
        end
    else
        total.requestedSource, total.priceSource, total.fallback = settings.priceSource, source, fallback
    end
    local enabled = Value.MarketEnabled(settings)
    if not enabled then total.priceSource = "Vendor" end
    -- The session tracks gathering, quest and loot receipts separately.
    local haul = {}
    for _, entry in pairs(record.items) do
        if entry.auctionable and not entry.bindingPending then
            haul[entry.link] = (haul[entry.link] or 0) + Value.Remaining(entry)
        end
    end
    for _, entry in pairs(record.items) do
        local quote
        if record.closed then quote = entry.quote elseif enabled then quote = quoteProvider(entry, source) end
        local remaining = Value.Remaining(entry)
        local retained = entry
        if remaining ~= entry.quantity then
            retained = setmetatable({ quantity = remaining }, { __index = entry })
        end
        local value = Value.Item(retained, settings, quote, haul[entry.link])
        if remaining == 0 then
            value = { route = "removed", reason = "No units left to sell", vendor = 0, ah = 0, upside = 0 }
        end
        local sold = entry.proceeds or 0
        total.sales = total.sales + sold
        total.discarded = total.discarded + (entry.discardValue or 0)
        total.consumed = total.consumed + (entry.useValue or 0)
        total.quantity = total.quantity + remaining
        total.pending = total.pending + (value.pending or 0)
        total.baseline = total.baseline + (value.vendor or 0)
        total.vendor = total.vendor + (value.route ~= "AH" and value.vendor or 0)
        total.ah = total.ah + (value.ah or 0)
        if value.demand == "Low" then
            total.lowDemand = total.lowDemand + remaining
            total.lowDemandVendor = total.lowDemandVendor + value.vendor
        elseif value.route == "AH" then
            if value.demand == "Unknown" then total.unknownDemand = total.unknownDemand + remaining end
            if quote.age == nil then total.unknownAge = total.unknownAge + remaining end
        end
        local earned = value.route == "AH" and value.ah or (value.vendor or 0)
        total.sources[entry.source] = (total.sources[entry.source] or 0) + earned + sold
        total.rows[#total.rows + 1] = { entry = entry, remaining = remaining, value = value, quote = quote,
            fallback = quote and quote.fallback or total.fallback }
    end
    total.baseline = total.baseline + total.sales
    total.floor = total.coin + total.baseline
    total.projected = total.coin + total.vendor + total.ah + total.sales
    local costs = record.costs or {}
    total.gross = total.projected + total.discarded + total.consumed
    total.profit = total.projected - (costs.inventory or 0) - (costs.supplies or 0) - (costs.repairs or 0)
    total.grossHour = record.active > 0 and total.gross * 3600 / record.active or 0
    total.profitHour = record.active > 0 and total.profit * 3600 / record.active or 0
    total.xp = record.xp.combat + record.xp.quest + record.xp.other
    if record.route then
        total.kills = #record.route.kills
        total.killsHour = record.active > 0 and total.kills * 3600 / record.active or 0
        total.killsPartial = record.route.notices.legacy ~= nil
    end
    total.xpHour = record.active > 0 and total.xp * 3600 / record.active or 0
    total.goldHour = record.active > 0 and total.projected * 3600 / record.active or 0
    total.vendorHour = record.active > 0 and total.floor * 3600 / record.active or 0
    table.sort(total.rows, function(a, b)
        if (a.value.upside or 0) ~= (b.value.upside or 0) then return (a.value.upside or 0) > (b.value.upside or 0) end
        return a.entry.link < b.entry.link
    end)
    return total
end

function Value.Freeze(record, settings, quoteProvider, source, fallback)
    record.pricing = Value.Settings(settings)
    local enabled = record.pricing.marketWatch
    record.pricing.priceSource = source
    if not enabled then record.pricing.priceSource = "Vendor" end
    record.pricing.fallback = fallback
    for _, entry in pairs(record.items) do
        if enabled then entry.quote = FG.Copy(quoteProvider(entry, source)) else entry.quote = nil end
    end
end
