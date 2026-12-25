local _, FG = ...
local UI = { tab = "saved", page = 1, sort = "endedAt", descending = true, dirty = true }
FG.UI = UI
local XP_HEIGHT, CONTROLS_HEIGHT = 24, 30
local COLLAPSED_HEIGHT = 5 + 18 + 5
local COLLAPSE_DELTA = XP_HEIGHT + CONTROLS_HEIGHT - COLLAPSED_HEIGHT

local function Text(parent, text, x, y, width, size)
    local label = parent:CreateFontString(nil, "OVERLAY")
    label:SetFont(STANDARD_TEXT_FONT, size or 11, "OUTLINE")
    label:SetPoint("TOPLEFT", x, y)
    if width then label:SetWidth(width) end
    label:SetJustifyH("LEFT")
    label:SetText(text)
    return label
end

local function Button(parent, text, x, y, width, callback, tooltip)
    local button = CreateFrame("Button", nil, parent, UI.ellesmere and "BackdropTemplate" or "UIPanelButtonTemplate")
    if UI.ellesmere then FG.EUI.SkinButton(button) end
    button:SetPoint("TOPLEFT", x, y)
    button:SetSize(width, 22)
    button:SetText(text)
    button:SetScript("OnClick", callback)
    if tooltip then
        button:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
            GameTooltip:SetText(tooltip, 1, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    return button
end

local function Edit(parent, x, y, width, label, callback)
    Text(parent, label, x, y, width, 10)
    local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    box:SetAutoFocus(false)
    box:SetSize(width, 22)
    box:SetPoint("TOPLEFT", x + 4, y - 16)
    box:SetText("")
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus(); if callback then callback() end end)
    if callback then box:SetScript("OnTextChanged", callback) end
    return box
end

local function Panel(name, title, width, height)
    local panel = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
    panel:SetSize(width, height)
    panel:SetPoint("CENTER")
    panel:SetFrameStrata("DIALOG")
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
    panel:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
        insets = { left = 4, right = 4, top = 4, bottom = 4 } })
    panel:SetBackdropColor(0.04, 0.04, 0.05, 0.96)
    if UI.ellesmere then
        FG.EUI.SkinPanel(panel)
        local header = panel:CreateTexture(nil, "BACKGROUND", nil, 1)
        header:SetPoint("TOPLEFT", 1, -1); header:SetPoint("TOPRIGHT", -1, -1)
        header:SetHeight(37); header:SetColorTexture(0.10, 0.12, 0.15, 1)
    end
    Text(panel, title, 16, -14, width - 50, 15)
    local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)
    UISpecialFrames[#UISpecialFrames + 1] = name
    panel:Hide()
    return panel
end

UI.Widgets = { Text = Text, Button = Button, Edit = Edit }

-- Positions on disk describe the expanded bar, keeping the XP row in place.
function UI.FarmControlsOffset(point)
    if FG.db.settings.ellesmereFarmControls or point:find("TOP", 1, true) then return 0 end
    if point:find("BOTTOM", 1, true) then return COLLAPSE_DELTA end
    return COLLAPSE_DELTA / 2
end

function UI.ApplyPosition()
    local settings = FG.db.settings
    UI.strip:SetScale(settings.scale)
    UI.strip:ClearAllPoints()
    if UI.ellesmere then
        local p = settings.ellesmerePosition
        if p then
            UI.strip:SetPoint(p.point, UIParent, p.relPoint, p.x, p.y + UI.FarmControlsOffset(p.point))
        else
            UI.strip:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 175 + UI.FarmControlsOffset("BOTTOM"))
        end
    else
        local p = settings.position
        if p then UI.strip:SetPoint(p.point, UIParent, p.relativePoint, p.x, p.y)
        else UI.strip:SetPoint("TOP", UIParent, "TOP", 0, -60) end
    end
end

function UI.Tooltip(owner)
    GameTooltip:SetOwner(owner, "ANCHOR_BOTTOM")
    GameTooltip:SetText("Forever Grind — " .. FG.character.mode)
    local record = FG.character.current
    if record then
        local t = FG.Totals(record)
        GameTooltip:AddLine("Active: " .. FG.Duration(record.active), 1, 1, 1)
        GameTooltip:AddLine(t.kills and string.format("Recorded kills: %d / Kills per hour: %.1f%s", t.kills, t.killsHour,
            t.killsPartial and "*" or "") or "Kill history was not recorded for this session.", 1, 1, 1, true)
        GameTooltip:AddLine("Kills/hour = recorded kills / active hours. Travel and downtime count; paused and offline time do not.", 0.7, 0.7, 0.7, true)
        if t.killsPartial then GameTooltip:AddLine("* Kill history is partial; earlier kills were not recorded.", 1, 0.8, 0.2, true) end
        GameTooltip:AddLine(string.format("XP: %d (combat %d / quest %d / other %d)", t.xp, record.xp.combat, record.xp.quest, record.xp.other), 0.4, 0.75, 1, true)
        GameTooltip:AddLine("Looted coin: " .. FG.Money(record.coin.loot), 1, 1, 1)
        GameTooltip:AddLine("Quest gold: " .. FG.Money(record.coin.quest), 1, 1, 1)
        GameTooltip:AddLine("Coin + vendor baseline: " .. FG.Money(t.floor), 1, 1, 1)
        GameTooltip:AddLine("Vendor route: " .. FG.Money(t.vendor), 1, 1, 1)
        GameTooltip:AddLine("Estimated AH after cut: " .. FG.Money(t.ah), 1, 0.8, 0.2)
        if t.lowDemand > 0 then GameTooltip:AddLine("Low demand (included in vendor): " .. t.lowDemand .. " units", 1, 0.8, 0.2) end
        if t.unknownDemand > 0 then GameTooltip:AddLine("AH units with unknown demand: " .. t.unknownDemand, 1, 0.8, 0.2) end
        GameTooltip:AddLine("Confirmed vendor sales: " .. FG.Money(t.sales), 1, 1, 1)
        GameTooltip:AddLine("Gross: " .. FG.Money(t.gross) .. " / Discarded: " .. FG.Money(t.discarded) .. " / Used: " .. FG.Money(t.consumed), 1, 1, 1, true)
        GameTooltip:AddLine("Estimated profit/hour: " .. FG.Money(t.profitHour), 1, 1, 1)
        if record.warnings.removal then GameTooltip:AddLine(record.warnings.removal, 1, 0.7, 0.2, true) end
        GameTooltip:AddLine("Estimated net: " .. FG.Money(t.projected), 1, 0.8, 0.2)
        GameTooltip:AddLine("Item value: drops " .. FG.Money(t.sources.loot) .. " / gathering, containers " .. FG.Money(t.sources.gathering) .. " / quests " .. FG.Money(t.sources.quest), 0.8, 0.8, 0.8, true)
        if t.pending > 0 then GameTooltip:AddLine(t.pending .. " item(s) awaiting valuation", 1, 0.6, 0.2) end
        local shown = 0
        for _, row in ipairs(t.rows) do
            if row.value.route == "AH" and shown < 3 then
                shown = shown + 1
                GameTooltip:AddLine("AH: " .. (row.entry.displayLink or row.entry.link) .. " x" .. row.remaining .. " (advantage " .. FG.Money(row.value.upside) .. ")", 1, 0.8, 0.2, true)
            end
        end
    elseif FG.character.mode == "armed" then
        GameTooltip:AddLine("Waiting for a confirmed kill or first confirmed corpse loot.", 1, 1, 1, true)
    else GameTooltip:AddLine("Press Play to arm a fresh session.", 1, 1, 1) end
    GameTooltip:AddLine("Net excludes outside expenses. Profit deducts tracked costs. AH sales are estimates.", 0.7, 0.7, 0.7, true)
    GameTooltip:AddLine(FG.XPBar.status or "Waiting for Blizzard XP bar.", 0.7, 0.7, 0.7, true)
    GameTooltip:Show()
end

function UI.ShowList()
    UI.reportVisible = false
    UI.report.frame:Hide()
    UI.listFrame:Show()
end

function UI.Select(record)
    local changed = UI.selected ~= record
    UI.selected = record
    if not record then UI.ShowList(); return end
    UI.reportVisible = true
    UI.listFrame:Hide()
    UI.report.frame:Show()
    if changed then UI.report:Select(record) end
end

function UI.Filter(record, filters)
    if filters.character ~= "" and not (record.character or ""):lower():find(filters.character:lower(), 1, true) then return false end
    if filters.realm ~= "" and not (record.realm or ""):lower():find(filters.realm:lower(), 1, true) then return false end
    if filters.location ~= "" then
        local haystack = ((record.name or "") .. " " .. FG.LocationText(record.endLocation or record.startLocation)):lower()
        if not haystack:find(filters.location:lower(), 1, true) then return false end
    end
    local minimum, maximum = tonumber(filters.minimum), tonumber(filters.maximum)
    if minimum and (record.levelEnd or record.levelStart) < minimum then return false end
    if maximum and record.levelStart > maximum then return false end
    return true
end

function UI.RefreshJournal(currentTotals)
    if not UI.journal:IsShown() then return end
    UI.dirty = false
    UI.nextReprice = GetTime() + 60
    if UI.selected then
        local exists = false
        for _, record in ipairs(FG.model:Records()) do if record == UI.selected then exists = true end end
        if not exists then UI.Select(nil) end
    end
    if UI.reportVisible and UI.selected then
        UI.report:Refresh(UI.selected == FG.character.current and currentTotals or nil)
        return
    end
    local list = UI.tab == "saved" and FG.db.saved or FG.db.temporary
    if UI.tab == "current" then list = FG.character.current and { FG.character.current } or {} end
    local filters = {}
    for key, box in pairs(UI.filters) do filters[key] = box:GetText() end
    local records = {}
    for _, record in ipairs(list) do if UI.Filter(record, filters) then records[#records + 1] = record end end
    -- Keep sort comparisons and visible rows on one valuation per farm per refresh.
    local reprice = FG.JournalPrices()
    local totals = {}
    if currentTotals then totals[FG.character.current] = currentTotals end
    local function forRecord(record)
        if not totals[record] then
            local t = FG.Totals(record)
            totals[record] = { xpHour = t.xpHour, goldHour = t.goldHour, vendorHour = t.vendorHour }
        end
        return totals[record]
    end
    local function nowHour(record)
        local t = forRecord(record)
        if not reprice or not record.closed then return t.goldHour end
        if not t.nowHour then t.nowHour, t.partial = reprice(record) end
        return t.nowHour
    end
    table.sort(records, function(a, b)
        local function value(record)
            if UI.sort == "nowHour" then return nowHour(record) end
            if UI.sort == "xpHour" or UI.sort == "goldHour" or UI.sort == "vendorHour" then return forRecord(record)[UI.sort] end
            return record[UI.sort] or 0
        end
        local left, right = value(a), value(b)
        if left == right then return a.id < b.id end
        if UI.descending then return left > right else return left < right end
    end)
    local pages = math.max(1, math.ceil(#records / #UI.rows))
    UI.page = math.min(UI.page, pages)
    UI.pageText:SetText(string.format("%d session(s) · page %d/%d", #records, UI.page, pages))
    for index, row in ipairs(UI.rows) do
        local record = records[(UI.page - 1) * #UI.rows + index]
        row.record = record
        row:SetShown(record ~= nil)
        if record then
            local t = forRecord(record)
            row.title:SetText(record.name or FG.LocationText(record.startLocation))
            row.subtitle:SetText(string.format("%s / %s · L%d–%d · %s", record.character, record.realm, record.levelStart, record.levelEnd, date("%m/%d %H:%M", record.startedAt)))
            row.xp:SetText(FG.Short(t.xpHour))
            row.gold:SetText(string.format("%.2fg", t.goldHour / 10000))
            local now = nowHour(record)
            local change = (now - t.goldHour) / 10000
            row.now:SetText(reprice and string.format("%.2fg%s", now / 10000, t.partial and "*" or "") or "—")
            row.delta:SetText(reprice and math.abs(change) >= 0.005 and string.format("%+.2fg", change) or "")
            if change > 0 then row.delta:SetTextColor(0.4, 0.95, 0.55) else row.delta:SetTextColor(1, 0.48, 0.4) end
            row.vendor:SetText(string.format("%.2fg", t.vendorHour / 10000))
            row.active:SetText(FG.Duration(record.active))
        end
    end
    UI.emptyList:SetShown(#records == 0)
end

function UI.OpenJournal()
    if not UI.opened then
        UI.opened = true
        UI.tab = FG.character.current and "current" or "saved"
        UI.Select(FG.character.current)
    end
    UI.journal:SetScale(math.min(1, (UIParent:GetWidth() - 32) / 940, (UIParent:GetHeight() - 32) / 600))
    UI.journal:Show()
    UI.RefreshJournal()
end

local function CreateJournal()
    UI.journal = Panel("ForeverGrindJournal", "Forever Grind — Session Journal", 940, 600)
    local panel = CreateFrame("Frame", nil, UI.journal)
    panel:SetSize(940, 600)
    panel:SetPoint("TOPLEFT")
    UI.listFrame, UI.filters, UI.rows = panel, {}, {}
    for index, tab in ipairs({ "saved", "temporary", "current" }) do
        local selected = tab
        Button(panel, tab == "temporary" and "Unsaved (20)" or tab:gsub("^%l", string.upper), 18 + (index - 1) * 110, -42, 104,
            function() UI.tab = selected; UI.page = 1; UI.Select(nil); UI.RefreshJournal() end)
    end
    local function filterChanged() UI.page = 1; UI.dirty = true end
    UI.filters.character = Edit(panel, 20, -78, 110, "Character", filterChanged)
    UI.filters.realm = Edit(panel, 145, -78, 110, "Realm", filterChanged)
    UI.filters.minimum = Edit(panel, 270, -78, 45, "Min level", filterChanged)
    UI.filters.maximum = Edit(panel, 330, -78, 45, "Max level", filterChanged)
    UI.filters.location = Edit(panel, 395, -78, 240, "Location / name", filterChanged)
    Text(panel, "Location / session", 20, -130, 420)
    for _, sort in ipairs({
        { "XP/h", "xpHour", 425 }, { "Net g/h", "goldHour", 525, "Estimated net gold per hour at session close." },
        { "Now g/h", "nowHour", 625, "Same loot, time and AH cut at current prices. Change from Net g/h appears below. * Some prices or binding details unavailable." },
        { "Vendor g/h", "vendorHour", 725 }, { "Active", "active", 825 },
    }) do
        local key = sort[2]
        Button(panel, sort[1], sort[3], -123, 82, function()
            if UI.sort == key then UI.descending = not UI.descending else UI.sort, UI.descending = key, true end
            UI.page = 1
            UI.RefreshJournal()
        end, sort[4])
    end
    for index = 1, 10 do
        local row = CreateFrame("Button", nil, panel)
        row:SetSize(890, 35)
        row:SetPoint("TOPLEFT", 20, -151 - (index - 1) * 36)
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        row.title = Text(row, "", 0, 0, 395)
        row.title:SetWordWrap(false)
        row.subtitle = Text(row, "", 0, -17, 395, 10)
        row.subtitle:SetWordWrap(false)
        row.xp = Text(row, "", 410, 0, 94)
        row.xp:SetTextColor(0.4, 0.75, 1)
        row.gold = Text(row, "", 510, 0, 94)
        row.gold:SetTextColor(1, 0.8, 0.25)
        row.now = Text(row, "", 610, 0, 94)
        row.now:SetTextColor(1, 0.8, 0.25)
        row.delta = Text(row, "", 610, -17, 94, 10)
        row.vendor = Text(row, "", 710, 0, 94)
        row.active = Text(row, "", 810, 0, 80)
        row:SetScript("OnClick", function() UI.Select(row.record); UI.RefreshJournal() end)
        UI.rows[index] = row
    end
    Button(panel, "<", 20, -520, 30, function() UI.page = math.max(1, UI.page - 1); UI.RefreshJournal() end)
    Button(panel, ">", 55, -520, 30, function() UI.page = UI.page + 1; UI.RefreshJournal() end)
    UI.pageText = Text(panel, "", 96, -525, 520)
    Text(panel, "Unsaved logs survive logout; oldest is removed when a 21st is added.", 20, -558, 615, 10)
    Text(panel, "Now g/h uses current prices. * Vendor fallback for missing prices or binding data.  — AH pricing unavailable.", 20, -575, 895, 10)
    UI.emptyList = Text(panel, "No sessions match these filters. Select Current for an unfinished session, or record a new run.", 20, -190, 880, 13)
    UI.report = FG.Report.Create(UI)
    UI.report.frame:Hide()
end

function UI.OpenSettings()
    if not UI.ellesmere or not FG.EUI.OpenSettings() then Settings.OpenToCategory(UI.category:GetID()) end
end

local function CreateSettings()
    local host = CreateFrame("Frame")
    local scroll = CreateFrame("ScrollFrame", nil, host, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 8, -8)
    scroll:SetPoint("BOTTOMRIGHT", -30, 8)
    local panel = CreateFrame("Frame", nil, scroll)
    panel:SetSize(560, 530)
    scroll:SetScrollChild(panel)
    Text(panel, "Forever Grind", 16, -18, 520, 16)
    local y = -54
    for _, item in ipairs({ { "marketWatch", "Use AH estimates" }, { "xpText", "Show XP and active-session time to level" },
        { "questOverlay", "Highlight completed-quest XP" }, { "locked", "Lock Classic strip position" } }) do
        local key = item[1]
        local check = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
        check:SetSize(26, 26); check:SetPoint("TOPLEFT", 14, y)
        Text(check, item[2], 30, -7, 500)
        check:SetScript("OnShow", function() check:SetChecked(FG.db.settings[key]) end)
        check:SetScript("OnClick", function()
            FG.db.settings[key] = check:GetChecked() == true
            FG.Changed(); FG.XPBar:Refresh(); UI.Refresh()
        end)
        y = y - 34
    end
    UI.priceSource = Button(panel, "", 205, -56, 332, function()
        local _, order = FG.PriceOptions()
        local current = FG.db.settings.priceSource
        for i, name in ipairs(order) do
            if name == current then FG.SetPriceSource(order[i % #order + 1]); return end
        end
        FG.SetPriceSource("Auto")
    end, "Click to cycle through Auto and loaded AH addons. Age limits apply only to dated quotes.")
    local cut = Edit(panel, 18, -204, 100, "AH cut (%)")
    local age = Edit(panel, 150, -204, 150, "Max quote age (hours)")
    local scale = Edit(panel, 332, -204, 100, "Bar scale (0.6–2)")
    panel:SetScript("OnShow", function()
        cut:SetText(tostring(FG.db.settings.ahCut)); age:SetText(tostring(FG.db.settings.maxPriceAge * 24)); scale:SetText(tostring(FG.db.settings.scale))
    end)
    local function Apply()
        FG.db.settings.ahCut = math.max(0, math.min(100, tonumber(cut:GetText()) or FG.db.settings.ahCut))
        FG.db.settings.maxPriceAge = math.max(0, math.min(168, tonumber(age:GetText()) or FG.db.settings.maxPriceAge * 24)) / 24
        FG.db.settings.scale = math.max(0.6, math.min(2, tonumber(scale:GetText()) or FG.db.settings.scale))
        UI.ApplyPosition(); FG.Changed(); UI.Refresh()
    end
    Button(panel, "Apply", 18, -254, 90, Apply)
    Button(panel, "Reset bar position", 124, -254, 160, function()
        local key = UI.ellesmere and "ellesmerePosition" or "position"
        FG.db.settings[key] = nil
        UI.ApplyPosition()
    end)
    UI.settingsStatus = Text(panel, "", 18, -306, 530)
    Text(panel, (UI.ellesmere and FG.EUI.setup or "Classic uses Blizzard's XP bar when visible.") .. "\n\n"
        .. "Settings are account-wide. Unfinished sessions remain per character. In-game scans update live. Reload for new companion snapshots. "
        .. "Missing or stale quotes use vendor fallback. Profit includes tracked costs only.\n\n"
        .. "/fg opens the journal. /fg settings opens settings. /fg play, pause, stop, save control sessions.", 18, -402, 530)
    UI.category = Settings.RegisterCanvasLayoutCategory(host, FG.title)
    Settings.RegisterAddOnCategory(UI.category)
end

function UI.PricingStatus(t)
    local settings = FG.db.settings
    local active = settings.marketWatch and FG.PriceSource(settings.priceSource) or "Vendor"
    local status = "Requested: " .. settings.priceSource .. "   Active: " .. active .. "\n" .. FG.MarketStatus()
    if t and settings.marketWatch then
        local oldest
        for _, row in ipairs(t.rows) do
            local age = row.quote and row.quote.age
            if age then oldest = math.max(oldest or 0, age) end
        end
        if oldest then status = status .. "\nOldest farm quote: " .. FG.Value.QuoteAge(oldest) end
    end
    return status
end

function UI.Refresh()
    if not UI.strip then return end
    local record, mode = FG.character.current, FG.character.mode
    local t = record and FG.Totals(record)
    UI.xp:SetText("XP/h " .. (t and record.active >= 1 and FG.Short(t.xpHour) or "—"))
    UI.gold:SetText("Net/h " .. (t and record.active >= 1 and string.format("%.2fg", t.goldHour / 10000) or "—"))
    UI.kills:SetText("Kills/h " .. (t and t.killsHour and record.active >= 1 and
        (string.format("%.1f", t.killsHour) .. (t.killsPartial and "*" or "")) or "—"))
    UI.clock:SetText(record and FG.Duration(record.active) or (mode == "armed" and "Armed" or "Stopped"))
    UI.clock:SetTextColor(mode == "paused" and 1 or 0.8, mode == "paused" and 0.65 or 0.9, mode == "paused" and 0.2 or 0.8)
    UI.play:SetText(mode == "running" and "Pause" or (mode == "armed" and "Wait" or "Play"))
    UI.save:SetEnabled(record ~= nil)
    UI.stop:SetEnabled(record ~= nil or mode == "armed")
    UI.priceSource:SetText("Price source: " .. FG.db.settings.priceSource)
    local status = UI.PricingStatus(t)
    UI.settingsStatus:SetText(status .. "\n" .. (FG.XPBar.status or "Waiting for Blizzard XP bar."))
    if FG.EUI.priceStatus then FG.EUI.priceStatus:SetText(status) end
    local live = UI.reportVisible and UI.selected == record or not UI.reportVisible and UI.tab == "current"
    if UI.dirty or live
        or (UI.journal:IsShown() and GetTime() >= (UI.nextReprice or 0)) then UI.RefreshJournal(t) end
end

local function CreateFarmToggle(strip, controls)
    local settings = FG.db.settings
    local button = Button(strip, "", 0, 0, 20)
    button:ClearAllPoints()
    button:SetPoint("TOPRIGHT", -5, -5)
    button:SetSize(20, 18)
    button.sign = button:CreateFontString(nil, "OVERLAY")
    button.sign:SetFont(STANDARD_TEXT_FONT, 16)
    button.sign:SetPoint("CENTER")
    local function Update()
        local shown = settings.ellesmereFarmControls
        button.sign:SetText(shown and "-" or "+")
        if shown then button.sign:SetTextColor(1, 0.36, 0.36)
        else button.sign:SetTextColor(0.35, 0.94, 0.52) end
        controls:SetShown(shown)
        strip:SetHeight(shown and XP_HEIGHT + CONTROLS_HEIGHT or COLLAPSED_HEIGHT)
        UI.ApplyPosition()
    end
    local function Tooltip()
        GameTooltip:SetOwner(button, "ANCHOR_BOTTOM")
        GameTooltip:SetText(settings.ellesmereFarmControls and "Hide farm controls" or "Show farm controls")
        GameTooltip:Show()
    end
    button:SetScript("OnClick", function()
        settings.ellesmereFarmControls = not settings.ellesmereFarmControls
        Update()
        Tooltip()
    end)
    button:SetScript("OnEnter", Tooltip)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    Update()
    return button
end

function UI.Create()
    UI.ellesmere = FG.EUI.Activate()
    local strip = CreateFrame("Frame", "ForeverGrindStrip", UIParent, "BackdropTemplate")
    UI.strip = strip
    strip:SetSize(682, CONTROLS_HEIGHT)
    strip:SetClampedToScreen(true); strip:EnableMouse(true)
    local controls = strip
    if UI.ellesmere then
        FG.EUI.SkinPanel(strip)
        FG.XPBar:CreateDisplay(strip)
        controls = CreateFrame("Frame", nil, strip)
        controls:SetPoint("TOPLEFT", 0, -XP_HEIGHT); controls:SetPoint("BOTTOMRIGHT")
        UI.farmToggle = CreateFarmToggle(strip, controls)
    else
        strip:SetMovable(true); strip:RegisterForDrag("LeftButton")
        strip:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10 })
        strip:SetBackdropColor(0.03, 0.03, 0.04, 0.9)
        strip:SetScript("OnDragStart", function(self) if not FG.db.settings.locked then self:StartMoving() end end)
        strip:SetScript("OnDragStop", function(self)
            self:StopMovingOrSizing()
            local point, _, relativePoint, x, y = self:GetPoint()
            FG.db.settings.position = { point = point, relativePoint = relativePoint, x = x, y = y }
        end)
    end
    strip:SetScript("OnEnter", UI.Tooltip); strip:SetScript("OnLeave", function() GameTooltip:Hide() end)
    UI.play = Button(controls, "Wait", 5, -4, 46, function()
        local mode = FG.character.mode
        FG.Action((mode == "running" or mode == "armed") and "pause" or "play")
    end, "Play arms a new run or resumes a paused run. Pause excludes time and gains. Wait means armed; click to disarm.")
    UI.xp = Text(controls, "", 60, -9, 120)
    UI.xp:SetTextColor(0.35, 0.75, 1)
    UI.gold = Text(controls, "", 186, -9, 136)
    UI.gold:SetTextColor(1, 0.8, 0.25)
    UI.kills = Text(controls, "", 330, -9, 104)
    UI.clock = Text(controls, "", 440, -9, 76)
    UI.stop = Button(controls, "Stop", 520, -4, 38, function() FG.Action("stop") end, "Stop into temporary history. Latest 20 unsaved runs survive logout.")
    UI.save = Button(controls, "Save", 561, -4, 38, function() FG.Action("save") end, "Stop and keep this session permanently.")
    Button(controls, "Log", 602, -4, 34, UI.OpenJournal, "Open current session, saved history, and temporary logs.")
    Button(controls, "...", 640, -4, 34, UI.OpenSettings, "Settings")
    CreateJournal(); CreateSettings(); UI.ApplyPosition()
    if UI.ellesmere then FG.EUI.RegisterMover(strip) end
    SLASH_FOREVERGRIND1 = "/fg"
    SlashCmdList.FOREVERGRIND = function(message)
        message = (message or ""):lower():match("^%s*(.-)%s*$")
        if message == "settings" or message == "options" then UI.OpenSettings()
        elseif message == "diagnostics" then
            -- Never include names, item links, locations, raw saved preferences or free-form notes.
            local _, build, _, interface = GetBuildInfo()
            local settings = FG.db.settings
            local source = settings.marketWatch and FG.PriceSource(settings.priceSource) or "Off"
            local choice = settings.priceSource == "Auto" and "Auto" or "Manual"
            print(string.format("Forever Grind %s | build %d | interface %d | %s | %s | pricing %s (%s) | data %d/%d",
                FG.version, tonumber(build) or 0, tonumber(interface) or 0, UI.ellesmere and "EllesmereUI" or "Classic",
                FG.character.mode, source, choice, FG.db.version, FG.character.version))
        elseif message == "play" or message == "pause" or message == "stop" or message == "save" then FG.Action(message)
        else UI.OpenJournal() end
    end
    UI.Refresh()
end
