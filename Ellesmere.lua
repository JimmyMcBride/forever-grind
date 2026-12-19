local _, FG = ...
local EUI = {}
FG.EUI = EUI

local pluginID, moduleKey, page = "ForeverGrind", "Display", "Setup"
local pixel = "Interface\\Buttons\\WHITE8X8"
local panelBackdrop = { bgFile = pixel, edgeFile = pixel, edgeSize = 1 }

EUI.setup = "Set EllesmereUI Action Bars > XP Bar > Visibility to Never to show only the Forever Grind bar."

local function BuildOptions(_, parent, yOffset)
    local api, settings = EllesmereUI, FG.db.settings
    local W, y = api.Widgets, yOffset or 0
    local function Row(_, height) y = y - height end

    Row(W:SectionHeader(parent, "Display", y))
    Row(W:Toggle(parent, "Show XP and time to level", y,
        function() return settings.xpText end,
        function(value) settings.xpText = value; FG.XPBar:Refresh() end, EUI.setup))
    Row(W:Toggle(parent, "Highlight completed-quest XP", y,
        function() return settings.questOverlay end,
        function(value) settings.questOverlay = value; FG.XPBar:Refresh() end))
    Row(W:Slider(parent, "Bar scale", y, 0.6, 2, 0.05,
        function() return settings.scale end,
        function(value) settings.scale = value; FG.UI.ApplyPosition() end))
    Row(W:SectionHeader(parent, "Loot estimates", y))
    Row(W:Toggle(parent, "Loot Advisor", y,
        function() return settings.advisor end,
        function(value) settings.advisor = value; FG.Advisor.Refresh() end,
        "Hover highlighted loot to compare open bags. Press Ctrl + Alt over a bag item to toggle protection."))
    Row(W:Slider(parent, "Minimum gain (silver)", y, 0, 1000, 1,
        function() return settings.minGain end,
        function(value) settings.minGain = value; FG.Advisor.Refresh() end))
    Row(W:Toggle(parent, "Use AH estimates", y,
        function() return settings.marketWatch end,
        function(value) settings.marketWatch = value; FG.Advisor.Refresh(); FG.Changed(); FG.UI.Refresh() end))
    local labels, order = FG.PriceOptions()
    if not labels[settings.priceSource] then
        labels[settings.priceSource] = settings.priceSource .. " (unavailable)"
        order[#order + 1] = settings.priceSource
    end
    Row(W:Dropdown(parent, "Price source", y, labels,
        function() return settings.priceSource end,
        FG.SetPriceSource, order, "Auto uses the first available source. TSM and Auctioneer provide undated estimates."))
    Row(W:Slider(parent, "AH cut (%)", y, 0, 100, 0.5,
        function() return settings.ahCut end,
        function(value) settings.ahCut = value; FG.Advisor.Refresh(); FG.Changed(); FG.UI.Refresh() end))
    Row(W:Slider(parent, "Max quote age (hours)", y, 0, 168, 0.5,
        function() return settings.maxPriceAge * 24 end,
        function(value) settings.maxPriceAge = value / 24; FG.Advisor.Refresh(); FG.Changed(); FG.UI.Refresh() end))
    local info = CreateFrame("Frame", nil, parent)
    info:SetPoint("TOPLEFT", 12, y - 8)
    info:SetPoint("TOPRIGHT", -12, y - 8)
    info:SetHeight(72)
    EUI.priceStatus = info:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    EUI.priceStatus:SetAllPoints(info)
    EUI.priceStatus:SetJustifyH("LEFT")
    EUI.priceStatus:SetText(FG.UI.PricingStatus())
    y = y - 80
    return yOffset and yOffset - y or -y
end

function EUI.Activate()
    local api = EllesmereUI
    if type(api) ~= "table" then return false end
    for _, name in ipairs({ "RegisterPlugin", "GetPluginModuleKey", "OpenPlugin", "MakeUnlockElement", "RegisterUnlockElements" }) do
        if type(api[name]) ~= "function" then return false end
    end
    local ok, registered = pcall(api.RegisterPlugin, pluginID, {
        label = FG.title,
        modules = { { key = moduleKey, title = "Settings", pages = { page }, buildPage = BuildOptions } },
    })
    return ok and registered == true
end

function EUI.OpenSettings()
    return EllesmereUI.OpenPlugin(pluginID, moduleKey, page)
end

function EUI.RegisterMover(frame)
    local settings = FG.db.settings
    local element = EllesmereUI.MakeUnlockElement({
        key = "ForeverGrind_XPBar", label = "Forever Grind XP and farms", group = FG.title, order = 1,
        getFrame = function() return frame end,
        getSize = function() return frame:GetWidth(), frame:GetHeight() end,
        savePos = function(_, point, relPoint, x, y)
            settings.ellesmerePosition = { point = point, relPoint = relPoint, x = x, y = y - FG.UI.FarmControlsOffset(point) }
            FG.UI.ApplyPosition()
        end,
        loadPos = function()
            local p = settings.ellesmerePosition
            if not p then return end
            return { point = p.point, relPoint = p.relPoint, x = p.x, y = p.y + FG.UI.FarmControlsOffset(p.point) }
        end,
        clearPos = function() settings.ellesmerePosition = nil end,
        applyPos = FG.UI.ApplyPosition,
        noResize = true, noSpecLayout = true,
        elementOptions = { module = EllesmereUI.GetPluginModuleKey(pluginID, moduleKey), page = page },
    })
    EllesmereUI:RegisterUnlockElements({ element })
end

function EUI.SkinPanel(frame)
    frame:SetBackdrop(panelBackdrop)
    frame:SetBackdropColor(0.065, 0.075, 0.09, 0.98)
    frame:SetBackdropBorderColor(0.28, 0.32, 0.38, 1)
end

function EUI.SkinButton(button)
    button:SetNormalFontObject("GameFontHighlightSmall")
    button:SetHighlightFontObject("GameFontHighlightSmall")
    button:SetDisabledFontObject("GameFontDisableSmall")
    button:SetBackdrop(panelBackdrop)
    button:SetBackdropColor(0.13, 0.15, 0.18, 1)
    button:SetBackdropBorderColor(0.28, 0.32, 0.38, 1)
    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(0.39, 0.62, 0.88, 0.18)
end
