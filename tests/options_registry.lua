local frames = {}
local fallbackPanel = false
local fallbackSearch = false
local fallbackDropdown = false
local Widget = {}
local function noOp() end
for _, method in ipairs({
    "SetClampedToScreen", "SetMovable", "SetHitRectInsets",
    "EnableMouse", "RegisterForDrag", "StartMoving", "StopMovingOrSizing",
    "SetTextColor", "SetColorTexture", "SetFontObject", "SetNormalFontObject",
    "SetJustifyH", "SetAllPoints", "SetBackdropColor", "SetBackdropBorderColor",
}) do
    Widget[method] = noOp
end

local function NewWidget(owner, template)
    return setmetatable({
        owner = owner, template = template, scripts = {}, hooks = {}, events = {}, shown = true, points = {},
        fontStrings = {},
    }, { __index = Widget })
end

function Widget:SetScript(event, handler) self.scripts[event] = handler end
function Widget:HookScript(event, handler)
    if not self.hooks[event] then self.hooks[event] = {} end
    table.insert(self.hooks[event], handler)
end
function Widget:Fire(event, ...)
    if self.scripts[event] then self.scripts[event](self, ...) end
    for _, hook in ipairs(self.hooks[event] or {}) do hook(self, ...) end
end
function Widget:RegisterEvent(event) self.events[event] = true end
function Widget:UnregisterEvent(event) self.events[event] = nil end
function Widget:SetPoint(...)
    self.point = { ... }
    self.points[self.point[1]] = self.point
end
function Widget:ClearAllPoints() self.point = nil; self.points = {} end
function Widget:SetText(value)
    self.text = value
    if self.Text then self.Text:SetText(value) end
    self:Fire("OnTextChanged")
end
function Widget:GetText() return self.text or "" end
function Widget:SetAutoFocus(on) self.autoFocus = on end
function Widget:SetMaxLetters(value) self.maxLetters = value end
function Widget:ClearFocus() self.focused = false end
function Widget:SetTitle(value) self.title = value end
function Widget:SetBackdrop(value) self.backdrop = value end
function Widget:SetChecked(value) self.checked = value end
function Widget:GetChecked() return self.checked end
function Widget:GetFrameLevel() return self.frameLevel or 1 end
function Widget:SetFrameLevel(level) self.frameLevel = level end
function Widget:SetFrameStrata(strata) self.strata = strata end
function Widget:SetSize(width, height) self.width, self.height = width, height end
function Widget:SetWidth(width) self.width = width end
function Widget:SetHeight(height) self.height = height end
function Widget:SetEnabled(on) self.enabled = on end
function Widget:EnableKeyboard(on) self.keyboard = on end
function Widget:Raise() self.raised = true end
function Widget:IsShown() return self.shown end
function Widget:SetShown(shown)
    if shown then self:Show() else self:Hide() end
end
function Widget:LockHighlight() self.selected = true end
function Widget:UnlockHighlight() self.selected = false end
function Widget:EnableMouseWheel(on) self.mouseWheel = on end
function Widget:SetScrollChild(child) self.scrollChild = child end
function Widget:UpdateScrollChildRect()
    self.scrollRange = math.max(0, self.scrollChild.height - self.height)
    self:SetVerticalScroll(self.offset or 0)
end
function Widget:SetVerticalScroll(offset)
    self.offset = math.min(offset, self.scrollRange)
    self:Fire("OnVerticalScroll", self.offset)
end
function Widget:SetupMenu(generator)
    local choices = {}
    generator(self, { CreateRadio = function(_, label, isSelected, select, value)
        choices[#choices + 1] = { label = label, isSelected = isSelected, select = select, value = value }
    end })
    self.choices = choices
end
function Widget:SignalUpdate()
    for _, choice in ipairs(self.choices) do
        if choice.isSelected(choice.value) then self:SetText(choice.label) end
    end
end
function Widget:CloseMenu() self.menuOpen = false end
function Widget:Show()
    if self.shown then return end
    self.shown = true
    self:Fire("OnShow")
end
function Widget:Hide()
    if not self.shown then return end
    self.shown = false
    self:Fire("OnHide")
end
function Widget:CreateFontString()
    local fontString = NewWidget(self)
    table.insert(self.fontStrings, fontString)
    return fontString
end
function Widget:CreateTexture() return NewWidget(self) end
function Widget:Click()
    if self.template == "UICheckButtonTemplate" then self:SetChecked(not self:GetChecked()) end
    self.scripts.OnClick(self)
end

function CreateFrame(_, name, owner, template)
    if fallbackPanel and template == "DefaultPanelTemplate" then error("template unavailable") end
    if fallbackSearch and template == "SearchBoxTemplate" then error("template unavailable") end
    if fallbackDropdown and template == "WowStyle1DropdownTemplate" then error("template unavailable") end
    local frame = NewWidget(owner, template)
    if template == "GameMenuButtonTemplate" or template == "UICheckButtonTemplate" then
        frame.Text = NewWidget(frame)
    end
    if template == "SearchBoxTemplate" then
        frame.Instructions = NewWidget(frame)
        frame.clearButton = NewWidget(frame)
        frame.clearButton:SetScript("OnClick", function() frame:SetText(""); frame:ClearFocus() end)
        frame:SetScript("OnTextChanged", function(self) self.Instructions:SetShown(self:GetText() == "") end)
    elseif template == "UIPanelScrollFrameTemplate" then
        frame.ScrollBar = NewWidget(frame)
    end
    if name then _G[name] = frame end
    frames[#frames + 1] = frame
    return frame
end

local action = "SIMPLETWEAKS_CLEAN_SCREENSHOT"
local context = {}
local keys = { "F1", "F2" }
local savedBindings = 0
C_KeyBindings = { GetBindingContextForAction = function(binding)
    assert(binding == action)
    return context
end }
function GetBindingKey(binding, _, requestedContext)
    assert(binding == action and requestedContext == context)
    return unpack(keys)
end
function GetBindingText(key) return key end
function GetBindingAction(key) return key == "F3" and "OTHER_ACTION" or "" end
function GetCurrentBindingSet() return 1 end
function SaveBindings(set) assert(set == 1); savedBindings = savedBindings + 1 end
function SetBinding(key, binding, requestedContext)
    assert(requestedContext == context)
    if binding then
        assert(binding == action)
        keys[#keys + 1] = key
    else
        for i, current in ipairs(keys) do
            if current == key then
                table.remove(keys, i)
                break
            end
        end
    end
    return true
end
function InCombatLockdown() return false end
function GetConvertedKeyOrButton(key) return key end
function CreateKeyChordStringUsingMetaKeyState(key) return key end
function IsKeyPressIgnoredForBinding() return false end

UIParent = NewWidget()
SlashCmdList = {}
local messages = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, message) messages[#messages + 1] = message end }
assert(loadfile("SimpleTweaks.lua"))("SimpleTweaks")

local ST = SimpleTweaks
SimpleTweaksDB = { unrelatedSavedSetting = 42 }

local calls = {}
local function Track(key)
    return function(...) calls[#calls + 1] = { key, ... } end
end
local callbacks = {
    disableMapFade = "UpdateMapFade",
    hideMacroNames = "RefreshMacroNames",
    hunterRangeIndicator = "SetNameplateIndicatorEnabled",
    hideStanceBar = "UpdateStanceBar",
    npcNameOnly = "RefreshNpcNameOnly",
    showFps = "UpdateFpsCounter",
    comboPoints = "RefreshComboPoints",
    farmHud = "UpdateFarmHudButton",
    instantLoot = "SetInstantLootEnabled",
    questTrackerOutline = "SetQuestTrackerOutline",
}
for key, callback in pairs(callbacks) do ST[callback] = Track(key) end
ST.SetLootReceiptEnabled = Track("lootReceiptEnabled")
ST.UpdateFarmHud = Track("farmHudOptions")
ST.OpenVistaHistory = Track("history")
ST.OptimizeScreenshotQuality = Track("optimize")
ST.RevertScreenshotQuality = Track("revert")
SimpleTweaksSwing = { SetEnabled = Track("swingTimer"), SetPreview = Track("swingPreview") }
SimpleTweaksFiveSec = { SetEnabled = Track("fiveSec"), SetPreview = Track("fiveSecPreview") }

local toc = assert(io.open("SimpleTweaks.toc"))
local settingsFiles = {
    ["SimpleTweaksLocalization.lua"] = true,
    ["SimpleTweaksUI.lua"] = true,
    ["SimpleTweaksRegistry.lua"] = true,
    ["SimpleTweaksOptions.lua"] = true,
    ["SimpleTweaksEvents.lua"] = true,
}
for path in toc:lines() do
    if settingsFiles[path] then
        assert(loadfile(path))("SimpleTweaks")
        settingsFiles[path] = nil
    end
end
toc:close()
assert(next(settingsFiles) == nil, "settings files loaded from TOC")

local function LoadSavedVariables(frame)
    frame:Fire("OnEvent", "ADDON_LOADED", "SimpleTweaks")
end
LoadSavedVariables(frames[#frames])
assert(SimpleTweaksDB.uiLanguage == "deDE" and SimpleTweaksDB.unrelatedSavedSetting == 42)
assert(ST.GetUILocale() == "deDE" and ST.GetUIString("settings") == "Einstellungen")
assert(ST.SetUILocale("enUS") == "enUS" and ST.GetUIString("settings") == "Settings")
assert(SimpleTweaksDB.uiLanguage == "enUS")
assert(ST.GetUIString("unknown", "fallback") == "fallback" and ST.GetUIString("unknown") == "unknown")
SimpleTweaksDB.uiLanguage = "unsupported"
assert(loadfile("SimpleTweaksEvents.lua"))()
LoadSavedVariables(frames[#frames])
assert(ST.GetUILocale() == "deDE" and SimpleTweaksDB.uiLanguage == "deDE")

fallbackPanel = true
local fallback, nativeTitle = ST.UI.CreatePanel(nil, UIParent)
assert(not nativeTitle and fallback.backdrop.edgeFile == "Interface\\Tooltips\\UI-Tooltip-Border")
ST.UI.SetPanelTitle(fallback, "Fallback title", nativeTitle)
fallbackPanel = false

fallbackSearch = true
local fallbackBox = ST.UI.CreateSearchBox(UIParent, "FallbackSearch")
assert(fallbackBox.template == "InputBoxTemplate" and not fallbackBox.autoFocus)
fallbackBox:SetText("query")
fallbackBox.focused = true
fallbackBox:Fire("OnEscapePressed")
assert(fallbackBox:GetText() == "" and not fallbackBox.focused)
fallbackSearch = false

fallbackDropdown = true
function UIDropDownMenu_Initialize(frame, initialize) frame.initialize = initialize end
function UIDropDownMenu_CreateInfo() return {} end
function UIDropDownMenu_AddButton(info, level) table.insert(level, info) end
function UIDropDownMenu_SetWidth(frame, width) frame:SetWidth(width) end
function UIDropDownMenu_SetText(frame, text) frame:SetText(text) end
local languages = { { label = "Deutsch", value = "deDE" }, { label = "English", value = "enUS" } }
local legacyDropdown, refreshLegacy = ST.UI.CreateDropdown(UIParent, "LegacyDropdown", 120, languages,
    ST.GetUILocale, function(value) ST.SetUILocale(value) end)
assert(legacyDropdown.template == "UIDropDownMenuTemplate")
refreshLegacy()
assert(legacyDropdown:GetText() == "Deutsch")
local choices = {}
legacyDropdown:initialize(choices)
assert(choices[1].checked and not choices[2].checked)
choices[2].func(nil, choices[2].arg1)
refreshLegacy()
assert(legacyDropdown:GetText() == "English" and SimpleTweaksDB.uiLanguage == "enUS")
UIDropDownMenu_Initialize = nil
local fallbackButton, refreshFallback = ST.UI.CreateDropdown(UIParent, "MissingDropdown", 120, languages,
    ST.GetUILocale, function(value) ST.SetUILocale(value) end)
refreshFallback()
assert(fallbackButton.template == "GameMenuButtonTemplate" and fallbackButton:GetText() == "English")
fallbackButton:Click()
refreshFallback()
assert(fallbackButton:GetText() == "Deutsch" and SimpleTweaksDB.uiLanguage == "deDE")
fallbackDropdown = false

assert(SLASH_SIMPLETWEAKS1 == "/tweaks")
SlashCmdList.SIMPLETWEAKS("")
local window = assert(SimpleTweaksOptionsWindow)
assert(window:IsShown() and window.template == "DefaultPanelTemplate" and window.strata == "DIALOG")
assert(window.title == "SimpleTweaks" and window.width == 780 and window.height == 540)

local search = assert(SimpleTweaksOptionsSearch)
local scroll = assert(SimpleTweaksOptionsScroll)
local pane, list = search.owner, scroll.scrollChild
local sidebar = pane.points.TOPLEFT[2]
assert(sidebar.owner == window and pane.owner == window and sidebar.width == 170)
assert(search.template == "SearchBoxTemplate" and search.Instructions.text == "Alle Tweaks durchsuchen")
assert(scroll.template == "UIPanelScrollFrameTemplate" and scroll.owner == pane and scroll.mouseWheel)
assert(list.owner == scroll and list.width == scroll.width and list.height > scroll.height and scroll.scrollRange > 0)

local function Control(parent, label)
    for _, frame in ipairs(frames) do
        if frame.owner == parent and (frame.text == label or frame.Text and frame.Text.text == label) then
            return frame
        end
    end
    error(label)
end

local function Region(parent, label)
    for _, region in ipairs(parent.fontStrings) do
        if region.text == label then return region end
    end
    error(label)
end

local navLabels = { "Alle Tweaks", "Oberfläche", "Kampf", "Welt & Komfort", "Screenshots" }
local nav = {}
for index, label in ipairs(navLabels) do
    nav[index] = Control(sidebar, label)
    assert(nav[index].template == "GameMenuButtonTemplate" and nav[index].selected == (index == 1))
    if index > 1 then assert(Region(list, label):IsShown()) end
end
assert(Region(pane, "Alle Tweaks"):IsShown())
assert(Region(sidebar, "Sprache"):IsShown())
local dropdown = Control(sidebar, "Deutsch")
assert(dropdown.template == "WowStyle1DropdownTemplate" and #dropdown.choices == 2)
assert(dropdown.point[1] == "BOTTOMLEFT")
assert(dropdown.choices[1].isSelected("deDE") and not dropdown.choices[2].isSelected("enUS"))

local expectedKeys = {
    "disableMapFade", "hideMacroNames", "hunterRangeIndicator", "hideStanceBar",
    "npcNameOnly", "showFps", "comboPoints", "swingTimer", "fiveSec", "farmHud",
    "instantLoot", "hideInterfaceScreenshot", "suppressAddonToasts", "questTrackerOutline",
}
local pageTitles = {
    swing = "Schwungtimer", fiveSec = "5-Sekunden-Regel", farmHud = "FarmHUD",
    loot = "Sofort plündern", screenshot = "Screenshot",
}
local categories = {}
for _, category in ipairs(ST.TweakRegistry.categories) do
    assert(not categories[category.id] and ST.GetUIString(category.label) ~= category.label)
    categories[category.id] = true
end
local entries = ST.TweakRegistry.entries
assert(#entries == #expectedKeys)
local seen = {}
for index, key in ipairs(expectedKeys) do
    local entry = entries[index]
    assert(entry.key == key and not seen[key] and categories[entry.category])
    seen[key] = true
    local check = assert(ST.optionChecks[key])
    local row = check.owner
    assert(check.template == "UICheckButtonTemplate" and row.owner == list and row:IsShown())
    assert(row.points.TOPLEFT[2] == list and row.points.TOPRIGHT[2] == list)
    assert(check.Text.text == ST.GetUIString(entry.label) and check.Text.text ~= entry.label)
    assert(#row.fontStrings == 1 and row.fontStrings[1].text == ST.GetUIString(entry.description))
    assert(row.fontStrings[1].text ~= entry.description)
    assert(check:GetChecked() == ST.DEFAULTS[key])
    local before = #calls
    check:Click()
    assert(SimpleTweaksDB[key] == not ST.DEFAULTS[key])
    if callbacks[key] or key == "swingTimer" or key == "fiveSec" then
        assert(#calls == before + 1 and calls[#calls][1] == key, key)
    else
        assert(#calls == before, key)
    end
end

local cursor
for _, category in ipairs(ST.TweakRegistry.categories) do
    local groupHeading = Region(list, ST.GetUIString(category.label))
    assert(not cursor or groupHeading.point[3] < cursor)
    cursor = groupHeading.point[3]
    for _, entry in ipairs(entries) do
        if entry.category == category.id then
            local row = ST.optionChecks[entry.key].owner
            assert(row.points.TOPLEFT[5] < cursor)
            cursor = row.points.TOPLEFT[5]
        end
    end
end

local function AssertVisible(expected)
    local keys = {}
    for _, key in ipairs(expected) do keys[key] = true end
    for _, key in ipairs(expectedKeys) do
        assert(ST.optionChecks[key].owner:IsShown() == (keys[key] == true), key)
    end
end

nav[2]:Click()
assert(nav[2].selected and not nav[1].selected and Region(pane, "Oberfläche"):IsShown())
assert(not Region(list, "Oberfläche"):IsShown() and list.height == scroll.height and scroll.offset == 0)
AssertVisible({ "hideMacroNames", "hideStanceBar", "npcNameOnly", "showFps", "suppressAddonToasts", "questTrackerOutline" })
search:SetText("  SCHWUNGTIMER  ")
assert(Region(pane, "Suchergebnisse"):IsShown() and nav[2].selected)
assert(Region(list, "Kampf"):IsShown() and not Region(list, "Oberfläche"):IsShown())
AssertVisible({ "swingTimer" })
search:SetText("SCHUSSREICHWEITE")
AssertVisible({ "hunterRangeIndicator" })
search:SetText("JÄGER")
AssertVisible({ "hunterRangeIndicator" })
search:SetText("[no results]")
AssertVisible({})
assert(Region(list, ST.GetUIString("searchEmpty")):IsShown() and list.height == scroll.height)
search.clearButton:Click()
assert(not Region(list, ST.GetUIString("categoryEmpty")):IsShown() and nav[2].selected)
AssertVisible({ "hideMacroNames", "hideStanceBar", "npcNameOnly", "showFps", "suppressAddonToasts", "questTrackerOutline" })
nav[3]:Click()
AssertVisible({ "hunterRangeIndicator", "comboPoints", "swingTimer", "fiveSec" })
search:SetText("mana")
nav[4]:Click()
assert(search:GetText() == "" and nav[4].selected and Region(pane, "Welt & Komfort"):IsShown())
AssertVisible({ "disableMapFade", "farmHud", "instantLoot" })
nav[5]:Click()
AssertVisible({ "hideInterfaceScreenshot" })
nav[1]:Click()
AssertVisible(expectedKeys)
scroll:SetVerticalScroll(130)
search:SetText("Weltkarte")
AssertVisible({ "disableMapFade" })
assert(scroll.offset == 0 and not search.Instructions:IsShown())
search:Fire("OnEscapePressed")
AssertVisible(expectedKeys)
assert(scroll.offset == 130 and search.Instructions:IsShown())

local pageButtons, pages, closeButtons = {}, {}, {}
for _, frame in ipairs(frames) do
    if frame.owner and frame.owner.owner == list and frame.text == "Einstellungen" then
        assert(frame.width == 108 and frame.height == 22)
        assert(frame.point[1] == "TOPRIGHT" and frame.point[2] == -8 and frame.point[3] == -6)
        pageButtons[frame.owner] = frame
    elseif frame.owner == UIParent and frame.title and frame ~= window then
        pages[frame.title] = frame
    elseif frame.template == "UIPanelCloseButtonDefaultAnchors" then
        closeButtons[frame.owner] = frame
        assert(frame:GetFrameLevel() > frame.owner:GetFrameLevel())
    end
end
for _, entry in ipairs(entries) do
    local button = pageButtons[ST.optionChecks[entry.key].owner]
    if not entry.page then
        assert(not button)
    else
        local popup = assert(pages[pageTitles[entry.page]])
        assert(button and not popup:IsShown())
        button:Click()
        assert(popup:IsShown() and popup.raised and popup.strata == "FULLSCREEN")
        if entry.page == "swing" or entry.page == "fiveSec" then
            assert(calls[#calls][1] == entry.page .. "Preview" and calls[#calls][3] == true)
        end
        button:Click()
        assert(not popup:IsShown())
        if entry.page == "swing" or entry.page == "fiveSec" then
            assert(calls[#calls][1] == entry.page .. "Preview" and calls[#calls][3] == false)
        end
    end
end

local farm = pages.FarmHUD
pageButtons[ST.optionChecks.farmHud.owner]:Click()
Control(farm, "Karte mit Blickrichtung drehen"):Click()
assert(SimpleTweaksDB.farmHudRotate and calls[#calls][1] == "farmHudOptions")
Control(farm, "Blaue Questbereiche anzeigen"):Click()
assert(not SimpleTweaksDB.farmHudQuestBlobs and calls[#calls][1] == "farmHudOptions")
Control(farm, "Groß"):Click()
assert(SimpleTweaksDB.farmHudSize == 560 and calls[#calls][1] == "farmHudOptions")
closeButtons[farm]:Click()
assert(not farm:IsShown())

local loot = pages["Sofort plündern"]
pageButtons[ST.optionChecks.instantLoot.owner]:Click()
Control(loot, "Lootfenster anzeigen"):Click()
assert(not SimpleTweaksDB.lootReceiptEnabled and calls[#calls][1] == "lootReceiptEnabled" and calls[#calls][2] == false)
assert(messages[#messages]:find("Einstellung geändert.", 1, true))
closeButtons[loot]:Click()

local screenshot = pages.Screenshot
pageButtons[ST.optionChecks.hideInterfaceScreenshot.owner]:Click()
local captureKey = Control(screenshot, "Tastenkürzel: F1")
local listener
for _, frame in ipairs(frames) do
    if frame.owner == screenshot and frame.events.UPDATE_BINDINGS then listener = frame end
end
assert(listener and not listener.keyboard)
captureKey:Click()
assert(listener.keyboard)
listener.scripts.OnKeyDown(listener, "F3")
assert(listener.keyboard and keys[1] == "F1" and savedBindings == 0)
listener.scripts.OnKeyDown(listener, "F4")
assert(not listener.keyboard and keys[1] == "F4" and keys[2] == "F2" and savedBindings == 1)
assert(captureKey.text == "Tastenkürzel: F4")
Control(screenshot, "FV Capture Funktionalität nutzen"):Click()
assert(SimpleTweaksDB.fvCaptureEnabled)
Control(screenshot, "Screenshot-Qualität optimieren"):Click()
assert(calls[#calls][1] == "optimize")
SimpleTweaksDB.screenshotQualityBackup = { format = "jpg", quality = "8" }
Control(screenshot, "Screenshot-Qualität optimieren"):Click()
local revert = Control(screenshot, "Originale Einstellungen wiederherstellen")
assert(revert.enabled)
revert:Click()
assert(calls[#calls][1] == "revert")
Control(screenshot, "Letzte 5 Vistas öffnen"):Click()
assert(not screenshot:IsShown() and calls[#calls][1] == "history" and calls[#calls][2] == window)
pageButtons[ST.optionChecks.hideInterfaceScreenshot.owner]:Click()
captureKey:Click()
local swing = pages.Schwungtimer
pageButtons[ST.optionChecks.swingTimer.owner]:Click()
closeButtons[window]:Click()
assert(not window:IsShown() and not screenshot:IsShown() and not listener.keyboard)
assert(swing:IsShown() and calls[#calls][1] == "swingPreview" and calls[#calls][3] == true)
closeButtons[swing]:Click()
assert(calls[#calls][1] == "swingPreview" and calls[#calls][3] == false)

SlashCmdList.SIMPLETWEAKS("optionen")
nav[4]:Click()
search:SetText("Geistregeneration")
AssertVisible({ "fiveSec" })
dropdown.choices[2].select(dropdown.choices[2].value)
assert(window:IsShown() and SimpleTweaksOptionsWindow == window)
assert(ST.GetUILocale() == "enUS" and SimpleTweaksDB.uiLanguage == "enUS")
assert(dropdown:GetText() == "English" and dropdown.choices[2].isSelected("enUS"))
assert(Region(sidebar, "Language"):IsShown() and Region(pane, "Search"):IsShown())
assert(Region(pane, "Search results"):IsShown() and search.Instructions.text == "Search all tweaks")
assert(Region(list, ST.GetUIString("searchEmpty")):IsShown())
AssertVisible({})
search:SetText("spirit-based")
AssertVisible({ "fiveSec" })
assert(nav[4].selected and nav[4]:GetText() == "World & convenience")
assert(Region(list, "Combat"):IsShown())
search.clearButton:Click()
assert(Region(pane, "World & convenience"):IsShown())
AssertVisible({ "disableMapFade", "farmHud", "instantLoot" })
assert(pageButtons[ST.optionChecks.swingTimer.owner].text == "Settings")
assert(ST.optionChecks.swingTimer.Text.text == "Swing timer")
for _, entry in ipairs(entries) do
    local check = ST.optionChecks[entry.key]
    assert(check.Text.text == ST.GetUIString(entry.label) and check.Text.text ~= entry.label)
    assert(check.owner.fontStrings[1].text == ST.GetUIString(entry.description))
    assert(check.owner.fontStrings[1].text ~= entry.description)
end
SlashCmdList.SIMPLETWEAKS("schwung aus")
assert(not SimpleTweaksDB.swingTimer and not ST.optionChecks.swingTimer:GetChecked())
assert(messages[#messages]:find("Swing timer disabled.", 1, true))
local savedLanguage = SimpleTweaksDB.uiLanguage
dropdown.choices[1].select(dropdown.choices[1].value)
assert(Region(pane, "Welt & Komfort"):IsShown() and SimpleTweaksDB.uiLanguage == "deDE")
SimpleTweaksDB.uiLanguage = savedLanguage
assert(loadfile("SimpleTweaksEvents.lua"))()
LoadSavedVariables(frames[#frames])
assert(ST.GetUILocale() == "enUS" and dropdown:GetText() == "English")
dropdown.choices[1].select(dropdown.choices[1].value)
SlashCmdList.SIMPLETWEAKS("map on")
assert(SimpleTweaksDB.disableMapFade and ST.optionChecks.disableMapFade:GetChecked())
assert(calls[#calls][1] == "disableMapFade" and calls[#calls][2] == true)
SlashCmdList.SIMPLETWEAKS("makros aus")
assert(not SimpleTweaksDB.hideMacroNames and not ST.optionChecks.hideMacroNames:GetChecked())
assert(messages[#messages]:find("Makronamen wiederhergestellt.", 1, true))

print("native settings layout, registry, categories, global search, scrolling, locales, callbacks, popups, bindings, and slash commands passed")
