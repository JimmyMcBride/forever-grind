return function(H, test, eq, near)
local function Ellesmere(w)
    local api = { Widgets = {} }
    function api.RegisterPlugin(id, spec)
        assert(not w.plugin, "Plugin registered twice")
        w.plugin = { id = id, spec = spec }
        return true
    end
    function api.OpenPlugin(id, key, page)
        w.openedPlugin = { id, key, page }
        return not w.pluginUnavailable
    end
    function api.GetPluginModuleKey(id, key) return "plugin:" .. id .. ":" .. key end
    function api.MakeUnlockElement(options) return options end
    function api:RegisterUnlockElements(elements) w.mover = elements[1] end
    function api.Widgets:SectionHeader() return nil, 30 end
    local function option(label, get, set)
        w.options = w.options or {}
        w.options[label] = { get = get, set = set }
        return nil, 50
    end
    function api.Widgets:Toggle(_, label, _, get, set) return option(label, get, set) end
    function api.Widgets:Dropdown(_, label, _, _, get, set) return option(label, get, set) end
    function api.Widgets:Slider(_, label, _, _, _, _, get, set) return option(label, get, set) end
    return api
end

local function startEllesmere()
    return H.native({ ellesmere = Ellesmere })
end

test("EllesmereUI activates automatically even with a legacy Classic preference", function()
    local w = H.native({ db = { settings = { interface = "classic" } }, ellesmere = Ellesmere })
    eq(w.FG.UI.ellesmere, true)
    eq(w.FG.db.settings.interface, nil)
    eq(w.env.StaticPopupDialogs.FOREVER_GRIND_INTERFACE, nil)
    eq(w.popup, nil)
    eq(w.FG.XPBar.attached[w.bar], nil)
end)

test("saved, temporary, and active farms survive both reloads with one collector", function()
    local first = H.native()
    local saved = first:start()
    first.FG.Action("save")
    first.FG.Action("play")
    local temporary = first:start()
    first.FG.Action("stop")
    first.FG.Action("play")
    local running = first:start()
    first:chat("CHAT_MSG_LOOT", "You receive loot: item:1.", 33)
    first.mapX = 0.3
    first:advance(2.1)
    first:emit("PLAYER_LOGOUT")
    local active, routePoints = running.active, #running.route.points
    local integrated = H.native({ db = first.FG.Copy(first.FG.db), character = first.FG.Copy(first.FG.character), ellesmere = Ellesmere })
    local FG, UI = integrated.FG, integrated.FG.UI
    local resumed = FG.character.current
    eq(UI.ellesmere, true)
    eq(FG.db.version, first.FG.db.version)
    eq(FG.db.saved[1].id, saved.id); eq(FG.db.temporary[1].id, temporary.id)
    eq(FG.character.mode, "paused"); eq(resumed.id, running.id)
    eq(resumed.items["item:1:loot"].quantity, 1)
    eq(#resumed.route.points, routePoints); near(resumed.active, active)
    UI.play.scripts.OnClick()
    eq(FG.character.mode, "running")
    integrated:start()
    integrated:chat("CHAT_MSG_LOOT", "You receive loot: item:1.", 34)
    integrated:advance(0.5)
    eq(resumed.xp.combat, 200)
    eq(resumed.items["item:1:loot"].quantity, 2)
    eq(#resumed.route.kills, 2)
    UI.OpenJournal(); UI.Select(resumed)
    UI.report.tabs.route.scripts.OnClick()
    eq(UI.report.tab, "route")
    UI.report.tabs.loot.scripts.OnClick()
    eq(UI.report.tab, "loot")
    UI.nameEdit:SetText("Forest loop"); UI.notesEdit:SetText("Farm note")
    UI.applyName.scripts.OnClick()
    eq(UI.ellesmere, true)
    integrated:emit("PLAYER_LOGOUT")
    local classic = H.native({ db = FG.Copy(FG.db), character = FG.Copy(FG.character) })
    eq(classic.FG.UI.ellesmere, false)
    eq(classic.FG.character.mode, "paused")
    eq(classic.FG.character.current.id, running.id)
    eq(classic.FG.character.current.name, "Forest loop")
    eq(classic.FG.character.current.notes, "Farm note")
    eq(classic.FG.character.current.items["item:1:loot"].quantity, 2)
    eq(classic.FG.db.nextID, FG.db.nextID)
    classic.FG.UI.play.scripts.OnClick()
    classic.FG.Action("save")
    eq(classic.FG.db.saved[2].id, running.id)
end)

test("missing, old, or rejected EllesmereUI falls back to Classic automatically", function()
    for _, stub in ipairs({ false, function() return { OpenPlugin = function() end } end,
        function(w) local api = Ellesmere(w); api.RegisterPlugin = function() error("Plugin unavailable") end; return api end,
        function(w) local api = Ellesmere(w); api.RegisterPlugin = function() return false end; return api end }) do
        local w = H.native({ db = { settings = { interface = "ellesmere" } }, ellesmere = stub })
        eq(w.FG.UI.ellesmere, false)
        eq(w.FG.db.settings.interface, nil)
        eq(w.FG.XPBar.display, nil)
        eq(w.popup, nil)
        eq(w.FG.XPBar.attached[w.bar] ~= nil, true)
        w.env.SlashCmdList.FOREVERGRIND("settings")
        eq(w.opened, 42)
    end
end)

test("Ellesmere XP uses the same projection and ETA without hooking Blizzard", function()
    local w = startEllesmere()
    local X = w.FG.XPBar
    eq(next(X.attached), nil)
    eq(w.bar.OverlayFrame.Text:GetText(), "")
    eq(w.bar.scripts.OnEnter, nil)
    w.quests = { { id = 1, complete = true, known = true, xp = 160 } }
    w.rested = 80
    w:start()
    w:emit("QUEST_LOG_UPDATE")
    w:advance(2)
    local bar = X.display
    local width = bar.region:GetWidth()
    eq(bar.region.value, 200); eq(bar.region.maximum, 1000)
    near(bar.fill:GetWidth(), width * 0.16); near(bar.rested:GetWidth(), width * 0.08)
    near(bar.fill.point[4], width * 0.20)
    eq(bar.text:GetText(), "200 / 1000 XP (20.0%)")
    eq(bar.text.point[1], "CENTER")
    assert(bar.eta:GetText():find("Level in", 1, true))
    eq(bar.eta.point[1], "LEFT")
    eq(bar.eta:IsShown(), true)
    bar.bar.scripts.OnEnter()
    assert(table.concat(w.env.GameTooltip.lines, "\n"):find("Ready rewards: +160 XP", 1, true))
    w.FG.db.settings.questOverlay, w.FG.db.settings.xpText = false, false
    X:Refresh()
    eq(bar.fill:IsShown(), false); eq(bar.text:IsShown(), false); eq(bar.eta:IsShown(), false)
    eq(bar.rested:IsShown(), true)
end)

test("EllesmereUI highlights the shared XP range at full height", function()
    local w = startEllesmere()
    local X, settings = w.FG.XPBar, w.FG.db.settings
    local bar = X.display
    bar.region:SetHeight(18)
    w.xp, w.rested, X.questXP = 400, 300, 200
    X:Refresh()
    local quest, rested, overlap = bar.fill, bar.rested, bar.overlap
    local width = bar.region:GetWidth()
    near(quest.points.TOPLEFT[4], width * 0.4)
    near(rested.points.TOPLEFT[4], width * 0.4)
    near(quest:GetWidth(), width * 0.2)
    near(rested:GetWidth(), width * 0.3)
    near(quest.points.TOPLEFT[5], 0)
    near(quest.points.BOTTOMLEFT[5], 0)
    near(rested.points.TOPLEFT[5], 0)
    near(rested.points.BOTTOMLEFT[5], 0)
    eq(overlap:IsShown(), true)
    near(overlap.points.TOPLEFT[4], width * 0.4)
    near(overlap.points.TOPLEFT[5], 0)
    near(overlap.points.BOTTOMLEFT[5], 0)
    near(overlap:GetWidth(), width * 0.2)
    eq(overlap.color[4], 1)
    bar.bar.scripts.OnEnter()
    local tooltip = table.concat(w.env.GameTooltip.lines, "\n")
    assert(tooltip:find("Ready rewards: +200 XP", 1, true))
    assert(tooltip:find("Rested XP: +300", 1, true))
    assert(tooltip:find("Rose shows", 1, true))

    w.rested = 100
    X:Refresh()
    near(overlap:GetWidth(), width * 0.1)
    near(quest:GetWidth(), width * 0.2)
    settings.questOverlay = false
    X:Refresh()
    eq(quest:IsShown(), false); eq(overlap:IsShown(), false)
    near(rested.points.TOPLEFT[5], 0)
    settings.questOverlay, w.rested = true, 0
    X:Refresh()
    eq(rested:IsShown(), false); eq(overlap:IsShown(), false)
    near(quest.points.BOTTOMLEFT[5], 0)

    w.xp, w.rested = 950, 300
    X:Refresh()
    near(quest:GetWidth(), width * 0.05)
    near(rested:GetWidth(), width * 0.05)
    eq(quest:IsShown(), true); eq(rested:IsShown(), true)
    near(overlap:GetWidth(), width * 0.05)
    w.xp = 1000
    X:Refresh()
    eq(quest:IsShown(), false); eq(rested:IsShown(), false); eq(overlap:IsShown(), false)
end)

test("capped or XP-locked characters retain the controls and dedicated journal", function()
    local w = startEllesmere()
    local UI, XP = w.FG.UI, w.FG.XPBar.display
    eq(UI.strip.height, 54)
    eq(UI.journal.backdropColor[1], 0.065)
    w.xpDisabled = true
    w:advance(1)
    eq(XP.bar:IsShown(), false); eq(UI.play:IsVisible(), true)
    w.xpDisabled, w.maxLevel = false, true
    w:advance(1)
    eq(XP.bar:IsShown(), false)
    local log
    for _, frame in ipairs(w.frames) do
        if frame.kind == "Button" and frame:GetText() == "Log" then log = frame; break end
    end
    assert(log)
    log.scripts.OnClick()
    eq(UI.journal:IsShown(), true); eq(w.openedPlugin, nil)
    w.maxLevel = false
    w:advance(1)
    eq(XP.bar:IsShown(), true)
end)

test("farm toggle collapses the row without moving the XP or pausing the farm", function()
    local w = startEllesmere()
    local FG, UI = w.FG, w.FG.UI
    local record = w:start()
    local function top(frame)
        local anchor = frame.point[1]
        return frame.point[5] + (anchor == "BOTTOM" and frame.height or frame.height / 2)
    end
    local expandedTop = top(UI.strip)
    local sign = UI.farmToggle.sign
    eq(sign:GetText(), "-")
    assert(sign.color[1] > sign.color[2])
    UI.farmToggle.scripts.OnClick()
    eq(FG.db.settings.ellesmereFarmControls, false)
    eq(UI.play:IsVisible(), false); eq(UI.xp:IsVisible(), false)
    eq(UI.farmToggle:IsVisible(), true); eq(UI.strip.height, 28)
    eq(UI.strip.height - FG.XPBar.display.bar.height, 10)
    eq(sign:GetText(), "+")
    assert(sign.color[2] > sign.color[1])
    eq(top(UI.strip), expandedTop)
    w:advance(1)
    eq(FG.character.current, record)
    eq(FG.character.mode, "running"); assert(record.active >= 1)
    eq(FG.XPBar.display.eta:IsVisible(), true)
    w.maxLevel = true; w:advance(1)
    eq(FG.XPBar.display.bar:IsShown(), false); eq(UI.farmToggle:IsVisible(), true)

    local r = H.native({ db = FG.Copy(FG.db), ellesmere = Ellesmere })
    eq(r.FG.UI.play:IsVisible(), false)
    eq(r.FG.UI.farmToggle.sign:GetText(), "+")
    r.mover.savePos(r.mover.key, "CENTER", "CENTER", 11, 32)
    eq(r.mover.loadPos().y, 32)
    local collapsedTop = top(r.FG.UI.strip)
    r.FG.UI.farmToggle.scripts.OnClick()
    eq(r.FG.UI.play:IsVisible(), true)
    eq(r.FG.UI.strip.height, 54)
    eq(r.FG.UI.farmToggle.sign:GetText(), "-")
    eq(top(r.FG.UI.strip), collapsedTop)
    eq(r.mover.loadPos().y, 19)
    r.mover.savePos(r.mover.key, "TOP", "TOP", 10, -32)
    r.FG.UI.farmToggle.scripts.OnClick()
    eq(r.mover.loadPos().y, -32)
    eq(r.FG.UI.strip.point[5], -32)
    eq(r.FG.UI.strip.height, 28)
end)

test("Ellesmere ETA shortens when needed and disappears during pause", function()
    local w = startEllesmere()
    local X = w.FG.XPBar
    w:start(); w:advance(2)
    X.display.region:SetWidth(210)
    X:Refresh()
    assert(X.display.eta:GetText():find("Level in 0h", 1, true))
    eq(X.display.eta:IsShown(), true)
    w.FG.Action("pause")
    X:Refresh()
    eq(X.display.eta:IsShown(), false)
    eq(X.display.text:GetText(), "200 / 1000 XP (20.0%)")
end)

test("Ellesmere settings and Unlock Mode persist only the intended preferences", function()
    local w = startEllesmere()
    local FG, el = w.FG, w.mover
    eq(w.plugin.id, "ForeverGrind")
    eq(el.elementOptions.module, "plugin:ForeverGrind:Display")
    eq(el.getFrame(), FG.UI.strip)
    local width, height = el.getSize()
    eq(width, 682); eq(height, 54)
    FG.db.settings.position = { point = "TOP", relativePoint = "TOP", x = 20, y = -30 }
    el.savePos(el.key, "CENTER", "CENTER", 24, -50)
    eq(el.loadPos().x, 24); eq(FG.UI.strip.point[4], 24); eq(FG.db.settings.position.x, 20)
    local reloaded = H.native({ db = FG.Copy(FG.db), ellesmere = Ellesmere })
    eq(reloaded.FG.UI.strip.point[4], 24)
    eq(reloaded.FG.UI.strip.point[5], -50)
    el.clearPos(); el.applyPos()
    eq(FG.UI.strip.point[1], "BOTTOM"); eq(FG.db.settings.position.x, 20)
    w.env.SlashCmdList.FOREVERGRIND("settings")
    eq(w.openedPlugin[1], "ForeverGrind")
    local page = w.plugin.spec.modules[1]
    w:setMarketQuote(100)
    eq(page.buildPage(page.pages[1], {}, -8), 590)
    assert(FG.EUI.priceStatus:GetText():find("Active", 1, true))
    eq(w.options["Loot Advisor"].get(), true)
    w.options["Loot Advisor"].set(false)
    eq(w.options["Loot Advisor"].get(), false)
    w.options["Minimum gain (silver)"].set(5)
    eq(w.options["Minimum gain (silver)"].get(), 5)
    local source = w.options["Price source"]
    eq(source.get(), "Auto")
    source.set("Forever Market Watch")
    eq(FG.db.settings.priceSource, "Forever Market Watch")
    source.set("Auto")
    eq(source.get(), "Auto")
    w.options["Show XP and time to level"].set(false)
    eq(FG.db.settings.xpText, false)
    eq(w.options["Interface after reload"], nil)
    w.pluginUnavailable = true
    w.env.SlashCmdList.FOREVERGRIND("settings")
    eq(w.opened, 42)
end)
end
