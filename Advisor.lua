local _, FG = ...
local Advisor, Inventory = {}, FG.Inventory
FG.Advisor = Advisor
local offers, marks = {}, {}
local open, dirty, elapsed = false, false, 0

local function Fits(bagFamily, itemFamily)
    return bagFamily == 0 or (itemFamily and bit.band(bagFamily, itemFamily) ~= 0)
end

local function Eligible(item)
    local quest = C_Container.GetContainerItemQuestInfo and C_Container.GetContainerItemQuestInfo(item.bag, item.slot)
    if not quest or quest.isQuestItem or (quest.questID and quest.questID > 0) or quest.isActive or item.locked or item.bound ~= false
        or FG.db.settings.protected[item.itemID] or item.itemID == 6948 then return end
    local price, quality, class, binding, _, equip, subclass = Inventory.Price(item, item.quantity)
    if not price or quality >= 3 or binding == 1 or binding == 4 then return end
    -- Exclude utility items and profession tools. Only poor equipment is disposable.
    local junkGear = quality == 0 and (class == 4 or (class == 2 and subclass ~= 20))
    if not junkGear then
        if class ~= 0 and class ~= 7 and not (quality == 0 and class == 15) then return end
        if equip and equip ~= "" and equip ~= "INVTYPE_NON_EQUIP_IGNORE" then return end
    end
    if C_Item.GetItemSpell and class ~= 0 and C_Item.GetItemSpell(item.link) then return end
    return price
end

local function Compare(slot, items, bags)
    local link = GetLootSlotLink(slot)
    local _, _, quantity, _, _, locked, quest, questID = GetLootSlotInfo(slot)
    if not link or locked or quest or (questID and questID > 0) or not quantity or quantity <= 0 then return end
    local loot = { link = link, itemID = FG.ItemID(link), quantity = quantity, bound = false }
    local price, _, class, binding, stack, _, _, route = Inventory.Price(loot, quantity)
    if not price or class == 12 or binding == 4 or quantity > stack then return end
    local family = C_Item.GetItemFamily and C_Item.GetItemFamily(link)
    for _, bag in pairs(bags) do
        if bag.free > 0 and (not family or Fits(bag.family, family)) then return end
    end
    local room = 0
    loot.key, loot.price, loot.route, loot.options, loot.count = Inventory.Key(link), price, route, {}, 0
    for _, item in ipairs(items) do
        if item.itemID == loot.itemID then
            room = room + math.max(0, stack - item.quantity)
        elseif Fits(bags[item.bag].family, family) then
            if item.price == nil then item.price = Eligible(item) or false end
            if item.price and price - item.price >= math.max(1, FG.db.settings.minGain * 100) then
                loot.options[item.bag .. ":" .. item.slot] = item
                loot.count = loot.count + 1
                if not loot.best or item.price < loot.best.price then loot.best = item end
            end
        end
    end
    if room < quantity and loot.best then return loot end
end

function Advisor.Build()
    offers = {}
    if not FG.db.settings.advisor or not C_Container.GetContainerNumFreeSlots then return end
    local bags = {}
    for bag = 0, NUM_BAG_SLOTS or 4 do
        local free, family = C_Container.GetContainerNumFreeSlots(bag)
        if not free or (free > 0 and (family or 0) == 0) then return end
        bags[bag] = { free = free, family = family or 0 }
    end
    local _, items = Inventory.Scan()
    for slot = 1, GetNumLootItems() do offers[slot] = Compare(slot, items, bags) end
end

function Advisor.Offers(key)
    local matches = {}
    for _, offer in pairs(offers) do
        for _, item in pairs(offer.options) do
            if item.key == key then matches[offer.key] = { quantity = offer.quantity, price = offer.price } end
        end
    end
    if next(matches) then return matches end
end

local function Mark(button, best)
    local edges = marks[button]
    if not edges then
        edges = {}
        for _, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
            local edge = button:CreateTexture(nil, "OVERLAY", nil, 7)
            if side == "TOP" or side == "BOTTOM" then
                edge:SetPoint(side .. "LEFT"); edge:SetPoint(side .. "RIGHT"); edge:SetHeight(3)
            else
                edge:SetPoint("TOP" .. side); edge:SetPoint("BOTTOM" .. side); edge:SetWidth(3)
            end
            edges[#edges + 1] = edge
        end
        marks[button] = edges
    end
    for _, edge in ipairs(edges) do
        if best then edge:SetColorTexture(1, 0.76, 0.08, 0.8 + 0.2 * math.sin(GetTime() * 6))
        else edge:SetColorTexture(0.1, 1, 0.48, 0.96) end
        edge:Show()
    end
end

local function Clear()
    for _, edges in pairs(marks) do for _, edge in ipairs(edges) do edge:Hide() end end
end

local function Bags(callback)
    if ContainerFrameUtil_EnumerateContainerFrames then
        for _, frame in ContainerFrameUtil_EnumerateContainerFrames() do
            if frame:IsShown() and frame.EnumerateValidItems then
                for _, button in frame:EnumerateValidItems() do callback(button, button:GetBagID(), button:GetID()) end
            end
        end
    else
        for i = 1, NUM_CONTAINER_FRAMES or 13 do
            local frame = _G["ContainerFrame" .. i]
            if frame and frame:IsShown() then
                for slot = 1, frame.size or C_Container.GetContainerNumSlots(frame:GetID()) do
                    local button = _G["ContainerFrame" .. i .. "Item" .. slot]
                    if button then callback(button, frame:GetID(), button:GetID()) end
                end
            end
        end
    end
end

local function Draw()
    Clear()
    local hovered
    local function Visit(button, slot)
        local offer = offers[slot]
        if offer and button:IsVisible() then
            Mark(button)
            if button:IsMouseOver() then hovered = offer end
        end
    end
    if LootFrame and LootFrame.ScrollBox and LootFrame.ScrollBox.ForEachFrame then
        LootFrame.ScrollBox:ForEachFrame(function(row)
            if row.Item and row.GetSlotIndex then Visit(row.Item, row:GetSlotIndex()) end
        end)
    else
        for i = 1, LOOTFRAME_NUMBUTTONS or 4 do
            local button = _G["LootButton" .. i]
            if button then Visit(button, button.slot or button:GetID()) end
        end
    end
    if hovered then
        Bags(function(button, bag, slot)
            local item = hovered.options[bag .. ":" .. slot]
            if item then Mark(button, item == hovered.best) end
        end)
    end
end

-- Native loot rows rebuild their tooltip on update. Append after SetLootItem
-- so Blizzard retains ownership and clears our lines with the original ones.
function Advisor.Install()
    if not GameTooltip.SetLootItem then return end
    hooksecurefunc(GameTooltip, "SetLootItem", function(tooltip, slot)
        local loot = offers[slot]
        if not loot or dirty or not open or GetLootSlotLink(slot) ~= loot.link then return end
        local best = loot.best
        tooltip:AddLine("Loot Advisor  •  " .. FG.Money(loot.price) .. " (" .. loot.route .. ")", 0.3, 1, 0.6)
        tooltip:AddLine("Replace " .. best.link .. " x" .. best.quantity .. "  •  " .. FG.Money(best.price), 1, 0.8, 0.2, true)
        tooltip:AddLine("Gain +" .. FG.Money(loot.price - best.price) .. "  •  " .. loot.count .. " cheaper slot(s)", 0.3, 1, 0.6)
        tooltip:Show()
    end)
end

function Advisor.Refresh()
    dirty = true
end

function Advisor.Event(event)
    if event == "LOOT_CLOSED" then
        open, offers = false, {}
        Clear()
    elseif event == "LOOT_OPENED" then open, dirty = true, true
    elseif event == "MODIFIER_STATE_CHANGED" and IsAltKeyDown() and IsControlKeyDown() then
        if Advisor.chord then return end
        Advisor.chord = true
        Bags(function(button, bag, slot)
            if button:IsMouseOver() then
                local info = C_Container.GetContainerItemInfo(bag, slot)
                if info and info.itemID and info.hyperlink then
                    local protected = FG.db.settings.protected
                    protected[info.itemID] = not protected[info.itemID] or nil
                    print("Loot Advisor " .. (protected[info.itemID] and "protected " or "unprotected ") .. info.hyperlink)
                    dirty = true
                end
            end
        end)
    elseif event == "MODIFIER_STATE_CHANGED" then Advisor.chord = nil
    elseif event == "BAG_UPDATE_DELAYED" or event == "LOOT_SLOT_CLEARED" or event == "GET_ITEM_INFO_RECEIVED" then dirty = true end
end

function Advisor.Update(delta)
    if not open then return end
    elapsed = elapsed + delta
    if elapsed < 0.08 then return end
    elapsed = 0
    if dirty then
        dirty = false
        Advisor.Build()
        if not next(offers) then
            Clear()
        end
    end
    if next(offers) then Draw() end
end
