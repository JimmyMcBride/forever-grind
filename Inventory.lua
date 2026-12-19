local _, FG = ...
local Inventory = {}
FG.Inventory = Inventory
local previous, pendingDelete, deleted, casts, generation = {}, nil, {}, {}, 0
local merchant, swap, Reconcile
local lootWindow = 0

local function Current()
    if FG.character.mode == "running" then return FG.character.current end
end

-- Preserve equipment suffixes. Stackable copies share an item ID even if
-- the display link contains a different player level.
local function Key(link)
    if type(link) ~= "string" then return end
    local stack = select(8, C_Item.GetItemInfo(link))
    return stack and stack > 1 and link:match("item:%d+") or link:match("item:[^|]+")
end

function Inventory.Scan()
    local counts, slots = {}, {}
    for bag = 0, NUM_BAG_SLOTS or 4 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and info.hyperlink and info.stackCount then
                local key = Key(info.hyperlink)
                if key then
                    local item = { link = info.hyperlink, itemID = info.itemID, quantity = info.stackCount,
                        bag = bag, slot = slot, bound = info.isBound, locked = info.isLocked, key = key }
                    slots[#slots + 1] = item
                    local group = counts[key]
                    if group then
                        group.quantity = group.quantity + item.quantity
                        group.stacks = group.stacks + 1
                        if group.bound ~= item.bound then group.bound = nil end
                    else counts[key] = FG.Copy(item); counts[key].stacks = 1 end
                end
            end
        end
    end
    return counts, slots
end

function Inventory.Price(item, quantity)
    local name, _, quality, _, _, _, _, stack, equip, _, vendor, class, subclass, binding = C_Item.GetItemInfo(item.link)
    if not name or not vendor or not binding or not stack or not quality or not class then return end
    local entry = { link = item.link, quantity = quantity, itemID = item.itemID, vendor = vendor,
        auctionable = item.bound == false and (binding == 0 or binding == 2 or binding == 3) }
    local value = FG.Value.Item(entry, FG.db.settings, entry.auctionable and FG.Quote(entry))
    return value.route == "AH" and value.ah or value.vendor, quality, class, binding, stack, equip, subclass, value.route
end

local function Costs(record)
    record.costs = record.costs or { inventory = 0, supplies = 0, repairs = 0, units = 0, slots = 0,
        swaps = 0, replaced = 0, replacement = 0 }
    return record.costs
end

-- Only allocate a removal once, in stable receipt-source order.
function Inventory.Remove(record, item, quantity, kind, proceeds)
    local costs, left = Costs(record), quantity
    local price = Inventory.Price(item, quantity)
    if not price and kind ~= "sold" then record.warnings.cost = "Missing item data. Some losses are unpriced." end
    local function portion(n) return math.floor((proceeds or price or 0) * n / quantity) end
    local keys = {}
    for key, entry in pairs(record.items) do
        if FG.Value.Remaining(entry) > 0 and Key(entry.link) == item.key then keys[#keys + 1] = key end
    end
    table.sort(keys)
    for _, key in ipairs(keys) do
        if left == 0 then break end
        local entry = record.items[key]
        local n = math.min(left, FG.Value.Remaining(entry))
        entry[kind] = (entry[kind] or 0) + n
        local field = kind == "sold" and "proceeds" or kind == "used" and "useValue" or "discardValue"
        entry[field] = (entry[field] or 0) + portion(left) - portion(left - n)
        left = left - n
    end
    if kind == "sold" then return end
    local field = kind == "used" and "supplies" or "inventory"
    costs[field] = costs[field] + portion(left)
    if kind == "discarded" then
        costs.units = costs.units + quantity
        if item.freed then
            costs.slots = costs.slots + 1
            if price and item.offer then swap = { record = record, offer = item.offer, window = item.window, cost = price, at = GetTime() } end
        end
    end
end

function Inventory.Receipt(record, entry, quantity)
    if next(deleted) then Reconcile() end
    if not swap or swap.window ~= lootWindow or swap.record ~= record or GetTime() - swap.at > 10 or entry.source == "quest" then return end
    local offer, cost = swap.offer[Key(entry.link)], swap.cost
    swap = nil
    if not offer or offer.quantity ~= quantity then return end
    local costs = Costs(record)
    costs.swaps = costs.swaps + 1
    costs.replacement = costs.replacement + offer.price
    costs.replaced = costs.replaced + cost
end

local function MerchantState()
    local state = { money = GetMoney(), repair = GetRepairAllCost and GetRepairAllCost() or 0, items = {} }
    for i = 1, GetNumBuybackItems() do
        local link = GetBuybackItemLink(i)
        local _, _, price, count = GetBuybackItemInfo(i)
        if link and price and count then
            local key = Key(link)
            if key then
                local line = state.items[key] or { quantity = 0, price = 0 }
                line.quantity, line.price = line.quantity + count, line.price + price
                state.items[key] = line
            end
        end
    end
    return state
end

function Reconcile()
    local record = Current()
    if not record then return end
    local now, after = Inventory.Scan(), merchant and MerchantState()
    for key, evidence in pairs(deleted) do
        if GetTime() - evidence.at > 3 then deleted[key] = nil end
    end
    if merchant then
        for key, line in pairs(merchant.items) do
            local other = after.items[key]
            local restored = line.quantity - (other and other.quantity or 0)
            local paidBack = line.price - (other and other.price or 0)
            local added = now[key] and now[key].quantity - (previous[key] and previous[key].quantity or 0)
            if restored > 0 and added == restored and paidBack == merchant.money - after.money then
                for _, entry in pairs(record.items) do
                    if restored > 0 and (entry.sold or 0) > 0 and Key(entry.link) == key then
                        local n = math.min(restored, entry.sold)
                        entry.proceeds = entry.proceeds - math.floor(n * entry.proceeds / entry.sold)
                        entry.sold, restored = entry.sold - n, restored - n
                    end
                end
            end
        end
        local paid = merchant.money - after.money
        if paid > 0 and paid == merchant.repair - after.repair then
            local costs = Costs(record)
            costs.repairs = costs.repairs + paid
        end
    end
    for key, old in pairs(previous) do
        local loss = old.quantity - (now[key] and now[key].quantity or 0)
        if loss > 0 then
            local sale = after and after.items[key]
            local prior = merchant and merchant.items[key]
            local _, spell
            if C_Item.GetItemSpell then _, spell = C_Item.GetItemSpell(old.link) end
            if deleted[key] then
                old.freed = old.stacks > (now[key] and now[key].stacks or 0)
                old.offer, old.window = deleted[key].offer, deleted[key].window
                deleted[key] = nil
                Inventory.Remove(record, old, loss, "discarded")
            elseif sale and sale.quantity - (prior and prior.quantity or 0) == loss and sale.price >= (prior and prior.price or 0) then
                Inventory.Remove(record, old, loss, "sold", sale.price - (prior and prior.price or 0))
            elseif spell and casts[spell] and GetTime() - casts[spell] < 2 and loss == 1
                and select(12, C_Item.GetItemInfo(old.link)) == 0 then
                Inventory.Remove(record, old, loss, "used")
                casts[spell] = nil
            else
                record.warnings.removal = "Unclassified bag removals left unchanged. Bank, trade and crafting transfers may be included."
            end
        end
    end
    previous, merchant = now, after
    FG.Changed()
end

local function Schedule()
    generation = generation + 1
    local token = generation
    C_Timer.After(0.18, function() if token == generation then Reconcile() end end)
end

function Inventory.Start()
    previous = Inventory.Scan()
    if MerchantFrame and MerchantFrame:IsShown() then merchant = MerchantState() end
end

function Inventory.End()
    generation = generation + 1
    Reconcile()
    previous, pendingDelete, deleted, casts, merchant, swap = {}, nil, {}, {}, nil, nil
end

local function Accepted(guid)
    if not Current() or not pendingDelete or (guid and pendingDelete.guid ~= guid) then return end
    pendingDelete.at = GetTime()
    deleted[pendingDelete.key] = pendingDelete
    pendingDelete = nil
    Schedule()
end

function Inventory.Install()
    if ClearCursor then hooksecurefunc("ClearCursor", function() pendingDelete = nil end) end
    if DeleteCursorItem then hooksecurefunc("DeleteCursorItem", function() Accepted(nil) end) end
    if C_Item.DeleteItem then hooksecurefunc(C_Item, "DeleteItem", Accepted) end
end

function Inventory.Event(event, ...)
    if event == "DELETE_ITEM_CONFIRM" then FG.collector:Flush() end
    if not Current() then return end
    if event == "LOOT_OPENED" then
        lootWindow = lootWindow + 1
        swap = nil
    elseif event == "DELETE_ITEM_CONFIRM" then
        -- Flush recent receipts before capturing a stack the player just picked up.
        if not pendingDelete and not next(deleted) then
            local bags = Inventory.Scan()
            for key, item in pairs(bags) do
                if not previous[key] or previous[key].quantity < item.quantity then previous[key] = item end
            end
        end
        local name, _, _, _, guid = ...
        local link
        if GetCursorInfo then
            local kind, _, cursorLink = GetCursorInfo()
            if kind == "item" then link = cursorLink end
        end
        pendingDelete = nil
        for key, item in pairs(previous) do
            if (link and Key(link) == key) or (not link and C_Item.GetItemInfo(item.link) == name) then
                if pendingDelete then pendingDelete = nil; break end
                pendingDelete = { key = key, guid = guid, offer = FG.Advisor.Offers(key), window = lootWindow }
            end
        end
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        local unit, _, spell = ...
        spell = FG.Plain(spell)
        if unit == "player" and spell then
            local now = GetTime()
            for id, at in pairs(casts) do if now - at > 2 then casts[id] = nil end end
            casts[spell] = now
        end
    elseif event == "MERCHANT_SHOW" then
        Reconcile()
        merchant = MerchantState()
    elseif event == "MERCHANT_CLOSED" then Reconcile(); merchant = nil
    elseif event == "BAG_UPDATE_DELAYED" or (merchant and (event == "PLAYER_MONEY" or event == "MERCHANT_UPDATE")) then
        Schedule()
    end
end

Inventory.Key = Key
