return function(H, test, eq, near)
    local market = "Forever Market Watch"
    local function item(link, quantity, vendor, source)
        return { link = link, source = source or "loot", quantity = quantity, vendor = vendor, auctionable = true }
    end

    test("coin plus vendor floor includes low-demand units once and excludes pending loot", function()
        local w = H.world()
        local record = w:start()
        record.active = 1800
        record.coin = { loot = 25, quest = 75 }
        record.items = {
            item("item:1", 5, 20), item("item:2", 2, 30, "gathering"), item("item:3", 1, 0, "quest"),
            item("item:4", 11, nil),
        }
        local function quote(entry)
            return { source = market, price = 100, age = 0, sales24h = entry.link == "item:2" and 3 or 0 }
        end
        local total = w.FG.Value.Total(record, w.db.settings, quote, market)
        eq(total.coin, 100); eq(total.baseline, 160); eq(total.floor, 260)
        eq(total.lowDemand, 6); eq(total.lowDemandVendor, 100); eq(total.vendor, 100)
        eq(total.quantity, 19); eq(total.pending, 11); eq(total.ah, 190)
        eq(total.projected, 390); eq(total.projected, total.floor + total.rows[1].value.upside)
        eq(total.sources.loot, 100); eq(total.sources.gathering, 190); eq(total.sources.quest, 0)
        near(total.goldHour, 780); near(total.vendorHour, 520)
    end)

    test("four days is the supply boundary and a repeated haul uses all eligible copies", function()
        local w = H.world()
        local record = w:start()
        record.active = 0
        record.items = { item("item:1", 4, 5), item("item:1", 4, 5, "quest") }
        local q = { price = 100, age = 0, sales24h = 2, total = 8 }
        local function total() return w.FG.Value.Total(record, w.db.settings, function() return q end, market) end
        eq(total().ah, 760); eq(total().rows[1].value.demand, "Observed")
        q.total = 9
        eq(total().lowDemand, 8); eq(total().projected, 40); eq(total().vendorHour, 0)
        q.total = 1
        record.items[2].quantity = 5
        eq(total().lowDemand, 9); eq(total().goldHour, 0)
        record.items[2].auctionable = false
        eq(total().lowDemand, 0); eq(total().ah, 380); eq(total().vendor, 25)
        record.items[2].auctionable = true
        record.items[2].link = "item:2"
        eq(total().lowDemand, 0)
    end)

    test("missing, stale and invalid sales data never imply zero demand", function()
        local w = H.world()
        local record = w:start()
        record.items = { item("item:1", 2, 5) }
        for _, q in ipairs({
            { price = 100, source = "Auctioneer" }, { price = 100, age = 0, total = 99999 },
            { price = 100, age = 0, sales24h = -1 },
            { price = 100, age = 0, sales24h = 0, snapshotStale = true },
            { price = 100, age = 0, sales24h = 0, snapshotTime = -1 },
            { price = 100, age = 0, sales24h = 0, snapshotAge = 3 / 24 },
        }) do
            local t = w.FG.Value.Total(record, w.db.settings, function() return q end, q.source or market)
            eq(t.ah, 190); eq(t.unknownDemand, 2); eq(t.lowDemand, 0)
            eq(t.unknownAge, q.age and 0 or 2); eq(t.rows[1].value.demand, "Unknown")
        end
    end)

    test("freezing retains requested provider, actual fallback, quote and demand independently", function()
        local w = H.world()
        local record = w:start()
        record.items = { item("item:1", 3, 5), item("item:2", 2, 2) }
        local q = { source = market, price = 900, sales24h = 0, age = 0.01, observation = "scan" }
        local empty = { source = market, empty = true, fallback = "No listings" }
        local function provider(entry) return entry == record.items[1] and q or empty end
        w.db.settings.priceSource = "Auctionator"
        local V = w.FG.Value
        V.Freeze(record, w.db.settings, provider, market, "Auctionator unavailable")
        record.closed = true
        q.sales24h, q.price, q.observation, empty.fallback = 100, 1, "search", nil
        w.db.settings.priceSource = "Auto"
        local t = V.Total(record, w.db.settings, function() error("cannot refetch") end, "Other", "Changed")
        eq(t.requestedSource, "Auctionator"); eq(t.priceSource, market); eq(t.fallback, "Auctionator unavailable")
        eq(t.rows[1].fallback, t.fallback); eq(t.rows[1].quote.observation, "scan")
        eq(t.rows[2].fallback, "No listings"); eq(t.rows[2].value.reason, "No listings")
        eq(t.lowDemand, 3); eq(t.projected, 19); eq(t.ah, 0)
    end)

    test("legacy reports preserve actual provider without inventing a historical request", function()
        local w = H.world()
        local record = w:start()
        record.closed = true
        record.pricing = { auctionator = true, maxPriceAge = 3, ahCut = 5 }
        record.items = { item("item:1", 1, 5) }
        record.items[1].quote = { source = "Auctionator", price = 100, age = 1 }
        local t = w.FG.Value.Total(record, w.db.settings, function() error("cannot refetch") end, market)
        eq(t.priceSource, "Auctionator"); eq(t.requestedSource, nil); eq(t.projected, 95)
        eq(record.pricing.requestedSource, nil)
    end)
end
