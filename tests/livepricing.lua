return function(H, test, eq, near)
    local MW = "Forever Market Watch"
    local function fixture()
        local w = H.native()
        local record = w:start()
        record.items = { a = { link = "item:1:0:0:0:0:0:15", itemID = 1, source = "loot", quantity = 2,
            vendor = 10, auctionable = true } }
        local q = { verified = true, ask = 100, status = "Fresh", checked = w.epoch - 60, source = "search",
            total = 12, quantity = 2, snapshotTime = w.epoch - 3600, sales24h = 8 }
        local api = { version = 1, count = 0 }
        function api.Subscribe(callback)
            api.count = api.count + 1
            api.notify = callback
            return function() api.notify = nil end
        end
        function api.GetPrice(id, link)
            eq(id, 1)
            eq(link, record.items.a.link)
            return q
        end
        w.env.ForeverMarketWatchAPI = { Pricing = api }
        w:emit("ADDON_LOADED", "ForeverMarketWatch")
        w:emit("PLAYER_LOGIN")
        return w, record, q, api
    end

    test("live Market Watch events update running and paused loot without altering closed reports", function()
        local w, record, q, api = fixture()
        local FG = w.FG
        eq(api.count, 1)
        eq(FG.PriceSource("Auto"), MW)
        local initial = FG.Totals(record)
        eq(initial.ah, 190)
        local quote = initial.rows[1].quote
        eq(quote.observation, "search"); eq(quote.sales24h, 8); eq(quote.quantity, 2)
        near(quote.age, 1 / 1440); near(quote.snapshotAge, 1 / 24)
        local last
        FG.UI.Refresh = function() last = FG.Totals(record).ah end
        q.ask = 200
        api.notify("search", 2); eq(last, nil)
        api.notify("search", 1); eq(last, 380)
        FG.Action("pause")
        q.ask, q.source = 300, "scan"
        api.notify("scan"); eq(last, 570)
        FG.Action("save")
        q.ask = 500
        last = nil
        api.notify("market"); eq(last, nil)
        eq(FG.Totals(record).ah, 570)
        eq(record.items.a.quote.observation, "scan")
        w:emit("PLAYER_LOGOUT"); eq(api.notify, nil)
    end)

    test("live Market Watch never revives an unsafe quote from raw companion data", function()
        local w, record, q, api = fixture()
        w:setMarketQuote(999)
        for key, value in pairs({ verified = false, stale = true, empty = true, allVariants = true, checked = 0 }) do
            local before = q[key]
            q[key] = value
            local totals = w.FG.Totals(record)
            eq(totals.vendor, 20)
            assert(totals.rows[1].quote.fallback)
            q[key] = before
        end
        q.checked = w.epoch - 7500
        eq(w.FG.Totals(record).vendor, 20)
        api.GetPrice = function() error("Market unavailable") end
        eq(w.FG.Totals(record).vendor, 20)
        api.version = 2
        eq(w.FG.PriceSource("Auto"), "Vendor")
    end)

    test("one refresh prices the open farm once and keeps historical reports separate", function()
        local w, record, q, api = fixture()
        local FG = w.FG
        FG.UI.OpenJournal()
        local calls, lookup = 0, api.GetPrice
        api.GetPrice = function(...) calls = calls + 1; return lookup(...) end
        q.ask = 200
        api.notify("search", 1)
        eq(calls, 1)
        eq(FG.UI.report.totals.ah, 380)
        FG.Action("save")
        FG.Action("play")
        local nextRecord = w:start()
        nextRecord.items = { a = FG.Copy(record.items.a) }
        FG.UI.Select(record)
        q.ask = 400
        api.notify("scan")
        eq(FG.UI.report.totals.ah, 380)
        eq(FG.Totals(nextRecord).ah, 760)
    end)

    test("manual provider selection suppresses Market Watch events until fallback is needed", function()
        local w, record, q, api = fixture()
        w.env.TSM_API = { GetCustomPriceValue = function() return 200 end }
        local FG = w.FG
        FG.SetPriceSource("TradeSkillMaster")
        eq(FG.Totals(record).ah, 380)
        local refreshed = false
        FG.UI.Refresh = function() refreshed = true end
        api.notify("scan"); eq(refreshed, false)
        w.env.TSM_API = nil
        api.notify("scan"); eq(refreshed, true)
        local source, reason = FG.PriceSource(FG.db.settings.priceSource)
        eq(source, MW); assert(reason:find("TradeSkillMaster"))
        eq(FG.Totals(record).ah, 190)
        FG.db.settings.marketWatch = false
        refreshed = false
        api.notify("settings"); eq(refreshed, false)
        eq(FG.Totals(record).vendor, 20)
    end)

    test("older Market Watch installations retain snapshot checks without live pricing", function()
        local w = H.native()
        w:setMarketQuote(100)
        w.env.ForeverMarketWatchAPI = { GetMarketSnapshot = function() return w.env.FMWData end }
        eq(w.FG.PriceSource("Auto"), MW)
        w.env.ForeverMarketWatchAPI.GetMarketSnapshot = function() return nil, "Wrong market" end
        eq(w.FG.PriceSource("Auto"), "Vendor")
    end)
end
