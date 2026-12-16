local _, FG = ...
local XPBar = { attached = {}, questXP = 0, missing = 0, requested = {} }
FG.XPBar = XPBar

function XPBar.Project(xp, maximum, quests)
    if maximum <= 0 then return { start = 0, length = 0, overflow = 0, percent = 0 } end
    return { start = math.min(1, xp / maximum),
        length = math.max(0, math.min(maximum, xp + quests) - xp) / maximum,
        overflow = math.max(0, xp + quests - maximum), percent = (xp + quests) * 100 / maximum }
end

function XPBar.TimeToLevel(current, maximum, record, mode)
    if mode ~= "running" or not record or record.active <= 0 or maximum <= 0 then return end
    local earned = record.xp.combat + record.xp.quest + record.xp.other
    if earned <= 0 then return end
    return math.max(0, maximum - current) * record.active / earned
end

local function LevelTime(seconds, compact)
    local minutes = math.ceil(seconds / 60)
    local hours = math.floor(minutes / 60)
    minutes = minutes % 60
    if compact then return string.format("Level in %dh %dm", hours, minutes) end
    return string.format("Level in %d %s and %d %s", hours, hours == 1 and "hour" or "hours",
        minutes, minutes == 1 and "minute" or "minutes")
end

function XPBar:ScanQuests()
    self.questXP, self.missing = 0, 0
    if not C_QuestLog or not C_QuestLog.GetQuestIDForLogIndex or not GetQuestLogRewardXP then return end
    for index = 1, (C_QuestLog.GetNumQuestLogEntries() or 0) do
        local id = C_QuestLog.GetQuestIDForLogIndex(index)
        if id and id > 0 and C_QuestLog.IsComplete(id) then
            local known = not HaveQuestRewardData or HaveQuestRewardData(id)
            local xp = known and GetQuestLogRewardXP(id) or nil
            if type(xp) == "number" then self.questXP = self.questXP + math.max(0, xp)
            else
                self.missing = self.missing + 1
                if not self.requested[id] and C_QuestLog.RequestLoadQuestByID then
                    self.requested[id] = true
                    C_QuestLog.RequestLoadQuestByID(id)
                end
            end
        end
    end
end

local function RestedXP()
    local value = GetXPExhaustion and FG.Plain(GetXPExhaustion())
    return type(value) == "number" and math.max(0, value) or 0
end

function XPBar:Tooltip()
    local current, maximum = UnitXP("player"), UnitXPMax("player")
    local projection = self.Project(current, maximum, self.questXP)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Forever Grind: completed quests", 1, 0.8, 0.2)
    GameTooltip:AddLine(string.format("Current: %d / %d XP (%.1f%%)", current, maximum,
        maximum > 0 and current * 100 / maximum or 0), 1, 1, 1, true)
    local remaining = self.TimeToLevel(current, maximum, FG.character.current, FG.character.mode)
    if remaining then GameTooltip:AddLine(LevelTime(remaining), 0.4, 0.75, 1, true) end
    GameTooltip:AddLine(string.format("Ready rewards: +%d XP; projected %.1f%% of current level", self.questXP, projection.percent), 1, 0.80, 0.36, true)
    local rested = RestedXP()
    if rested > 0 then
        GameTooltip:AddLine(string.format("Rested XP: +%d bonus XP remaining from kills", rested), 0.76, 0.72, 1, true)
    end
    if self.display and self.display.overlap:IsShown() then
        GameTooltip:AddLine("Rose shows where rested and ready quest XP overlap.", 1, 0.62, 0.75, true)
    end
    if current + self.questXP >= maximum and maximum > 0 then
        GameTooltip:AddLine(string.format("Level ready; %d XP beyond current requirement", projection.overflow), 1, 0.8, 0.2, true)
    end
    if self.missing > 0 then GameTooltip:AddLine(self.missing .. " completed quest(s) awaiting reward data", 1, 0.6, 0.2) end
    GameTooltip:Show()
end

local function PlaceFill(fill, region, projection, show, topInset, bottomInset)
    local width = region:GetWidth()
    fill:ClearAllPoints()
    local start = width * projection.start
    fill:SetPoint("TOPLEFT", region, "TOPLEFT", start, -topInset)
    fill:SetPoint("BOTTOMLEFT", region, "BOTTOMLEFT", start, bottomInset)
    fill:SetWidth(math.max(0.01, width * projection.length))
    fill:SetShown(show and projection.length > 0)
end

local function DisplayText(state, base, percent, remaining, width)
    local text, eta = state.text, state.eta
    text:SetText(base)
    if text:GetStringWidth() > width - 12 then text:SetText(string.format("%.0f%%", percent)) end
    if not remaining then eta:Hide(); return end

    local available = (width - text:GetStringWidth()) / 2 - 14
    eta:SetText(LevelTime(remaining))
    if eta:GetStringWidth() > available then eta:SetText(LevelTime(remaining, true)) end
    if eta:GetStringWidth() > available then
        text:SetText(string.format("%.0f%%", percent))
        available = (width - text:GetStringWidth()) / 2 - 14
    end
    eta:SetShown(eta:GetStringWidth() <= available)
end

function XPBar:Paint(state, current, maximum)
    if not FG.db then return end
    local bar, region = state.bar, state.region
    local text = state.text or (bar.OverlayFrame and bar.OverlayFrame.Text)
    current, maximum = current or UnitXP("player"), maximum or UnitXPMax("player")
    local projection = self.Project(current, maximum, self.questXP)
    local width = region:GetWidth()
    local shown = bar:IsShown()
    local showQuests = shown and FG.db.settings.questOverlay and projection.length > 0
    local rested = RestedXP()
    local questInset = 0
    if state.rested then
        local restedProjection = self.Project(current, maximum, rested)
        PlaceFill(state.rested, region, restedProjection, shown, 0, 0)
        -- Both start at current XP. Cover their shared range with opaque rose.
        local shared = projection.length < restedProjection.length and projection or restedProjection
        PlaceFill(state.overlap, region, shared, showQuests, 0, 0)
    elseif showQuests and rested > 0 and bar.ExhaustionLevelFillBar and bar.ExhaustionLevelFillBar:IsShown() then
        -- Leave the bottom of Blizzard's rested fill visible.
        questInset = region:GetHeight() * 2 / 3
    end
    PlaceFill(state.fill, region, projection, showQuests, 0, questInset)
    if text and FG.db.settings.xpText and maximum > 0 then
        local remaining = self.TimeToLevel(current, maximum, FG.character.current, FG.character.mode)
        local percent = current * 100 / maximum
        local base = string.format("%d / %d XP (%.1f%%)", current, maximum, percent)
        if state.eta then
            DisplayText(state, base, percent, remaining, width)
        else
            text:SetText(base .. (remaining and (" | " .. LevelTime(remaining)) or ""))
            if text:GetStringWidth() > width - 12 then
                text:SetText(string.format("%.1f%%%s", percent, remaining and (" | " .. LevelTime(remaining, true)) or ""))
            end
            if remaining and text:GetStringWidth() > width - 12 then text:SetText(LevelTime(remaining, true)) end
            if text:GetStringWidth() > width - 12 then text:SetText(string.format("%.0f%%", percent)) end
        end
        text:Show()
        state.textActive = true
    elseif text and state.textActive then
        state.textActive = false
        if state.eta then text:Hide(); state.eta:Hide()
        else
            bar:UpdateCurrentText()
            bar:UpdateTextVisibility()
        end
    end
end

function XPBar:Attach(bar)
    if self.attached[bar] or not bar.StatusBar then return end
    local fill = bar.StatusBar:CreateTexture(nil, "OVERLAY", nil, 1)
    fill:SetColorTexture(1, 0.72, 0.12, 0.8)
    local state = { bar = bar, region = bar.StatusBar, fill = fill }
    self.attached[bar] = state
    local function paint() self:Paint(state) end
    hooksecurefunc(bar, "UpdateCurrentText", paint)
    hooksecurefunc(bar, "UpdateTextVisibility", paint)
    bar.StatusBar:HookScript("OnSizeChanged", paint)
    bar:HookScript("OnShow", paint)
    bar:HookScript("OnEnter", function() self:Tooltip() end)
    paint()
end

function XPBar:CreateDisplay(parent)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetPoint("TOPLEFT", 5, -5); bar:SetPoint("TOPRIGHT", -29, -5); bar:SetHeight(18)
    bar:EnableMouse(true)
    bar:SetScript("OnEnter", function()
        GameTooltip:SetOwner(bar, "ANCHOR_TOP")
        GameTooltip:SetText("Experience")
        self:Tooltip()
    end)
    bar:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local region = CreateFrame("StatusBar", nil, bar)
    region:SetAllPoints()
    region:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    region:SetStatusBarColor(0.19, 0.45, 0.68, 1)
    local track = region:CreateTexture(nil, "BACKGROUND")
    track:SetAllPoints(); track:SetColorTexture(0.03, 0.04, 0.065, 1)
    local rested = region:CreateTexture(nil, "BACKGROUND", nil, 1)
    rested:SetColorTexture(0.44, 0.42, 0.76, 1)
    local fill = region:CreateTexture(nil, "ARTWORK")
    fill:SetColorTexture(0.90, 0.64, 0.22, 0.85)
    local overlap = region:CreateTexture(nil, "ARTWORK", nil, 1)
    overlap:SetColorTexture(214 / 255, 92 / 255, 133 / 255, 1)
    local text = region:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetPoint("CENTER")
    text:Hide()
    local eta = region:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    eta:SetPoint("LEFT", 7, 0)
    eta:Hide()
    bar:Hide()
    self.display = { bar = bar, region = region, text = text, eta = eta, fill = fill, rested = rested, overlap = overlap }
end

function XPBar:Refresh()
    local display = self.display
    if display then
        local current, maximum = FG.Plain(UnitXP("player")), FG.Plain(UnitXPMax("player"))
        local visible = type(current) == "number" and type(maximum) == "number" and maximum > 0
            and not (IsXPUserDisabled and IsXPUserDisabled())
            and not (IsPlayerAtEffectiveMaxLevel and IsPlayerAtEffectiveMaxLevel())
        if display.bar:IsShown() ~= visible then display.bar:SetShown(visible) end
        self.status = visible and "Forever Grind XP bar · EllesmereUI mode."
            or "XP unavailable (disabled or level capped). Farm controls remain available."
        if visible then
            display.region:SetMinMaxValues(0, maximum)
            display.region:SetValue(current)
            self:Paint(display, current, maximum)
        end
        return
    end
    local manager = StatusTrackingBarManager
    local visible = false
    for _, container in ipairs(manager and manager.barContainers or {}) do
        for key, bar in pairs(container.bars or {}) do
            if bar.isExpBar or (StatusTrackingBarInfo and key == StatusTrackingBarInfo.BarsEnum.Experience) then
                self:Attach(bar)
                if self.attached[bar] then self:Paint(self.attached[bar]) end
                visible = visible or bar:IsVisible()
            end
        end
    end
    self.status = visible and "Blizzard XP bar augmented."
        or "Blizzard XP bar unavailable/hidden (or level capped). Session tracking remains available."
end
