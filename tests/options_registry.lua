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
    "SetJustifyH", "SetAllPoints", "SetBackdropColor", "SetBackdropBorderColor", "SetTexture",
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
function Widget:GetHeight() return self.height end
function Widget:SetVertexColor(...) self.vertexColor = { ... } end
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
    assert(self.enabled ~= false, "clicking a disabled widget")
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

GameTooltip = NewWidget()
function GameTooltip:SetOwner(owner) self.target = owner end
function GameTooltip:IsOwned(owner) return self:IsShown() and self.target == owner end
GameTooltip:Hide()

ColorPickerFrame = NewWidget()
ColorPickerFrame:Hide()
function ColorPickerFrame:SetColorRGB(r, g, b) self.r, self.g, self.b = r, g, b end
function ColorPickerFrame:GetColorRGB() return self.r, self.g, self.b end
function ColorPickerFrame:GetColorAlpha() return self.opacity end
function ColorPickerFrame:SetupColorPickerAndShow(info)
    self.swatchFunc, self.opacityFunc, self.cancelFunc = info.swatchFunc, info.opacityFunc, info.cancelFunc
    self.previousValues = { r = info.r, g = info.g, b = info.b, a = info.opacity }
    self.opacity = info.opacity
    self:SetColorRGB(info.r, info.g, info.b)
    self:Show()
end

local action = "SIMPLETWEAKS_CLEAN_SCREENSHOT"
local context = {}
local keys = { "F1", "F2" }
local savedBindings = 0
local failSaveCount, failSetKey = 0, nil
local inCombat = false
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
function SaveBindings(set)
    assert(set == 1)
    savedBindings = savedBindings + 1
    if failSaveCount > 0 then
        failSaveCount = failSaveCount - 1
        return false
    end
end
function SetBinding(key, binding, requestedContext)
    assert(requestedContext == context)
    if binding then
        assert(binding == action)
        if key == failSetKey then return false end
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
function InCombatLockdown() return inCombat end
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
for method, field in pairs({
    SetCircleSize = "CircleSize", SetBorderThickness = "BorderThickness", SetPie = "Pie",
    SetSpark = "Spark", SetLineAlpha = "LineA", SetLineThickness = "LineThickness",
    SetPlayerFrameAnchor = "AnchorPlayer",
}) do
    SimpleTweaksSwing[method] = function(value)
        SimpleTweaksDB["swingTimer" .. field] = value
        Track(method)(value)
    end
end
for method, field in pairs({ SetCircleColor = "Circle", SetBorderColor = "Border", SetBackColor = "Back" }) do
    SimpleTweaksSwing[method] = function(r, g, b, a)
        local prefix = "swingTimer" .. field
        SimpleTweaksDB[prefix .. "R"], SimpleTweaksDB[prefix .. "G"] = r, g
        SimpleTweaksDB[prefix .. "B"], SimpleTweaksDB[prefix .. "A"] = b, a
        Track(method)(r, g, b, a)
    end
end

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
    loot = "Sofort plündern", screenshot = "Screenshots und Forever Vistas",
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

local function SortPageRows(page)
    local rows = {}
    local bottom = 0
    for _, frame in ipairs(frames) do
        if frame.owner == page and frame.points.TOPLEFT then
            local top = -frame.points.TOPLEFT[3]
            assert(top > bottom and frame.height > 0)
            bottom = top + frame.height
            assert(bottom < page.height)
            rows[#rows + 1] = frame
        end
    end
    return rows
end

local function PageRow(page, label)
    for _, row in ipairs(SortPageRows(page)) do
        for _, region in ipairs(row.fontStrings) do
            if region.text == label then return row end
        end
    end
    error(label)
end

local function PageControl(page, label)
    for _, frame in ipairs(frames) do
        if frame.owner and frame.owner.owner == page
            and (frame.text == label or frame.Text and frame.Text.text == label) then
            return frame
        end
    end
    error(label)
end

local pageButtons = {}
local close = Control(window, nil)
assert(close.template == "UIPanelCloseButtonDefaultAnchors" and close:GetFrameLevel() > window:GetFrameLevel())
for _, frame in ipairs(frames) do
    if frame.owner and frame.owner.owner == list and frame.text == "Einstellungen" then
        assert(frame.width == 108 and frame.height == 22)
        assert(frame.point[1] == "TOPRIGHT" and frame.point[2] == -8 and frame.point[3] == -6)
        pageButtons[frame.owner] = frame
    end
end
local back = Control(pane, "Zurück")
assert(back.template == "GameMenuButtonTemplate" and not back:IsShown())

local pages = {}
local function EnterPage(key, title)
    local button = assert(pageButtons[ST.optionChecks[key].owner])
    assert(button.owner:IsShown())
    button:Click()
    assert(back:IsShown() and not search:IsShown() and Region(pane, title):IsShown())
    AssertVisible({})
    local page
    for _, frame in ipairs(frames) do
        assert(frame.owner ~= UIParent or not frame.title or frame == window, "separate configuration window")
        if frame.owner == list and frame:IsShown() then
            assert(not page, "multiple settings pages visible")
            page = frame
        end
    end
    assert(page and #SortPageRows(page) >= 2)
    assert(list.height == math.max(scroll.height, page.height) and scroll.offset == 0)
    if pages[key] then assert(page == pages[key], "page is reused") end
    pages[key] = page
    return page
end

for _, entry in ipairs(entries) do
    local button = pageButtons[ST.optionChecks[entry.key].owner]
    if not entry.page then
        assert(not button)
    else
        local page = EnterPage(entry.key, pageTitles[entry.page])
        if entry.page == "swing" or entry.page == "fiveSec" then
            assert(calls[#calls][1] == entry.page .. "Preview" and calls[#calls][3] == true and scroll.scrollRange > 0)
        end
        back:Click()
        assert(not page:IsShown() and not back:IsShown() and search:IsShown() and scroll.offset == 130)
        if entry.page == "swing" or entry.page == "fiveSec" then
            assert(calls[#calls][1] == entry.page .. "Preview" and calls[#calls][3] == false)
        end
    end
end

nav[2]:Click()
search:SetText("  E  ")
assert(scroll.scrollRange >= 75)
scroll:SetVerticalScroll(75)
local matchingRows = {}
for _, key in ipairs(expectedKeys) do
    if ST.optionChecks[key].owner:IsShown() then matchingRows[#matchingRows + 1] = key end
end
local swing = EnterPage("swingTimer", "Schwungtimer")
scroll:SetVerticalScroll(scroll.scrollRange)
assert(scroll.offset > 0)
back:Click()
assert(nav[2].selected and search:GetText() == "  E  " and scroll.offset == 75 and Region(pane, "Suchergebnisse"):IsShown())
AssertVisible(matchingRows)
search.clearButton:Click()
assert(scroll.offset == 0 and Region(pane, "Oberfläche"):IsShown())

nav[3]:Click()
EnterPage("swingTimer", "Schwungtimer")
for _, label in ipairs({ "Live-Vorschau", "Kreisanzeige", "Farben und Deckkraft", "Radiuslinie", "Position" }) do
    PageRow(swing, label)
end
local function ChangeTimerNumber(page, label, direction)
    Control(PageRow(page, label), direction):Click()
end
ChangeTimerNumber(swing, "Größe", "+")
assert(SimpleTweaksDB.swingTimerCircleSize == 12 and calls[#calls][1] == "SetCircleSize")
PageControl(swing, "Zunehmend"):Click()
assert(SimpleTweaksDB.swingTimerPie == "fill" and calls[#calls][1] == "SetPie")
PageControl(swing, "Abnehmend"):Click()
assert(SimpleTweaksDB.swingTimerPie == "drain" and calls[#calls][1] == "SetPie")
PageControl(swing, "Funke"):Click()
assert(SimpleTweaksDB.swingTimerSpark and calls[#calls][1] == "SetSpark")
ChangeTimerNumber(swing, "Randdicke", "+")
assert(SimpleTweaksDB.swingTimerBorderThickness == 2 and calls[#calls][1] == "SetBorderThickness")
ChangeTimerNumber(swing, "Deckkraft der Linie", "-")
assert(SimpleTweaksDB.swingTimerLineA == 0.95 and calls[#calls][1] == "SetLineAlpha")
ChangeTimerNumber(swing, "Liniendicke", "+")
assert(SimpleTweaksDB.swingTimerLineThickness == 2 and calls[#calls][1] == "SetLineThickness")
PageControl(swing, "Am Levelkreis des Spielerfensters verankern"):Click()
assert(SimpleTweaksDB.swingTimerAnchorPlayer and calls[#calls][1] == "SetPlayerFrameAnchor")

local swatchFields = {
    { "Füllfarbe und Deckkraft", "Fill color and opacity", "Circle", "SetCircleColor" },
    { "Randfarbe und Deckkraft", "Border color and opacity", "Border", "SetBorderColor" },
    { "Hintergrundfarbe und Deckkraft", "Background color and opacity", "Back", "SetBackColor" },
}
for _, swatch in ipairs(swatchFields) do
    local button = Control(PageRow(swing, swatch[1]), "")
    button:Fire("OnEnter")
    assert(GameTooltip:IsOwned(button) and GameTooltip:GetText() == swatch[1])
    button:Click()
    assert(ColorPickerFrame:IsShown() and ColorPickerFrame.raised)
    ColorPickerFrame:SetColorRGB(0.2, 0.3, 0.4)
    ColorPickerFrame.opacity = 0.5
    ColorPickerFrame.opacityFunc()
    assert(calls[#calls][1] == swatch[4] and SimpleTweaksDB["swingTimer" .. swatch[3] .. "A"] == 0.5)
end
local previousCalls = #calls
dropdown.choices[2].select("enUS")
assert(back:GetText() == "Back" and GameTooltip:GetText() == swatchFields[3][2])
assert(Region(pane, "Swing timer"):IsShown() and #calls == previousCalls and swing:IsShown())
for _, label in ipairs({ "Live preview", "Circle display", "Colors and opacity", "Radius line", "Position",
    "Size", "Fill direction", "Border thickness", "Line opacity", "Line thickness" }) do PageRow(swing, label) end
for _, label in ipairs({ "Filling", "Draining", "Spark", "Anchor to the player frame's level circle" }) do PageControl(swing, label) end
for _, swatch in ipairs(swatchFields) do PageRow(swing, swatch[2]) end
dropdown.choices[1].select("deDE")
nav[3]:Click()
assert(not swing:IsShown() and not ColorPickerFrame:IsShown() and not GameTooltip:IsShown())
assert(calls[#calls][1] == "swingPreview" and calls[#calls][3] == false)
previousCalls = #calls
ColorPickerFrame.swatchFunc()
assert(#calls == previousCalls, "hidden page's picker callback is inert")
local five = EnterPage("fiveSec", "5-Sekunden-Regel")
assert(calls[#calls][1] == "fiveSecPreview" and calls[#calls][3] == true)
assert(not pcall(PageRow, five, "Position"))
ChangeTimerNumber(five, "Größe", "+")
assert(SimpleTweaksDB.fiveSecCircleSize == 12)
PageControl(five, "Zunehmend"):Click()
assert(SimpleTweaksDB.fiveSecPie == "fill")
PageControl(five, "Funke"):Click()
assert(SimpleTweaksDB.fiveSecSpark)
ChangeTimerNumber(five, "Randdicke", "+")
ChangeTimerNumber(five, "Deckkraft der Linie", "-")
ChangeTimerNumber(five, "Liniendicke", "+")
assert(SimpleTweaksDB.fiveSecBorderThickness == 2 and SimpleTweaksDB.fiveSecLineA == 0.95 and SimpleTweaksDB.fiveSecLineThickness == 2)

local fill = Control(PageRow(five, swatchFields[1][1]), "")
local originalRed, originalAlpha = SimpleTweaksDB.fiveSecCircleR, SimpleTweaksDB.fiveSecCircleA
fill:Click()
ColorPickerFrame:SetColorRGB(0, 0, 0)
ColorPickerFrame.opacity = 0
ColorPickerFrame.swatchFunc()
assert(SimpleTweaksDB.fiveSecCircleR == 0 and SimpleTweaksDB.fiveSecCircleA == 0)
ColorPickerFrame.cancelFunc(ColorPickerFrame.previousValues)
assert(SimpleTweaksDB.fiveSecCircleR == originalRed and SimpleTweaksDB.fiveSecCircleA == originalAlpha)
dropdown.choices[2].select("enUS")
assert(Region(pane, "Five-second rule"):IsShown() and five:IsShown())
PageRow(five, "Live preview")
dropdown.choices[1].select("deDE")
close:Click()
assert(not window:IsShown() and not five:IsShown() and not ColorPickerFrame:IsShown())
assert(calls[#calls][1] == "fiveSecPreview" and calls[#calls][3] == false)
SlashCmdList.SIMPLETWEAKS("optionen")
assert(Region(pane, "Kampf"):IsShown() and not back:IsShown())

nav[4]:Click()
local farm = EnterPage("farmHud", "FarmHUD")
PageRow(farm, "Minimap-Projektion")
PageControl(farm, "Karte mit Blickrichtung drehen"):Click()
assert(SimpleTweaksDB.farmHudRotate and calls[#calls][1] == "farmHudOptions")
PageControl(farm, "Blaue Questbereiche anzeigen"):Click()
assert(not SimpleTweaksDB.farmHudQuestBlobs and calls[#calls][1] == "farmHudOptions")
PageControl(farm, "Groß"):Click()
assert(SimpleTweaksDB.farmHudSize == 560 and calls[#calls][1] == "farmHudOptions")
dropdown.choices[2].select("enUS")
PageRow(farm, "Minimap projection")
for _, label in ipairs({ "Rotate the map with your facing", "Show blue quest areas", "Small", "Medium", "Large" }) do
    PageControl(farm, label)
end
assert(farm:IsShown() and PageControl(farm, "Large").selected)
dropdown.choices[1].select("deDE")
back:Click()

local loot = EnterPage("instantLoot", "Sofort plündern")
PageRow(loot, "Beuteanzeige")
PageControl(loot, "Lootfenster anzeigen"):Click()
assert(not SimpleTweaksDB.lootReceiptEnabled and calls[#calls][1] == "lootReceiptEnabled" and calls[#calls][2] == false)
assert(messages[#messages]:find("Einstellung geändert.", 1, true))
dropdown.choices[2].select("enUS")
assert(Region(pane, "Instant loot"):IsShown())
PageRow(loot, "Loot display")
assert(not PageControl(loot, "Show loot receipt"):GetChecked())
dropdown.choices[1].select("deDE")
nav[5]:Click()
assert(not loot:IsShown() and Region(pane, "Screenshots"):IsShown())

local screenshot = EnterPage("hideInterfaceScreenshot", "Screenshots und Forever Vistas")
for _, label in ipairs({ "Tastenbelegung", "Bildqualität", "Forever Vistas" }) do PageRow(screenshot, label) end
local captureKey = PageControl(screenshot, "Tastenkürzel: F1")
local listener
for _, frame in ipairs(frames) do
    if frame.owner == screenshot and frame.events.UPDATE_BINDINGS then listener = frame end
end
assert(listener and not listener.keyboard and listener.events.PLAYER_REGEN_DISABLED and listener.events.PLAYER_REGEN_ENABLED)
inCombat = true
captureKey:Click()
assert(not listener.keyboard and captureKey:GetText() == ST.GetUIString("binding.combat"))
inCombat = false
listener:Fire("OnEvent", "PLAYER_REGEN_ENABLED")
assert(captureKey:GetText() == "Tastenkürzel: F1")
captureKey:Click()
assert(listener.keyboard and captureKey:GetText() == ST.GetUIString("binding.listening"))
listener:Fire("OnKeyDown", "F3")
assert(listener.keyboard and keys[1] == "F1" and savedBindings == 0)
assert(captureKey:GetText() == ST.GetUIString("binding.conflict"))
dropdown.choices[2].select("enUS")
assert(back:GetText() == "Back" and Region(pane, "Screenshots and Forever Vistas"):IsShown())
assert(screenshot:IsShown() and listener.keyboard and captureKey:GetText() == "Key already in use. Choose another key or press Esc.")
for _, label in ipairs({ "Key binding", "Image quality", "Forever Vistas" }) do PageRow(screenshot, label) end
for _, label in ipairs({ "Enable Forever Vistas Capture", "Open last 5 Vistas", "Optimize screenshot quality",
    "Restore original settings" }) do PageControl(screenshot, label) end
dropdown.choices[1].select("deDE")
listener:Fire("OnKeyDown", "F4")
assert(not listener.keyboard and keys[1] == "F4" and keys[2] == "F2" and savedBindings == 1)
assert(captureKey.text == "Tastenkürzel: F4")
failSaveCount = 1
captureKey:Click()
listener:Fire("OnKeyDown", "F5")
assert(listener.keyboard and keys[1] == "F4" and keys[2] == "F2" and savedBindings == 3)
assert(captureKey:GetText() == ST.GetUIString("binding.saveFailed"))
listener:Fire("OnKeyDown", "ESCAPE")
assert(not listener.keyboard and not listener.scripts.OnKeyDown and captureKey:GetText() == "Tastenkürzel: F4")

failSaveCount, failSetKey = 1, "F4"
captureKey:Click()
listener:Fire("OnKeyDown", "F6")
assert(not listener.keyboard and captureKey:GetText() == ST.GetUIString("binding.restoreFailed"))
failSetKey = nil
keys = {}
listener:Fire("OnEvent", "UPDATE_BINDINGS")
assert(captureKey:GetText() == "Tastenkürzel: Nicht belegt")
keys = { "F4", "F2" }
listener:Fire("OnEvent", "UPDATE_BINDINGS")
captureKey:Click()
inCombat = true
listener:Fire("OnEvent", "PLAYER_REGEN_DISABLED")
assert(not listener.keyboard and not listener.scripts.OnKeyDown)
inCombat = false
PageControl(screenshot, "Forever Vistas Capture aktivieren"):Click()
assert(SimpleTweaksDB.fvCaptureEnabled)
local optimize = PageControl(screenshot, "Screenshot-Qualität optimieren")
local revert = PageControl(screenshot, "Originale Einstellungen wiederherstellen")
assert(not revert.enabled)
optimize:Click()
assert(calls[#calls][1] == "optimize")
SimpleTweaksDB.screenshotQualityBackup = { format = "jpg", quality = "8" }
optimize:Click()
assert(revert.enabled)
revert:Click()
assert(calls[#calls][1] == "revert")
captureKey:Click()
PageControl(screenshot, "Letzte 5 Vistas öffnen"):Click()
assert(screenshot:IsShown() and not listener.keyboard and calls[#calls][1] == "history" and calls[#calls][2] == window)

local function AssertCaptureStopped()
    assert(not screenshot:IsShown() and not listener.keyboard and not listener.scripts.OnKeyDown and not next(listener.events))
    assert(captureKey:GetText() == "Tastenkürzel: F4")
end
captureKey:Click()
back:Click()
AssertCaptureStopped()
EnterPage("hideInterfaceScreenshot", "Screenshots und Forever Vistas")
captureKey:Click()
nav[3]:Click()
AssertCaptureStopped()
assert(nav[3].selected and Region(pane, "Kampf"):IsShown())

nav[5]:Click()
EnterPage("hideInterfaceScreenshot", "Screenshots und Forever Vistas")
captureKey:Click()
close:Click()
AssertCaptureStopped()
assert(not window:IsShown() and not back:IsShown())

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

print("native settings layout, registry, search, integrated pages, navigation, locales, previews, bindings, and slash commands passed")
