return function(H, test, eq, near)
local function stack(id, n)
    return { itemID = id, hyperlink = "item:" .. id, stackCount = n, isBound = false }
end

local function scenario()
    local w = H.native()
    local e = w.env
    w.items[2], w.items[3] = { vendor = 100, binding = 0 }, { vendor = 30, binding = 0 }
    w.bags = { stack(1, 2), stack(3, 1) }
    w.loot = { { link = "item:2", quantity = 1, source = "Creature-1" } }
    e.C_Container.GetContainerNumFreeSlots = function() return 0, 0 end
    e.C_Container.GetContainerItemQuestInfo = function() return { isQuestItem = false } end
    function w:delete(id)
        e.GetCursorInfo = function() return "item", id, "item:" .. id end
        self:emit("DELETE_ITEM_CONFIRM", "Item " .. id)
        e.DeleteCursorItem()
    end
    function w:receipt(id, quantity)
        local r, entry = self.FG.model:Item("item:" .. id, quantity, "loot")
        self.FG.LoadItem(r, entry)
        return entry
    end
    return w, w.FG, e
end

test("Advisor highlights full stacks, one cheapest slot, tooltip and clears on leave and close while armed", function()
    local w, FG, e = scenario()
    local loot = e.CreateFrame("Button")
    loot.IsMouseOver = function() return true end
    e.LootFrame = { ScrollBox = { ForEachFrame = function(_, visit)
        visit({ Item = loot, GetSlotIndex = function() return 1 end })
    end } }
    local first, second = e.CreateFrame("Button"), e.CreateFrame("Button")
    e.ContainerFrame1 = e.CreateFrame("Frame")
    e.ContainerFrame1.size = 2
    e.ContainerFrame1.GetID = function() return 0 end
    e.ContainerFrame1Item1, e.ContainerFrame1Item2 = first, second
    first.GetID = function() return 1 end
    second.GetID = function() return 2 end
    local function edge(parent)
        for _, frame in ipairs(w.frames) do if frame.parent == parent and frame.color then return frame end end
    end
    w:emit("LOOT_OPENED"); w:advance(0.1)
    eq(edge(loot).color[2], 1); eq(edge(first).color[1], 1); eq(edge(second).color[2], 1)
    e.GameTooltip:SetLootItem(1)
    e.GameTooltip:SetLootItem(1)
    eq(#e.GameTooltip.lines, 3)
    assert(e.GameTooltip.lines[3]:find("80c")); eq(FG.character.current, nil)
    loot.IsMouseOver = function() return false end
    w:advance(0.1); eq(edge(first):IsShown(), false); eq(edge(loot):IsShown(), true)
    w:emit("LOOT_CLOSED"); eq(edge(loot):IsShown(), false)
end)

test("Advisor skips free bags, stack room, protected, quest, bound, unknown and unprofitable items", function()
    local w, FG, e = scenario()
    local function offered()
        FG.Advisor.Build()
        return FG.Advisor.Offers("item:1") ~= nil
    end
    eq(offered(), true)
    w.bags[1].stackCount = 10; eq(offered(), false)
    w.bags[1].stackCount = 2; w.bags[2] = stack(2, 19); eq(offered(), false)
    w.bags[2].stackCount = 20; eq(offered(), true)
    FG.db.settings.minGain = 1; eq(offered(), false)
    FG.db.settings.minGain = 0; FG.db.settings.protected[1] = true; eq(offered(), false)
    FG.db.settings.protected[1] = nil; w.bags[1].isBound = true; eq(offered(), false)
    w.bags[1].isBound = false; w.items[1].vendor = nil; eq(offered(), false)
    w.items[1].vendor = 10; e.C_Container.GetContainerItemQuestInfo = function() return { questID = 42 } end
    eq(offered(), false)
    e.C_Container.GetContainerItemQuestInfo = function() return {} end
    e.C_Container.GetContainerNumFreeSlots = function() return 1, 0 end; eq(offered(), false)
end)

test("Advisor applies fresh AH estimates to the outgoing stack and falls back on stale data", function()
    local w, FG = scenario()
    w:setMarketQuote(100, 1); FG.Advisor.Build(); eq(FG.Advisor.Offers("item:1"), nil)
    w:setMarketQuote(100, 4); FG.Advisor.Build(); assert(FG.Advisor.Offers("item:1"))
end)

test("Confirmed mixed-stack swap counts receipt once and separates starting inventory", function()
    local w, FG = scenario()
    local r = w:start()
    local old = w:receipt(1, 1)
    w:emit("LOOT_OPENED"); w:advance(0.1)
    w:delete(1); w.bags[1] = stack(2, 1)
    w:emit("BAG_UPDATE_DELAYED"); w:receipt(2, 1); w:advance(0.3)
    r.active = 3600
    local t = FG.Totals(r)
    eq(old.quantity, 1); eq(old.discarded, 1); eq(t.gross, 110); eq(t.projected, 100)
    eq(t.goldHour, 100); eq(t.vendorHour, 100); eq(t.profitHour, 90)
    eq(r.costs.units, 2); eq(r.costs.slots, 1); eq(r.costs.swaps, 1)
    eq(r.costs.replacement - r.costs.replaced, 80)
    FG.UI.Refresh(); assert(FG.UI.gold:GetText():find("Net/h"))
    FG.Action("save"); w:setMarketQuote(200, 0)
    eq(FG.Totals(r).projected, 100); eq(FG.Totals(r).profit, 90)
end)

test("Partial destruction reprices only retained units and no slot is freed", function()
    local w, FG = scenario()
    local r = w:start(); w:receipt(1, 2); w:delete(1)
    w.bags[1].stackCount = 1; w:emit("BAG_UPDATE_DELAYED"); w:advance(0.25)
    w:setMarketQuote(100, 1)
    local t = FG.Totals(r)
    eq(t.ah, 95); eq(t.discarded, 10); eq(t.quantity, 1); eq(t.gross, 105)
    eq(r.costs.slots, 0); eq(t.floor, 10)
end)

test("Cursor cancellation, bag moves, unexplained losses and paused activity never imply destruction", function()
    local w, FG, e = scenario()
    local r = w:start(); w:receipt(1, 2)
    w:emit("DELETE_ITEM_CONFIRM", "Item 1"); e.ClearCursor()
    w.bags[1], w.bags[2] = w.bags[2], w.bags[1]
    w:emit("BAG_UPDATE_DELAYED"); w:advance(0.3); eq(r.warnings.removal, nil)
    table.remove(w.bags); w:emit("BAG_UPDATE_DELAYED"); w:advance(0.3)
    assert(r.warnings.removal); eq(FG.Totals(r).projected, 20)
    FG.Action("pause"); w:delete(3); w.bags = {}; w:emit("BAG_UPDATE_DELAYED")
    FG.Action("play"); w:advance(0.3); eq(r.costs, nil)
end)

test("Successful consumable spell with loss expenses each unit once and supports negative profit", function()
    local w, FG, e = scenario()
    local r = w:start(); w:receipt(1, 1)
    e.C_Item.GetItemSpell = function() return "Drink", 42 end
    for i = 1, 2 do
        w:emit("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 42)
        if i == 1 then w.bags[1].stackCount = 1 else table.remove(w.bags, 1) end
        w:emit("BAG_UPDATE_DELAYED"); w:advance(0.25)
    end
    local t = FG.Totals(r)
    eq(t.consumed, 10); eq(t.projected, 0); eq(t.gross, 10); eq(t.profit, -10)
    eq(FG.Money(t.profit), "-0g 00s 10c")
end)

test("Vendor sale replaces AH estimate, buyback restores it, repairs only reduce profit", function()
    local w, FG, e = scenario()
    local r = w:start(); w:setMarketQuote(100, 0); w:receipt(1, 2)
    local money, repair, sold = 500, 50, 0
    e.GetMoney = function() return money end
    e.GetRepairAllCost = function() return repair end
    e.GetNumBuybackItems = function() return sold end
    e.GetBuybackItemLink = function() return "item:1" end
    e.GetBuybackItemInfo = function() return "Item 1", nil, 20, 2 end
    w:emit("MERCHANT_SHOW"); sold, money = 1, 520; table.remove(w.bags, 1)
    w:emit("BAG_UPDATE_DELAYED"); w:advance(0.3)
    eq(FG.Totals(r).sales, 20); eq(FG.Totals(r).projected, 20)
    sold, money = 0, 500; table.insert(w.bags, stack(1, 2))
    w:emit("BAG_UPDATE_DELAYED"); w:advance(0.3)
    eq(FG.Totals(r).projected, 190)
    repair, money = 0, 450; w:emit("PLAYER_MONEY"); w:emit("MERCHANT_CLOSED")
    eq(FG.Totals(r).profit, 140); eq(FG.Totals(r).projected, 190)
end)

test("Delayed bag changes still match deletion and cannot leak into the next session", function()
    local w, FG = scenario()
    local r = w:start(); w:receipt(1, 2); w:delete(1)
    w:advance(0.5); table.remove(w.bags, 1); w:emit("BAG_UPDATE_DELAYED")
    FG.Action("stop"); eq(FG.Totals(r).discarded, 20)
    FG.Action("play"); local nextRecord = w:start(); w:advance(0.4)
    eq(nextRecord.costs, nil); eq(FG.Totals(nextRecord).projected, 0)
end)

test("Reopening different loot never credits an earlier swap", function()
    local w, FG = scenario()
    local r = w:start(); w:emit("LOOT_OPENED"); w:advance(0.1); w:delete(1)
    table.remove(w.bags, 1); w:emit("BAG_UPDATE_DELAYED"); w:advance(0.3)
    w:emit("LOOT_CLOSED"); w:emit("LOOT_OPENED"); w:receipt(2, 1)
    eq(r.costs.swaps, 0); eq(FG.Totals(r).profit, 80)
end)
end
