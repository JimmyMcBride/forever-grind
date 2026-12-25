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

    test("journal compares current prices with frozen net and sorts without an active farm", function()
        local w, record, q, api = fixture()
        local FG, U = w.FG, w.FG.UI
        FG.Action("save")
        record.active, record.coin.loot = 3600, 1000
        local other = FG.Copy(record)
        other.id, other.items, other.coin.loot = "other", {}, 1400
        FG.db.saved[2] = other
        FG.db.settings.ahCut = 15
        U.OpenJournal(); U.Select(nil); U.sort = "nowHour"; U.RefreshJournal()
        eq(U.rows[1].record, other)
        q.ask = 1000
        api.notify("search", 1)
        local row = U.rows[1]
        eq(row.record, record); eq(row.gold:GetText(), "0.12g")
        eq(row.now:GetText(), "0.29g"); eq(row.delta:GetText(), "+0.17g")
        q.ask = 5
        api.notify("scan")
        eq(U.rows[2].record, record); eq(U.rows[2].now:GetText(), "0.10g")
        eq(U.rows[2].delta:GetText(), "-0.02g")
        q.stale = true
        api.notify("scan")
        eq(U.rows[2].now:GetText(), "0.10g*")
        eq(record.items.a.quote.price, 100); eq(FG.Totals(record).goldHour, 1190)
        FG.db.settings.marketWatch = false
        U.RefreshJournal()
        eq(row.now:GetText(), "—"); eq(row.delta:GetText(), "")
    end)

    test("unsaved projection reprices never-binding materials but preserves sold units and unknown gear", function()
        local w, record, q = fixture()
        local a = record.items.a
        a.auctionable, a.bindingPending, a.sold, a.proceeds = false, true, 1, 50
        w.FG.Action("stop")
        record.active = 1800
        local U = w.FG.UI
        U.OpenJournal(); U.tab = "temporary"; U.Select(nil)
        q.ask = 1000
        U.RefreshJournal()
        eq(U.rows[1].now:GetText(), "0.20g")
        eq(w.FG.Totals(record).goldHour, 120); eq(a.bindingPending, true)
        w.items[1].binding = 2
        U.RefreshJournal()
        eq(U.rows[1].now:GetText(), "0.01g*")
    end)

    test("closed report compares AH unit prices independently of stack size and vendor floor", function()
        local w, record, q, api = fixture()
        local FG, U = w.FG, w.FG.UI
        FG.Action("save")
        record.active = 1800
        q.ask = 200
        U.OpenJournal(); U.Select(record); U.RefreshJournal()
        local R = U.report
        eq(R.metrics.nowHour:GetText(), FG.Money(760))
        eq(R.metrics.goldHour:GetText(), FG.Money(380))
        R:SetTab("loot")
        eq(R.labels.loot1Change:GetText(), "+0g 01s 00c")
        R.lootRows[1].scripts.OnClick()
        assert(R.itemLabels.comparison:GetText():find("0g 02s 00c", 1, true))
        q.ask = 5
        api.notify("search", 1)
        eq(R.labels.loot1Change:GetText(), "-0g 00s 95c")
        eq(R.metrics.nowHour:GetText(), FG.Money(40))
        q.ask = 100
        api.notify("scan")
        eq(R.labels.loot1Change:GetText(), "Unchanged")
        q.stale = true
        api.notify("scan")
        eq(R.labels.loot1Change:GetText(), "—")
        eq(R.metrics.nowHour:GetText(), FG.Money(40) .. "*")
        eq(record.items.a.quote.price, 100)
        eq(R.metrics.goldHour:GetText(), FG.Money(380))
        FG.db.settings.marketWatch = false
        U.RefreshJournal()
        eq(R.metrics.nowHour:GetText(), "—")
    end)

    test("unsaved loot compares by link even when current price order reverses", function()
        local w = H.native()
        local r = w:start()
        w:setMarketQuote(200)
        local prices = w.env.FMWData.items
        prices[2] = { ask = 100 }
        for i = 1, 3 do
            r.items[i] = { link = "item:" .. i, source = "loot", quantity = 1, vendor = 10, auctionable = true }
        end
        w.FG.Action("stop")
        prices[1].ask, prices[2].ask, prices[3] = 50, 300, { ask = 500 }
        local U = w.FG.UI
        U.OpenJournal(); U.Select(r); U.report:SetTab("loot")
        local labels = U.report.labels
        eq(labels.loot1Change:GetText(), "-0g 01s 50c")
        eq(labels.loot2Change:GetText(), "+0g 02s 00c")
        eq(labels.loot3Change:GetText(), "—")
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
