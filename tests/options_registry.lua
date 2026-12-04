local frames = {}
local fallbackPanel = false
local fallbackSearch = false
local fallbackDropdown = false
local Widget = {}
local function noOp() end
for _, method in ipairs({
    "SetMovable", "EnableMouse", "StartMoving", "StopMovingOrSizing",
    "SetTextColor", "SetColorTexture", "SetFontObject", "SetNormalFontObject",
    "SetAllPoints", "SetBackdropColor", "SetBackdropBorderColor", "SetTexture",
}) do
    Widget[method] = noOp
end

local function NewWidget(owner, template)
    return setmetatable({
        owner = owner, template = template, scripts = {}, hooks = {}, events = {}, shown = true, points = {},
        fontStrings = {}, width = 0, height = 0,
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
function Widget:GetParent() return self.owner end
function Widget:GetName() return self.name end
function Widget:GetLeft()
    local point = self.point
    if point and point[1] == "TOPLEFT" and point[3] == "BOTTOMLEFT" then return point[4] end
    if point and point[1] == "CENTER" then return (UIParent.width - self.width) / 2 end
end
function Widget:GetTop()
    local point = self.point
    if point and point[1] == "TOPLEFT" and point[3] == "BOTTOMLEFT" then return point[5] end
    if point and point[1] == "CENTER" then return (UIParent.height + self.height) / 2 end
end
function Widget:GetBottom()
    if self.bottom ~= nil then return self.bottom end
end
function Widget:SetClampedToScreen(value) self.clamped = value end
function Widget:IsClampedToScreen() return self.clamped end
function Widget:RegisterForDrag(...)
    self.registeredDrag = { ... }
end
function Widget:SetHitRectInsets(...) self.hitInsets = { ... } end
function Widget:SetJustifyH(value) self.justifyH = value end
function Widget:SetText(value)
    self.text = value
    if self.Text then self.Text:SetText(value) end
    self:Fire("OnTextChanged")
end
function Widget:GetText() return self.text or "" end
function Widget:SetAutoFocus(on) self.autoFocus = on end
function Widget:SetMaxLetters(value) self.maxLetters = value end
function Widget:ClearFocus() self.focused = false end
function Widget:SetFocus() self.focused = true end
function Widget:HighlightText() self.highlighted = true end
function Widget:SetTitle(value) self.title = value end
function Widget:SetBackdrop(value) self.backdrop = value end
function Widget:SetChecked(value) self.checked = value end
function Widget:GetChecked() return self.checked end
function Widget:GetFrameLevel() return self.frameLevel or 1 end
function Widget:SetFrameLevel(level) self.frameLevel = level end
function Widget:SetFrameStrata(strata) self.strata = strata end
function Widget:GetFrameStrata() return self.strata or "MEDIUM" end
function Widget:SetSize(width, height)
    if self.width == width and self.height == height then return end
    self.width, self.height = width, height
    self:Fire("OnSizeChanged", width, height)
end
function Widget:StartMoving() self.moving = true end
function Widget:SetWidth(width) self:SetSize(width, self.height) end
function Widget:SetHeight(height) self:SetSize(self.width, height) end
function Widget:GetSize() return self.width, self.height end
function Widget:GetWidth() return self.width end
function Widget:GetHeight() return self.height end
function Widget:GetEffectiveScale() return self.scale or 1 end
function Widget:GetFontString() return self.Text end
function Widget:SetWordWrap(wrap) self.wordWrap = wrap end
function Widget:GetStringHeight()
    local text = self:GetText():gsub("[\128-\191]", "")
    local small = self.font == "GameFontHighlightSmall" or self.font == "GameFontNormalSmall"
    local glyphWidth, lineHeight = small and 6 or 7, small and 11 or 13
    local columns = self.wordWrap and math.max(1, math.floor(self.width / glyphWidth)) or math.huge
    local length, lines = 0, 1
    for word in text:gmatch("%S+") do
        if length > 0 and length + 1 + #word > columns then length, lines = 0, lines + 1 end
        length = length == 0 and #word or length + 1 + #word
    end
    return lines * lineHeight
end
function Widget:SetNormalTexture(texture) self.normalTexture = texture end
function Widget:SetHighlightTexture(texture) self.highlightTexture = texture end
function Widget:SetPushedTexture(texture) self.pushedTexture = texture end
function Widget:SetResizable(resizable) self.resizable = resizable end
function Widget:SetResizeBounds(minWidth, minHeight, maxWidth, maxHeight)
    self:SetMinResize(minWidth, minHeight)
    self:SetMaxResize(maxWidth, maxHeight)
end
function Widget:SetMinResize(width, height) self.minWidth, self.minHeight = width, height end
function Widget:SetMaxResize(width, height) self.maxWidth, self.maxHeight = width, height end
function Widget:StartSizing(point, alwaysStartFromMouse)
    assert(self.resizable)
    assert(self.clamped == false and #self.registeredDrag == 0)
    assert(self.point and self.point[1] == "TOPLEFT" and self.point[2] == UIParent and self.point[3] == "BOTTOMLEFT")
    self.sizing, self.alwaysStartFromMouse = point, alwaysStartFromMouse
end
function Widget:StopMovingOrSizing() self.sizing = nil end
function Widget:ResizeTo(width, height)
    assert(self.sizing == "BOTTOMRIGHT")
    self:SetSize(math.max(self.minWidth, math.min(self.maxWidth, width)),
        math.max(self.minHeight, math.min(self.maxHeight, height)))
end
function Widget:SetVertexColor(...) self.vertexColor = { ... } end
function Widget:SetEnabled(on) self.enabled = on end
function Widget:EnableKeyboard(on) self.keyboard = on end
function Widget:SetPropagateKeyboardInput(on)
    assert(not InCombatLockdown(), "SetPropagateKeyboardInput is protected in combat")
    self.propagate = on
    self.propagateCalls = (self.propagateCalls or 0) + 1
end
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
function Widget:GetVerticalScroll()
    return self.offset or 0
end
function Widget:GetVerticalScrollRange()
    return self.scrollRange or 0
end
function Widget:SetupMenu(generator)
    local choices = {}
    generator(self, { CreateRadio = function(_, label, isSelected, select, value)
        choices[#choices + 1] = { label = label, isSelected = isSelected, select = select, value = value }
    end })
    self.choices = choices
    self:SignalUpdate()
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
function Widget:CreateFontString(_, _, font)
    local fontString = NewWidget(self)
    fontString.font = font
    table.insert(self.fontStrings, fontString)
    return fontString
end
function Widget:CreateTexture()
    local texture = NewWidget(self)
    self.lastTexture = texture
    return texture
end
function Widget:Click(button)
    assert(self.enabled ~= false, "clicking a disabled widget")
    if self.template == "UICheckButtonTemplate" then self:SetChecked(not self:GetChecked()) end
    self.scripts.OnClick(self, button)
end

function CreateFrame(_, name, owner, template)
    if fallbackPanel and template == "DefaultPanelTemplate" then error("template unavailable") end
    if fallbackSearch and template == "SearchBoxTemplate" then error("template unavailable") end
    if fallbackDropdown and template == "WowStyle1DropdownTemplate" then error("template unavailable") end
    local frame = NewWidget(owner, template)
    frame.name = name
    if template == "GameMenuButtonTemplate" or template == "UICheckButtonTemplate" then
        frame.Text = NewWidget(frame)
        frame.Text.font = "GameFontNormalSmall"
        if template == "UICheckButtonTemplate" then frame:SetSize(28, 28) end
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

local function NewPicker(modern)
    local picker = NewWidget()
    picker:Hide()
    picker:SetFrameStrata("DIALOG")
    function picker:SetSampleColor(r, g, b) self.r, self.g, self.b = r, g, b end
    function picker:GetColorRGB() return self.r, self.g, self.b end
    function picker:SetSampleAlpha(a) self.slider = modern and a or 1 - a end
    picker:SetScript("OnShow", function(self)
        self.slider = self.opacity
        self.opacityFunc()
    end)
    if modern then
        function picker:GetColorAlpha() return self.slider end
        function picker:SetupColorPickerAndShow(info)
            self.swatchFunc, self.opacityFunc, self.cancelFunc = info.swatchFunc, info.opacityFunc, info.cancelFunc
            self.hasOpacity, self.opacity = info.hasOpacity, info.opacity
            self.previousValues = { r = info.r, g = info.g, b = info.b, a = info.opacity }
            self:SetSampleColor(info.r, info.g, info.b)
            self.swatchFunc()
            self:Show()
        end
    else
        function picker:SetColorRGB(r, g, b)
            self:SetSampleColor(r, g, b)
            self.func()
        end
    end
    return picker
end

local action = "SIMPLETWEAKS_CLEAN_SCREENSHOT"
local emoteAction = "SIMPLETWEAKS_TOGGLE_EMOTE_WHEEL"
local context = {}
local keys = { "F1", "F2" }
local emoteKeys = { "F8" }
local savedBindings = 0
local failSaveCount, failSetKey = 0, nil
local inCombat = false
local function BindingBucket(binding)
    if binding == emoteAction then return emoteKeys end
    if binding == action then return keys end
end
C_KeyBindings = { GetBindingContextForAction = function(binding)
    assert(binding == action or binding == emoteAction, binding)
    return context
end }
function GetBindingKey(binding, _, requestedContext)
    assert(requestedContext == context)
    local bucket = BindingBucket(binding)
    assert(bucket, binding)
    return unpack(bucket)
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
        local bucket = BindingBucket(binding)
        assert(bucket, binding)
        if key == failSetKey then return false end
        bucket[#bucket + 1] = key
    else
        for _, bucket in ipairs({ keys, emoteKeys }) do
            for index, current in ipairs(bucket) do
                if current == key then
                    table.remove(bucket, index)
                    break
                end
            end
        end
    end
    return true
end
function InCombatLockdown() return inCombat end
function GetConvertedKeyOrButton(key) return key end
function CreateKeyChordStringUsingMetaKeyState(key) return key end
function IsKeyPressIgnoredForBinding() return false end

local cursorX, cursorY, leftMouseDown = 300, 300, false
function GetCursorPosition() return cursorX, cursorY end
function IsMouseButtonDown(button) return button == "LeftButton" and leftMouseDown end
UIParent = NewWidget()
UIParent:SetSize(1200, 800)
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
ST.CreateVistaHistoryPanel = function(parent, onSelect)
    local panel = CreateFrame("Frame", nil, parent)
    panel:SetHeight(344)
    function panel:SelectCapture()
        onSelect()
    end
    ST.testVistaHistoryPanel = panel
    return panel
end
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
for prefix, timer in pairs({ swingTimer = SimpleTweaksSwing, fiveSec = SimpleTweaksFiveSec }) do
    for method, field in pairs({ SetCircleColor = "Circle", SetBorderColor = "Border", SetBackColor = "Back" }) do
        timer[method] = function(r, g, b, a)
            local key = prefix .. field
            SimpleTweaksDB[key .. "R"], SimpleTweaksDB[key .. "G"] = r, g
            SimpleTweaksDB[key .. "B"], SimpleTweaksDB[key .. "A"] = b, a
            Track(method)(r, g, b, a)
        end
    end
end

local toc = assert(io.open("SimpleTweaks.toc"))
local settingsFiles = {
    ["SimpleTweaksEmoteCatalog.lua"] = true,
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

function RegisterGameMenuEscHandler()
    error("RegisterGameMenuEscHandler taints Blizzard Escape handling")
end
local function EscapeListener(frame)
    local listener
    for _, widget in ipairs(frames) do
        if widget.owner == frame and widget.template == "InsecureKeyboardInputPropagatorTemplate" then
            listener = widget
        end
    end
    return listener
end
local function PressEscape(frame)
    local listener = assert(EscapeListener(frame), "missing escape listener")
    assert(listener:IsShown() and listener.keyboard)
    listener:Fire("OnKeyDown", "ESCAPE")
    return listener.propagate == false
end
do
    local first = NewWidget()
    local second = NewWidget()
    first:Hide()
    second:Hide()
    first:SetFrameStrata("FULLSCREEN")
    second:SetFrameStrata("DIALOG")
    ST.UI.RegisterEscapeClose(first)
    ST.UI.RegisterEscapeClose(second)

    first:Show()
    second:Show()
    assert(PressEscape(second) == false and first:IsShown() and second:IsShown())
    assert(PressEscape(first))
    assert(not first:IsShown() and second:IsShown() and not EscapeListener(first):IsShown())
    assert(PressEscape(second))
    assert(not second:IsShown() and not EscapeListener(second):IsShown())

    local low = NewWidget()
    local high = NewWidget()
    low:Hide()
    high:Hide()
    low:SetFrameStrata("DIALOG")
    high:SetFrameStrata("DIALOG")
    low:SetFrameLevel(1)
    high:SetFrameLevel(4)
    ST.UI.RegisterEscapeClose(low)
    ST.UI.RegisterEscapeClose(high)
    ST.UI.RegisterEscapeClose(high)
    assert(#high.hooks.OnShow == 1)
    low:Show()
    high:Show()
    assert(PressEscape(high))
    assert(not high:IsShown() and low:IsShown())

    local older = NewWidget()
    local newer = NewWidget()
    older:Hide()
    newer:Hide()
    older:SetFrameStrata("DIALOG")
    newer:SetFrameStrata("DIALOG")
    older:SetFrameLevel(2)
    newer:SetFrameLevel(2)
    ST.UI.RegisterEscapeClose(older)
    ST.UI.RegisterEscapeClose(newer)
    older:Show()
    newer:Show()
    older:Hide()
    older:Show()
    assert(PressEscape(older))
    assert(not older:IsShown() and newer:IsShown())
    newer:Hide()

    local panel = NewWidget()
    local edit = NewWidget(panel)
    panel:Hide()
    panel:SetFrameStrata("FULLSCREEN")
    ST.UI.RegisterEscapeClose(panel)
    panel:Show()
    function GetCurrentKeyBoardFocus() return edit end
    assert(PressEscape(panel) == false)
    assert(panel:IsShown() and low:IsShown())
    GetCurrentKeyBoardFocus = nil
    assert(PressEscape(panel))
    assert(not panel:IsShown() and low:IsShown())
    assert(PressEscape(low))
    assert(not low:IsShown())

    local combatFrame = NewWidget()
    combatFrame:Hide()
    combatFrame:SetFrameStrata("DIALOG")
    ST.UI.RegisterEscapeClose(combatFrame)
    combatFrame:Show()
    inCombat = true
    local combatListener = assert(EscapeListener(combatFrame))
    combatListener:Fire("OnKeyDown", "ESCAPE")
    assert(not combatFrame:IsShown() and not combatListener.propagateCalls)
    inCombat = false
end
assert(SimpleTweaksDB.uiLanguage == "deDE" and SimpleTweaksDB.unrelatedSavedSetting == 42)
assert(ST.GetUILocale() == "deDE" and ST.GetUIString("settings") == "Einstellungen")
assert(ST.SetUILocale("enUS") == "enUS" and ST.GetUIString("settings") == "Settings")
assert(SimpleTweaksDB.uiLanguage == "enUS")
assert(ST.GetUIString("unknown", "fallback") == "fallback" and ST.GetUIString("unknown") == "unknown")
SimpleTweaksDB.uiLanguage = "unsupported"
assert(loadfile("SimpleTweaksEvents.lua"))()
LoadSavedVariables(frames[#frames])
assert(ST.GetUILocale() == "deDE" and SimpleTweaksDB.uiLanguage == "deDE")
assert(SimpleTweaksDB.farmHudShowMinimapButton == true and ST.GetRangeIndicatorPosition() == "leftOfHealthBar")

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
local legacyDropdown, refreshLegacy, sizeLegacy = ST.UI.CreateDropdown(UIParent, "LegacyDropdown", 120, languages,
    ST.GetUILocale, function(value) ST.SetUILocale(value) end)
assert(legacyDropdown.template == "UIDropDownMenuTemplate" and legacyDropdown.width == 88)
sizeLegacy(95)
assert(legacyDropdown.width == 63)
refreshLegacy()
assert(legacyDropdown:GetText() == "Deutsch")
local choices = {}
legacyDropdown:initialize(choices)
assert(choices[1].checked and not choices[2].checked)
choices[2].func(nil, choices[2].arg1)
refreshLegacy()
assert(legacyDropdown:GetText() == "English" and SimpleTweaksDB.uiLanguage == "enUS")
UIDropDownMenu_Initialize = nil
local fallbackButton, refreshFallback, sizeFallback = ST.UI.CreateDropdown(UIParent, "MissingDropdown", 120, languages,
    ST.GetUILocale, function(value) ST.SetUILocale(value) end)
refreshFallback()
assert(fallbackButton.template == "GameMenuButtonTemplate" and fallbackButton:GetText() == "English")
sizeFallback(95)
assert(fallbackButton.width == 95)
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
        if frame.owner == parent and frame.template ~= "InsecureKeyboardInputPropagatorTemplate"
            and (frame.text == label or frame.Text and frame.Text.text == label) then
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
    "instantLoot", "emoteWheel", "hideInterfaceScreenshot", "suppressAddonToasts", "questTrackerOutline",
}
local pageTitles = {
    swing = "Schwungtimer", fiveSec = "5-Sekunden-Regel", farmHud = "FarmHUD",
    hunterRange = "Jäger Reichweitenindikator",
    loot = "Sofort plündern", screenshot = "Screenshots und Forever Vistas",
    emoteWheel = "Emote-Rad",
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
AssertVisible({ "disableMapFade", "farmHud", "instantLoot", "emoteWheel" })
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
        if frame.owner == page and frame.points.TOPLEFT and frame.height > 0 then
            local top = -frame.points.TOPLEFT[3]
            assert(top > bottom)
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

local function AssertPageCheckbox(check)
    local point = check.Text.point
    assert(point and point[1] == "LEFT" and point[2] == check and point[3] == "RIGHT" and point[4] == 5)
    assert(check.Text.justifyH == "LEFT" and check.Text.wordWrap and check.Text.width > 0)
    assert(check.hitInsets and check.hitInsets[2] == -check.Text.width - 5)
    local overflow = math.max(0, (check.Text:GetStringHeight() - check:GetHeight()) / 2)
    assert(check.hitInsets[3] == -overflow and check.hitInsets[4] == -overflow)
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
AssertPageCheckbox(PageControl(swing, "Funke"))
assert(SimpleTweaksDB.swingTimerSpark and calls[#calls][1] == "SetSpark")
ChangeTimerNumber(swing, "Randdicke", "+")
assert(SimpleTweaksDB.swingTimerBorderThickness == 2 and calls[#calls][1] == "SetBorderThickness")
ChangeTimerNumber(swing, "Deckkraft der Linie", "-")
assert(SimpleTweaksDB.swingTimerLineA == 0.95 and calls[#calls][1] == "SetLineAlpha")
ChangeTimerNumber(swing, "Liniendicke", "+")
assert(SimpleTweaksDB.swingTimerLineThickness == 2 and calls[#calls][1] == "SetLineThickness")
PageControl(swing, "Am Levelkreis des Spielerfensters verankern"):Click()
AssertPageCheckbox(PageControl(swing, "Am Levelkreis des Spielerfensters verankern"))
assert(SimpleTweaksDB.swingTimerAnchorPlayer and calls[#calls][1] == "SetPlayerFrameAnchor")

local swatchFields = {
    { "Füllfarbe und Deckkraft", "Fill color and opacity", "Circle", "SetCircleColor" },
    { "Randfarbe und Deckkraft", "Border color and opacity", "Border", "SetBorderColor" },
    { "Hintergrundfarbe und Deckkraft", "Background color and opacity", "Back", "SetBackColor" },
}
local function CheckColor(key, expected, sample)
    for index, suffix in ipairs({ "R", "G", "B", "A" }) do
        assert(SimpleTweaksDB[key .. suffix] == expected[index], key .. suffix)
        assert(sample.vertexColor[index] == expected[index], key .. suffix .. " swatch")
    end
end

local function TestTimerSwatches(page, prefix)
    for _, modern in ipairs({ true, false }) do
        local picker = NewPicker(modern)
        ColorPickerFrame = picker
        local callback = modern and "swatchFunc" or "func"
        if modern then
            assert(not picker.SetColorRGB)
            OpacitySliderFrame = nil
        else
            assert(not picker.SetupColorPickerAndShow and not picker.GetColorAlpha)
            OpacitySliderFrame = { GetValue = function() return picker.slider end }
        end
        for _, swatch in ipairs(swatchFields) do
            local key = prefix .. swatch[3]
            local button = Control(PageRow(page, swatch[1]), "")
            local initial = { SimpleTweaksDB[key .. "R"], SimpleTweaksDB[key .. "G"],
                SimpleTweaksDB[key .. "B"], SimpleTweaksDB[key .. "A"] }
            local before = #calls
            button:Click()
            assert(picker:IsShown() and picker.raised and picker.strata == window.strata)
            if swatch == swatchFields[1] then
                assert(PressEscape(window) == false and window:IsShown() and picker:IsShown())
            end
            assert(picker.hasOpacity and picker.slider == (modern and initial[4] or 1 - initial[4]))
            assert(#calls == before, "picker setup should not overwrite saved RGBA")
            CheckColor(key, initial, button.lastTexture)

            picker:SetSampleColor(0, 0.125, 0.25)
            picker[callback]()
            picker:SetSampleAlpha(0)
            picker.opacityFunc()
            assert(calls[#calls][1] == swatch[4])
            CheckColor(key, { 0, 0.125, 0.25, 0 }, button.lastTexture)
            picker:Hide()
            picker.cancelFunc(picker.previousValues)
            CheckColor(key, initial, button.lastTexture)

            button:Click()
            picker:SetSampleColor(0.375, 0, 0.5)
            picker:SetSampleAlpha(0)
            picker:Hide()
            picker[callback]()
            picker.opacityFunc()
            CheckColor(key, { 0.375, 0, 0.5, 0 }, button.lastTexture)

            button:Click()
            picker:SetSampleColor(1, 1, 1)
            picker:SetSampleAlpha(1)
            picker[callback]()
            picker:Hide()
            picker.cancelFunc(picker.previousValues)
            CheckColor(key, { 0.375, 0, 0.5, 0 }, button.lastTexture)
        end

        local key = prefix .. "Circle"
        local fill = Control(PageRow(page, swatchFields[1][1]), "")
        picker:HookScript("OnShow", function(self)
            self:SetSampleColor(0.38, 0, 0.5)
            self:SetSampleAlpha(0.001)
        end)
        fill:Click()
        picker:Hide()
        picker[callback]()
        CheckColor(key, { 0.375, 0, 0.5, 0 }, fill.lastTexture)
    end
end

TestTimerSwatches(swing, "swingTimer")
for _, swatch in ipairs(swatchFields) do
    local button = Control(PageRow(swing, swatch[1]), "")
    button:Fire("OnEnter")
    assert(GameTooltip:IsOwned(button) and GameTooltip:GetText() == swatch[1])
end
Control(PageRow(swing, swatchFields[3][1]), ""):Click()
local abandoned = ColorPickerFrame.func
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
assert(not ColorPickerFrame.func and not ColorPickerFrame.opacityFunc and not ColorPickerFrame.cancelFunc)
assert(calls[#calls][1] == "swingPreview" and calls[#calls][3] == false)
previousCalls = #calls
abandoned()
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

TestTimerSwatches(five, "fiveSec")
ColorPickerFrame = NewPicker(true)
OpacitySliderFrame = nil
Control(PageRow(five, swatchFields[1][1]), ""):Click()
abandoned = ColorPickerFrame.swatchFunc
local otherOwner = function() end
ColorPickerFrame.swatchFunc, ColorPickerFrame.opacityFunc, ColorPickerFrame.cancelFunc = otherOwner, otherOwner, otherOwner
dropdown.choices[2].select("enUS")
assert(Region(pane, "Five-second rule"):IsShown() and five:IsShown())
PageRow(five, "Live preview")
dropdown.choices[1].select("deDE")
close:Click()
assert(not window:IsShown() and not five:IsShown() and ColorPickerFrame:IsShown())
assert(ColorPickerFrame.swatchFunc == otherOwner and ColorPickerFrame.cancelFunc == otherOwner)
assert(calls[#calls][1] == "fiveSecPreview" and calls[#calls][3] == false)
previousCalls = #calls
abandoned()
assert(#calls == previousCalls, "picker taken over by another owner should not update a hidden page")
ColorPickerFrame:Hide()
SlashCmdList.SIMPLETWEAKS("optionen")
assert(Region(pane, "Kampf"):IsShown() and not back:IsShown())

local range = EnterPage("hunterRangeIndicator", "Jäger Reichweitenindikator")
PageRow(range, "Namensplakette")
PageRow(range, "Position")
local position = PageControl(range, "Links vom Lebensbalken")
assert(position.template == "WowStyle1DropdownTemplate" and #position.choices == 3 and position.width == 186)
assert(position.choices[1].isSelected("leftOfHealthBar"))
assert(position.choices[2].label == "Über dem Namen" and position.choices[3].label == "Oben links")
position.choices[2].select("aboveName")
assert(SimpleTweaksDB.hunterRangeIndicatorPosition == "aboveName" and position.text == "Über dem Namen")
assert(calls[#calls][1] == "hunterRangeIndicator" and calls[#calls][2] == SimpleTweaksDB.hunterRangeIndicator)
dropdown.choices[2].select("enUS")
assert(Region(pane, "Hunter range indicator"):IsShown())
PageRow(range, "Nameplate")
assert(position.text == "Above Name" and position.choices[1].label == "Left of Health Bar")
assert(position.choices[3].label == "Top Left")
position.choices[1].select("leftOfHealthBar")
assert(position.text == "Left of Health Bar" and SimpleTweaksDB.hunterRangeIndicatorPosition == "leftOfHealthBar")
position.choices[3].select("topLeft")
assert(position.text == "Top Left" and SimpleTweaksDB.hunterRangeIndicatorPosition == "topLeft")
dropdown.choices[1].select("deDE")
back:Click()
assert(EnterPage("hunterRangeIndicator", "Jäger Reichweitenindikator") == range and position.text == "Oben links")
back:Click()

nav[4]:Click()
local farm = EnterPage("farmHud", "FarmHUD")
PageRow(farm, "Minimap-Projektion")
local farmButtonCheck = PageControl(farm, "Minimap-Knopf anzeigen")
AssertPageCheckbox(farmButtonCheck)
assert(farmButtonCheck:GetChecked())
farmButtonCheck:Click()
assert(not SimpleTweaksDB.farmHudShowMinimapButton and calls[#calls][1] == "farmHud")
assert(messages[#messages]:find("FarmHUD-Minimap-Knopf ausgeblendet.", 1, true))
PageControl(farm, "Karte mit Blickrichtung drehen"):Click()
AssertPageCheckbox(PageControl(farm, "Karte mit Blickrichtung drehen"))
assert(SimpleTweaksDB.farmHudRotate and calls[#calls][1] == "farmHudOptions")
PageControl(farm, "Blaue Questbereiche anzeigen"):Click()
AssertPageCheckbox(PageControl(farm, "Blaue Questbereiche anzeigen"))
assert(not SimpleTweaksDB.farmHudQuestBlobs and calls[#calls][1] == "farmHudOptions")
PageControl(farm, "Groß"):Click()
assert(SimpleTweaksDB.farmHudSize == 560 and calls[#calls][1] == "farmHudOptions")
dropdown.choices[2].select("enUS")
PageRow(farm, "Minimap projection")
for _, label in ipairs({ "Rotate the map with your facing", "Show blue quest areas", "Small", "Medium", "Large" }) do
    PageControl(farm, label)
end
assert(PageControl(farm, "Show Minimap Button") == farmButtonCheck and not farmButtonCheck:GetChecked())
farmButtonCheck:Click()
assert(SimpleTweaksDB.farmHudShowMinimapButton and calls[#calls][1] == "farmHud")
assert(messages[#messages]:find("FarmHUD minimap button enabled.", 1, true))
farmButtonCheck:Click()
assert(farm:IsShown() and PageControl(farm, "Large").selected)
back:Click()
local farmMasterCheck = ST.optionChecks.farmHud
farmMasterCheck:Click()
assert(not SimpleTweaksDB.farmHud and messages[#messages]:find("FarmHUD projection option disabled.", 1, true))
farmMasterCheck:Click()
assert(SimpleTweaksDB.farmHud and not SimpleTweaksDB.farmHudShowMinimapButton)
assert(messages[#messages]:find("FarmHUD projection option enabled.", 1, true))
dropdown.choices[1].select("deDE")
farmMasterCheck:Click()
assert(messages[#messages]:find("FarmHUD-Projektion in den Einstellungen deaktiviert.", 1, true))
farmMasterCheck:Click()
assert(messages[#messages]:find("FarmHUD-Projektion in den Einstellungen aktiviert.", 1, true))

local emotePage = EnterPage("emoteWheel", "Emote-Rad")
PageRow(emotePage, "Räder")
assert(PageControl(emotePage, "3 Räder").selected)
assert(not PageControl(emotePage, "1 Rad").selected and not PageControl(emotePage, "2 Räder").selected)
PageControl(emotePage, "1 Rad"):Click()
assert(SimpleTweaksDB.emoteWheelCount == 1 and PageControl(emotePage, "1 Rad").selected)
assert(not PageControl(emotePage, "3 Räder").selected)
PageControl(emotePage, "2 Räder"):Click()
assert(SimpleTweaksDB.emoteWheelCount == 2 and PageControl(emotePage, "2 Räder").selected)
PageControl(emotePage, "Position zurücksetzen"):Click()
local showClickButton = PageControl(emotePage, "Klick-Button anzeigen")
assert(showClickButton:GetChecked())
showClickButton:Click()
assert(SimpleTweaksDB.emoteWheelShowButton == false and messages[#messages]:find("Klick-Button ausgeblendet.", 1, true))
showClickButton:Click()
assert(SimpleTweaksDB.emoteWheelShowButton and messages[#messages]:find("Klick-Button angezeigt.", 1, true))
local hideTooltip = PageControl(emotePage, "Button-Tooltip ausblenden")
assert(not hideTooltip:GetChecked())
hideTooltip:Click()
assert(SimpleTweaksDB.emoteWheelHideButtonTooltip and messages[#messages]:find("Der Button zeigt keinen Tooltip.", 1, true))
hideTooltip:Click()
assert(not SimpleTweaksDB.emoteWheelHideButtonTooltip and messages[#messages]:find("Der Button zeigt den Tooltip.", 1, true))
PageRow(emotePage, "Tastenbelegung")
PageRow(emotePage, "Rad anpassen")
local namesOnly = PageControl(emotePage, "Nur den Namen anzeigen")
assert(not namesOnly:GetChecked())
namesOnly:Click()
assert(SimpleTweaksDB.emoteWheelNamesOnly and messages[#messages]:find("Nur der Emote-Name wird angezeigt.", 1, true))
namesOnly:Click()
assert(not SimpleTweaksDB.emoteWheelNamesOnly)
local hideIcons = PageControl(emotePage, "Icons ausblenden")
assert(not hideIcons:GetChecked())
hideIcons:Click()
assert(SimpleTweaksDB.emoteWheelHideListIcons and messages[#messages]:find("Die Emote-Liste zeigt nur Text.", 1, true))
hideIcons:Click()
assert(not SimpleTweaksDB.emoteWheelHideListIcons and messages[#messages]:find("Die Emote-Liste zeigt Icons.", 1, true))
local previewSlots = {}
for _, frame in ipairs(frames) do
    if frame.slot and frame.owner and frame.owner.owner == emotePage then
        previewSlots[frame.slot] = frame
    end
end
assert(previewSlots[1] and previewSlots[2] and previewSlots[12])
assert(math.abs(previewSlots[1].point[4]) > 8, "preview emotes sit between the spokes")
local picker = assert(SimpleTweaksEmotePick)
local pickScroll = assert(SimpleTweaksEmotePickScroll)
assert(not picker:IsShown() and picker:GetHeight() == 12 * 22 + 16 and pickScroll:GetHeight() == 12 * 22)
local function VisibleChoices()
    local list = {}
    for _, frame in ipairs(frames) do
        if frame.emoteId and frame:IsShown() and frame.owner and frame.owner.owner == pickScroll then
            list[#list + 1] = frame
        end
    end
    return list
end
previewSlots[1]:Click()
assert(previewSlots[1].chosen and picker:IsShown() and ST.EmoteWheelTokens(1)[1] == "WAVE")
assert(pickScroll:GetVerticalScrollRange() > pickScroll:GetHeight(), "the emote list scrolls inside a short window")
local openRows = VisibleChoices()
assert(#openRows == 12, "only the visible rows are built")
local highlighted
for _, row in ipairs(openRows) do
    if row.highlight:IsShown() then
        highlighted = row
    end
end
assert(highlighted and highlighted.label:GetText() == "Winken")
pickScroll:SetVerticalScroll(0)
pickScroll:Fire("OnMouseWheel", -1)
assert(pickScroll:GetVerticalScroll() == 22)
pickScroll:Fire("OnMouseWheel", 1)
assert(pickScroll:GetVerticalScroll() == 0)
local thumbGrip = assert(SimpleTweaksEmotePickThumb)
assert(thumbGrip.owner == picker and thumbGrip:GetWidth() > 5 and thumbGrip:IsShown())
thumbGrip:Fire("OnMouseDown", "RightButton")
assert(not thumbGrip.scripts.OnUpdate)
cursorX, cursorY, leftMouseDown = 400, 500, true
thumbGrip:Fire("OnMouseDown", "LeftButton")
assert(thumbGrip.scripts.OnUpdate)
local travel = pickScroll:GetHeight() - thumbGrip:GetHeight()
cursorY = 500 - travel / 2
thumbGrip:Fire("OnUpdate")
assert(math.abs(pickScroll:GetVerticalScroll() - pickScroll:GetVerticalScrollRange() / 2) < 1)
cursorY = 500 - travel - 40
thumbGrip:Fire("OnUpdate")
assert(math.abs(pickScroll:GetVerticalScroll() - pickScroll:GetVerticalScrollRange()) < 1)
leftMouseDown = false
thumbGrip:Fire("OnUpdate")
assert(not thumbGrip.scripts.OnUpdate, "releasing the mouse ends the scrollbar drag")
pickScroll:SetVerticalScroll(0)
local bareIcon = false
for _, row in ipairs(VisibleChoices()) do
    local emote = ST.EmoteByToken(row.emoteId)
    if emote and not emote.icon then
        assert(not row.icon:IsShown())
        bareIcon = true
    end
end
assert(bareIcon, "emotes without an icon leave the icon slot empty")
local top
for _, row in ipairs(VisibleChoices()) do
    local y = row.points.TOPLEFT and row.points.TOPLEFT[5] or 0
    if not top or y > (top.points.TOPLEFT and top.points.TOPLEFT[5] or -1) then
        top = row
    end
end
local firstId = top.emoteId
top:Click()
assert(ST.EmoteWheelTokens(1)[1] == firstId and ST.EmoteWheelTokens(1)[2] == "BOW" and not picker:IsShown())
previewSlots[1]:Click()
local other
for _, row in ipairs(VisibleChoices()) do
    if row.emoteId ~= firstId then
        other = row
        break
    end
end
assert(other)
local secondId = other.emoteId
other:Click()
assert(ST.EmoteWheelTokens(1)[1] == secondId and ST.EmoteWheelTokens(1)[2] == "BOW" and previewSlots[1].chosen)
previewSlots[2]:Click()
assert(picker:IsShown() and previewSlots[2].chosen and ST.EmoteWheelTokens(1)[1] == secondId and ST.EmoteWheelTokens(1)[2] == "BOW")
PageControl(emotePage, "Ausdruck"):Click()
assert(ST.EmoteWheelTokens(2)[1] == "LAUGH")
previewSlots[1]:Click()
assert(ST.EmoteWheelTokens(2)[1] == "LAUGH" and previewSlots[1].chosen, "switching wheels starts a new selection")
PageControl(emotePage, "Sozial"):Click()
PageControl(emotePage, "Rad zurücksetzen"):Click()
assert(ST.EmoteWheelTokens(1)[1] == "WAVE" and ST.EmoteWheelTokens(1)[2] == "BOW")
PageRow(emotePage, "Name")
local nameBox
for _, frame in ipairs(frames) do
    if frame.template == "InputBoxTemplate" and frame.owner and frame.owner.owner == emotePage then
        nameBox = frame
    end
end
assert(nameBox and nameBox:GetText() == "Sozial" and nameBox.maxLetters == 24)
local countButton = PageControl(emotePage, "1 Rad")
local socialButton = PageControl(emotePage, "Sozial")
local expression = PageControl(emotePage, "Ausdruck")
local posture = PageControl(emotePage, "Haltung")
assert(countButton.width == socialButton.width and socialButton.width == expression.width and expression.width == posture.width)
assert(countButton.point[1] == "LEFT" and socialButton.point[1] == "LEFT" and countButton.point[2] == socialButton.point[2])
assert(nameBox.point[2] == socialButton.point[2] + 5)
assert(math.abs(nameBox.width + 5 - (socialButton.width * 3 + 8)) < 0.01)
local hint
for _, row in ipairs(SortPageRows(emotePage)) do
    for _, region in ipairs(row.fontStrings) do
        if region.text == "Klick auf eine Position öffnet die Liste und ersetzt das Emote." then
            hint = region
        end
    end
end
assert(hint and hint.justifyH == "CENTER" and hint.points.TOPLEFT and hint.points.TOPRIGHT)
PageControl(emotePage, "Liste"):Click()
assert(SimpleTweaksDB.emoteWheelStyle == "list" and not hint:IsShown())
PageRow(emotePage, "Listen")
PageRow(emotePage, "Liste anpassen")
PageRow(emotePage, "Diese Liste")
PageRow(emotePage, "Anzahl Listen")
assert(PageControl(emotePage, "Liste zurücksetzen"))
assert(PageControl(emotePage, "1 Liste") and not PageControl(emotePage, "1 Liste").selected)
assert(PageControl(emotePage, "2 Listen").selected)
assert(PageControl(emotePage, "3 Listen") and not PageControl(emotePage, "3 Listen").selected)
local listRow
for _, frame in ipairs(frames) do
    if frame.listSlot == 1 and frame.owner and frame.owner.owner == emotePage then
        listRow = frame
    end
end
assert(listRow and listRow.owner:IsShown() and not previewSlots[1].owner:IsShown())
listRow:Click()
assert(picker:IsShown() and ST.EmoteWheelTokens(1)[1] == "WAVE")
local listChoice
for _, row in ipairs(VisibleChoices()) do
    if row.emoteId ~= "WAVE" then
        listChoice = row
        break
    end
end
assert(listChoice and listChoice.label:GetText() ~= "")
local listId = listChoice.emoteId
listChoice:Click()
assert(ST.EmoteWheelTokens(1)[1] == listId and not picker:IsShown())
PageControl(emotePage, "Liste zurücksetzen"):Click()
assert(ST.EmoteWheelTokens(1)[1] == "WAVE")
PageControl(emotePage, "Rad"):Click()
assert(SimpleTweaksDB.emoteWheelStyle == "wheel" and previewSlots[1].owner:IsShown())
previewSlots[12].bottom = 20
previewSlots[12]:Click()
assert(picker:IsShown() and picker.strata == "FULLSCREEN_DIALOG" and picker.raised)
assert(picker.point[1] == "BOTTOMLEFT" and picker.point[2] == previewSlots[12] and picker.point[3] == "TOPLEFT",
    "a slot near the bottom of the screen opens the list upward")
previewSlots[12].bottom = nil
picker:Hide()
PageRow(emotePage, "Räder")
assert(PageControl(emotePage, "2 Räder").selected)
nameBox:SetText("Freunde")
assert(ST.EmoteWheelName(1) == "Freunde" and PageControl(emotePage, "Freunde"))
nameBox:SetText("")
assert(ST.EmoteWheelName(1) == "Sozial" and PageControl(emotePage, "Sozial"))
local emoteKey = PageControl(emotePage, "Tastenkürzel: F8")
local resetPosition = PageControl(emotePage, "Position zurücksetzen")
local resetWheel = PageControl(emotePage, "Rad zurücksetzen")
assert(emoteKey.width == 228 and resetPosition.width == emoteKey.width and resetWheel.width == emoteKey.width)
assert(resetPosition.point[1] == "LEFT" and resetWheel.point[1] == "LEFT" and not resetPosition.point[2] and not resetWheel.point[2])
local emoteListener
for _, frame in ipairs(frames) do
    if frame.owner == emotePage and frame.events and frame.events.UPDATE_BINDINGS then
        emoteListener = frame
    end
end
assert(emoteListener and not emoteListener.keyboard)
inCombat = true
emoteKey:Click()
assert(not emoteListener.keyboard and emoteKey:GetText() == ST.GetUIString("binding.combat"))
inCombat = false
emoteListener:Fire("OnEvent", "PLAYER_REGEN_ENABLED")
assert(emoteKey:GetText() == "Tastenkürzel: F8")
emoteKey:Click()
assert(emoteListener.keyboard and emoteKey:GetText() == ST.GetUIString("binding.listening"))
emoteListener:Fire("OnKeyDown", "F3")
assert(emoteListener.keyboard and emoteKeys[1] == "F8" and savedBindings == 0)
emoteListener:Fire("OnKeyDown", "G")
assert(not emoteListener.keyboard and emoteKeys[1] == "G" and savedBindings == 1)
assert(emoteKey:GetText() == "Tastenkürzel: G")
savedBindings = 0
local useFavorites = PageControl(emotePage, "Favoriten verwenden")
local favoritesButton = PageControl(emotePage, "Favoriten")
assert(not useFavorites:GetChecked() and not favoritesButton:IsShown())
useFavorites:Click()
assert(SimpleTweaksDB.emoteWheelFavorites and favoritesButton:IsShown())
assert(messages[#messages]:find("Favoriten stehen an erster Stelle.", 1, true))
local haltung = PageControl(emotePage, "Haltung")
assert(favoritesButton.point[1] == "TOPLEFT" and favoritesButton.point[2] == haltung and favoritesButton.point[3] == "TOPRIGHT")
favoritesButton:Click()
PageControl(emotePage, "Liste"):Click()
local function ShownListRows()
    local count = 0
    for _, frame in ipairs(frames) do
        if frame.listSlot and frame:IsShown() and frame.marker and frame.marker.text == "•"
            and frame.owner and frame.owner.owner == emotePage then
            count = count + 1
        end
    end
    return count
end
assert(ShownListRows() == 1, "an empty favorites list starts with one row")
ST.SetEmoteWheelSlot(4, 1, "WAVE")
favoritesButton:Click()
assert(ShownListRows() == 2, "filling a favorite reveals the next row")
assert(ST.EmoteWheelTokens(4)[1] == "WAVE" and ST.EmoteWheelTokens(4)[2] == nil)
local function ListRow(slot)
    for _, frame in ipairs(frames) do
        if frame.listSlot == slot and frame:IsShown() and frame.owner and frame.owner.owner == emotePage then
            return frame
        end
    end
end
ListRow(1):Click("RightButton")
assert(ST.EmoteWheelTokens(4)[1] == nil and ShownListRows() == 1, "right-click removes a favorite")
PageControl(emotePage, "Sozial"):Click()
assert(ShownListRows() == 12, "each saved list row keeps a bullet")
local kept = ST.EmoteWheelTokens(1)[2]
ListRow(1):Click("RightButton")
assert(ST.EmoteWheelTokens(1)[1] == nil and ST.EmoteWheelTokens(1)[2] == kept and ShownListRows() == 12,
    "right-click clears that list row and leaves the others")
PageControl(emotePage, "Rad"):Click()
useFavorites:Click()
assert(not SimpleTweaksDB.emoteWheelFavorites and not favoritesButton:IsShown())
dropdown.choices[2].select("enUS")
PageRow(emotePage, "Wheels")
PageRow(emotePage, "Number of wheels")
PageRow(emotePage, "Key binding")
PageRow(emotePage, "Edit wheel")
assert(PageControl(emotePage, "Show only the name"))
assert(PageControl(emotePage, "Show click button"))
assert(emoteKey:GetText() == "Shortcut: G")
for _, label in ipairs({ "1 wheel", "2 wheels", "3 wheels", "Reset position", "Wheel", "List" }) do
    PageControl(emotePage, label)
end
assert(PageControl(emotePage, "2 wheels").selected)
PageControl(emotePage, "List"):Click()
PageRow(emotePage, "Lists")
PageRow(emotePage, "Number of lists")
assert(PageControl(emotePage, "1 list") and PageControl(emotePage, "2 lists").selected and PageControl(emotePage, "3 lists"))
PageControl(emotePage, "Wheel"):Click()
PageRow(emotePage, "Wheels")
PageControl(emotePage, "3 wheels"):Click()
assert(SimpleTweaksDB.emoteWheelCount == 3 and PageControl(emotePage, "3 wheels").selected)
dropdown.choices[1].select("deDE")
local emoteCheck = ST.optionChecks.emoteWheel
local emoteEnabled = SimpleTweaksDB.emoteWheel
emoteCheck:Click()
assert(SimpleTweaksDB.emoteWheel == not emoteEnabled)
assert(messages[#messages]:find(emoteEnabled and "Emote-Rad deaktiviert." or "Emote-Rad aktiviert.", 1, true))
emoteCheck:Click()
assert(SimpleTweaksDB.emoteWheel == emoteEnabled)
back:Click()

local loot = EnterPage("instantLoot", "Sofort plündern")
PageRow(loot, "Beuteanzeige")
PageControl(loot, "Lootfenster anzeigen"):Click()
assert(not SimpleTweaksDB.lootReceiptEnabled and calls[#calls][1] == "lootReceiptEnabled" and calls[#calls][2] == false)
assert(messages[#messages]:find("Lootfenster deaktiviert.", 1, true))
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
assert(captureKey.width == 228 and captureKey.Text.wordWrap)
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
for _, label in ipairs({ "Enable Forever Vistas Capture", "Optimize screenshot quality",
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
assert(PressEscape(window) and window:IsShown() and screenshot:IsShown())
captureKey:Click()
assert(listener.keyboard)
assert(PressEscape(window) and not listener.keyboard and window:IsShown() and screenshot:IsShown())
listener:Fire("OnKeyDown", "ESCAPE")
assert(not listener.keyboard and window:IsShown())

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
AssertPageCheckbox(PageControl(screenshot, "Forever Vistas Capture aktivieren"))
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
assert(listener.keyboard)
ST.testVistaHistoryPanel:SelectCapture()
assert(screenshot:IsShown() and not listener.keyboard)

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
AssertVisible({ "disableMapFade", "farmHud", "instantLoot", "emoteWheel" })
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

do
    local grip
    for _, frame in ipairs(frames) do
        if frame.owner == window and frame.normalTexture == "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up" then
            grip = frame
        end
    end
    assert(grip and grip.point[1] == "BOTTOMRIGHT" and window.resizable)
    assert(grip.highlightTexture:find("SizeGrabber%-Highlight") and grip.pushedTexture:find("SizeGrabber%-Down"))
    assert(window.minWidth == 700 and window.minHeight == 400
        and window.maxWidth == 1184 and window.maxHeight == 784)
    grip:Fire("OnMouseDown", "RightButton")
    assert(not window.sizing)

    local function BeginResize()
        cursorX, cursorY, leftMouseDown = 300, 300, true
        grip:Fire("OnMouseDown", "LeftButton")
        assert(ST.UI.IsPanelResizing(window) and grip.scripts.OnUpdate)
        return window:GetWidth(), window:GetHeight()
    end

    local function MoveResize(startWidth, startHeight, width, height)
        local scale = window:GetEffectiveScale()
        cursorX = 300 + (width - startWidth) * scale
        cursorY = 300 - (height - startHeight) * scale
        grip:Fire("OnUpdate")
    end

    local function Resize(width, height)
        local left, top = window:GetLeft(), window:GetTop()
        local startWidth, startHeight = BeginResize()
        assert(window.point[1] == "TOPLEFT" and window.point[2] == UIParent and window.point[3] == "BOTTOMLEFT")
        assert(window:GetLeft() == left and window:GetTop() == top, "resize start preserves the panel position")
        assert(not window.clamped and #window.registeredDrag == 0)
        assert(window.maxWidth <= UIParent.width - left and window.maxHeight <= top)
        window:Fire("OnDragStart")
        assert(not window.moving, "window drag cannot start during resizing")
        assert(captureKey.width == math.min(228, scroll.width - 24))
        MoveResize(startWidth, startHeight, width, height)
        assert(list.width == scroll.width and sidebar.width == 170)
        assert(scroll.offset <= list.height - scroll.height)
        leftMouseDown = false
        grip:Fire("OnMouseUp", "LeftButton")
        assert(not ST.UI.IsPanelResizing(window) and not grip.scripts.OnUpdate and window.clamped and #window.registeredDrag == 1)
        assert(window.maxWidth == math.max(1, UIParent.width - 16))
        assert(window.maxHeight == math.max(1, UIParent.height - 16))
        assert(SimpleTweaksDB.optionsWidth == window.width and SimpleTweaksDB.optionsHeight == window.height)
    end

    nav[1]:Click()
    local combo = ST.optionChecks.comboPoints
    local description = combo.owner.fontStrings[1]
    Resize(1010, 620)
    local wideLabel = combo.Text.width
    local wideDescription = description:GetStringHeight()
    scroll:SetVerticalScroll(90)
    Resize(100, 100)
    assert(window.width == 700 and window.height == 400 and scroll.width == 450 and scroll.height == 261)
    assert(combo.Text.width < wideLabel and scroll.offset == 90)
    assert(description:GetStringHeight() > wideDescription and combo.owner.height > 51)
    assert(pageButtons[ST.optionChecks.swingTimer.owner].width == 108)
    scroll:SetVerticalScroll(0)

    for _, locale in ipairs({ "deDE", "enUS" }) do
        ST.SetUILocale(locale)
        for _, button in ipairs(nav) do
            button:Click()
            Resize(900, 600)
            Resize(700, 400)
            assert(scroll.offset == 0)
        end
    end

    ST.SetUILocale("deDE")
    nav[1]:Click()
    search:SetText("  E  ")
    scroll:SetVerticalScroll(68)
    for _, entry in ipairs(entries) do
        if entry.page then
            local page = EnterPage(entry.key, pageTitles[entry.page])
            local before = #calls
            local smallHeight = page.height
            Resize(980, 600)
            SortPageRows(page)
            Resize(700, 400)
            assert(page.height == smallHeight and #calls == before)
            back:Click()
            assert(nav[1].selected and search:GetText() == "  E  " and scroll.offset == 68)
        end
    end
    search.clearButton:Click()
    EnterPage("hideInterfaceScreenshot", "Screenshots und Forever Vistas")
    assert(revert.point[3] == "BOTTOMLEFT" and captureKey.width == 228)
    captureKey:Click()
    Resize(900, 650)
    assert(revert.point[3] == "TOPRIGHT" and captureKey.width == 228 and listener.keyboard)
    dropdown.choices[2].select("enUS")
    Resize(700, 400)
    assert(revert.point[3] == "BOTTOMLEFT" and captureKey.width == 228 and listener.keyboard and captureKey:GetText() == "Press a key or Esc to cancel")
    dropdown.choices[1].select("deDE")
    back:Click()
    AssertCaptureStopped()

    Resize(5000, 5000)
    local preferredWidth = math.min(1184, UIParent.width - window.point[4])
    local preferredHeight = math.min(784, window.point[5])
    assert(window.width == preferredWidth and window.height == preferredHeight)
    local left, top = window:GetLeft(), window:GetTop()
    local width, height = window:GetSize()
    local savedWidth, savedHeight = SimpleTweaksDB.optionsWidth, SimpleTweaksDB.optionsHeight
    BeginResize()
    local sizingMaxWidth, sizingMaxHeight = window.maxWidth, window.maxHeight
    window:Fire("OnDragStop")
    assert(ST.UI.IsPanelResizing(window) and window.maxWidth == sizingMaxWidth and window.maxHeight == sizingMaxHeight)
    UIParent:SetSize(800, 600)
    assert(ST.UI.IsPanelResizing(window) and window.maxWidth == sizingMaxWidth and window.maxHeight == sizingMaxHeight)
    assert(window:GetLeft() == left and window:GetTop() == top and window.width == width and window.height == height)
    assert(SimpleTweaksDB.optionsWidth == savedWidth and SimpleTweaksDB.optionsHeight == savedHeight)
    window:Fire("OnDragStop")
    assert(ST.UI.IsPanelResizing(window), "window drag-stop cannot end the resize")
    leftMouseDown = false
    grip:Fire("OnUpdate")
    grip:Fire("OnMouseUp", "LeftButton")
    local screenMaxWidth, screenMaxHeight = 784, 584
    assert(not ST.UI.IsPanelResizing(window) and window.clamped)
    assert(window.minWidth == 700 and window.minHeight == 400)
    assert(window.maxWidth == screenMaxWidth and window.maxHeight == screenMaxHeight)
    assert(window.width == screenMaxWidth and window.height == screenMaxHeight)
    assert(SimpleTweaksDB.optionsWidth == preferredWidth and SimpleTweaksDB.optionsHeight == preferredHeight)

    UIParent:SetSize(400, 390)
    assert(window.width == 384 and window.height == 374)
    assert(SimpleTweaksDB.optionsWidth == preferredWidth and SimpleTweaksDB.optionsHeight == preferredHeight)
    local tinyRange = EnterPage("hunterRangeIndicator", "Jäger Reichweitenindikator")
    assert(position.width < 186 and position.point[1] == "TOPLEFT")
    SortPageRows(tinyRange)
    back:Click()
    local tinyScreenshot = EnterPage("hideInterfaceScreenshot", "Screenshots und Forever Vistas")
    assert(captureKey.width < 228)
    local captureCheckbox = PageControl(tinyScreenshot, "Forever Vistas Capture aktivieren")
    AssertPageCheckbox(captureCheckbox)
    assert(captureCheckbox.Text:GetStringHeight() > captureCheckbox:GetHeight())
    assert(captureCheckbox.hitInsets[3] < 0 and captureCheckbox.hitInsets[4] < 0)
    dropdown.choices[2].select("enUS")
    captureKey:Click()
    assert(listener.keyboard and captureKey.height > 24 and captureKey:GetText() == "Press a key or Esc to cancel")
    listener:Fire("OnKeyDown", "ESCAPE")
    assert(not listener.keyboard and captureKey.height >= 24)
    assert(PressEscape(window) and window:IsShown() and tinyScreenshot:IsShown())
    dropdown.choices[1].select("deDE")
    back:Click()
    assert(not tinyScreenshot:IsShown())

    UIParent:SetSize(1200, 800)
    assert(window.width == preferredWidth and window.height == preferredHeight, "expanding the screen restores preferred dimensions")
    assert(SimpleTweaksDB.optionsWidth == preferredWidth and SimpleTweaksDB.optionsHeight == preferredHeight)
    local narrowFarm = EnterPage("farmHud", "FarmHUD")
    local sizeRow = PageRow(narrowFarm, "Größe")
    local small, medium, large = Control(sizeRow, "Klein"), Control(sizeRow, "Mittel"), Control(sizeRow, "Groß")
    local normalHeight = sizeRow.height
    UIParent:SetSize(500, 390)
    assert(medium.point[2] == small and medium.point[3] == "TOPRIGHT")
    assert(large.point[2] == small and large.point[3] == "TOPLEFT" and large.point[5] == -small.height - 4)
    assert(sizeRow.height > normalHeight and small.width == 78 and medium.width == 78 and large.width == 78)
    UIParent:SetSize(400, 390)
    assert(medium.point[2] == small and medium.point[3] == "TOPLEFT")
    assert(large.point[2] == medium and large.point[3] == "TOPLEFT")
    assert(sizeRow.height >= 3 * large.height and large.width == 78)
    UIParent:SetSize(1200, 800)
    SortPageRows(narrowFarm)
    assert(window.width == preferredWidth and window.height == preferredHeight)
    assert(large.point[2] == medium and large.point[3] == "TOPRIGHT" and sizeRow.height == normalHeight)
    back:Click()

    local function TestFlushEdgeResize(width, height)
        window:ClearAllPoints()
        window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", UIParent.width - width, height)
        window:SetSize(width, height)
        ST.UI.SetPanelResizeBounds(window, 700, 400, 1184, 784)
        local startWidth, startHeight = BeginResize()
        assert(window.width <= window.maxWidth and window.height <= window.maxHeight)
        MoveResize(startWidth, startHeight, width, height)
        assert(window.width == width and window.height == height, "zero pointer movement must preserve size at the screen edge")
        MoveResize(startWidth, startHeight, width + 1, height + 1)
        assert(window.width == width and window.height == height, "outward movement must stop at the screen edge")
        MoveResize(startWidth, startHeight, width - 1, height - 1)
        if width == 700 then
            assert(window.width == 700 and window.height == 400, "the minimum size must hold at the screen edge")
        else
            assert(window.width == width - 1 and window.height == height - 1, "inward movement should resize smoothly")
        end
        leftMouseDown = false
        grip:Fire("OnMouseUp", "LeftButton")
        assert(SimpleTweaksDB.optionsWidth == window.width and SimpleTweaksDB.optionsHeight == window.height)
    end

    TestFlushEdgeResize(700, 400)
    TestFlushEdgeResize(900, 600)

    window:ClearAllPoints()
    window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 100, 600)
    window:SetSize(700, 400)
    window.scale = 2
    ST.UI.SetPanelResizeBounds(window, 700, 400, 1184, 784)
    local minStartWidth, minStartHeight = BeginResize()
    MoveResize(minStartWidth, minStartHeight, 699, 399)
    assert(window.width == 700 and window.height == 400, "minimum size must hold before reversing")
    MoveResize(minStartWidth, minStartHeight, 701, 401)
    assert(window.width == 701 and window.height == 401, "reversing at minimum must follow the cursor immediately")
    leftMouseDown = false
    grip:Fire("OnUpdate")
    assert(not ST.UI.IsPanelResizing(window) and not grip.scripts.OnUpdate,
        "polling must stop the drag after release even if OnMouseUp was lost")
    window.scale = nil

    local startWidth, startHeight = BeginResize()
    MoveResize(startWidth, startHeight, 882.5, 572.5)
    close:Click()
    assert(not ST.UI.IsPanelResizing(window) and SimpleTweaksDB.optionsWidth == 882.5 and SimpleTweaksDB.optionsHeight == 572.5)
    assert(loadfile("SimpleTweaksOptions.lua"))()
    ST.OpenOptions()
    local reopened = assert(SimpleTweaksOptionsWindow)
    assert(reopened ~= window and reopened.width == 882.5 and reopened.height == 572.5)

    local oldClient = NewWidget()
    oldClient.SetResizeBounds = false
    ST.UI.SetPanelResizeBounds(oldClient, 700, 400, 1184, 784)
    assert(oldClient.minWidth == 700 and oldClient.minHeight == 400 and oldClient.maxWidth == 1184 and oldClient.maxHeight == 784)
end

do
    local function ExpectMessage(command, text)
        SlashCmdList.SIMPLETWEAKS(command)
        assert(messages[#messages]:find(text, 1, true), messages[#messages])
    end

    ExpectMessage("map", "Karte nicht ausblenden: an. /tweaks karte an|aus")
    ExpectMessage("makros off", "Verwendung: /tweaks makros an|aus")
    ExpectMessage("emote", "Emote-Rad: an. /tweaks emote an|aus")
    assert(BINDING_NAME_SIMPLETWEAKS_CLEAN_SCREENSHOT == "Screenshot mit SimpleTweaks")
    assert(BINDING_NAME_SIMPLETWEAKS_TOGGLE_FARMHUD == "FarmHUD-Projektion umschalten")
    assert(BINDING_NAME_SIMPLETWEAKS_TOGGLE_EMOTE_WHEEL == "Emote-Rad halten")

    assert(loadfile("SimpleTweaksScreenshot.lua"))()
    SimpleTweaksDB.screenshotQualityBackup = nil
    assert(not ST.RevertScreenshotQuality())
    assert(messages[#messages]:find("Es sind keine ursprünglichen Screenshot-Einstellungen gespeichert.", 1, true))

    assert(loadfile("SimpleTweaksVistaCapture.lua"))()
    SimpleTweaksDB.vistaHistory = {}
    local historyPanel = ST.CreateVistaHistoryPanel(UIParent)
    assert(historyPanel and Region(historyPanel, "Noch keine Vistas aufgenommen."):IsShown())
    local historyRow
    local historyRows, historyInput = {}, nil
    for _, frame in ipairs(frames) do
        if frame.owner == historyPanel then
            if frame.template == "UIPanelButtonTemplate" then
                historyRows[#historyRows + 1] = frame
            elseif frame.template == "InputBoxTemplate" then
                historyInput = frame
            end
        end
    end
    historyRow = historyRows[1]
    assert(#historyRows == 10 and historyInput, "the inline list has ten buttons and a code field")
    for _, row in ipairs(historyRows) do
        assert(row.points.TOPLEFT[2] == 0 and row.points.RIGHT[2] == 0 and row.points.RIGHT[3] == 0)
    end
    local inputLeft = historyInput.points.TOPLEFT
    local inputRight = historyInput.points.RIGHT
    local historyInstruction = Region(historyPanel, "Aufnahme auswählen und Strg+C drücken:")
    assert(inputLeft[2] == historyInstruction and inputLeft[3] == "BOTTOMLEFT" and inputLeft[4] == 3,
        "the edit box left art is offset to align with the capture buttons")
    assert(inputRight[2] == historyPanel and inputRight[4] == 0,
        "the edit box right edge aligns with the capture buttons")
    local capture = { mapID = 1, x = 33.25, y = 44.12 }
    assert(ST.AddVistaCapture(capture))
    assert(not Region(historyPanel, "Noch keine Vistas aufgenommen."):IsShown())
    assert(historyRow and historyRow:IsShown() and historyRow:GetText():find("33.25, 44.12", 1, true))
    historyRow:Click()
    local historyEdit = Control(historyPanel, ST.EncodeVistaCapture(capture))
    assert(historyEdit.focused and historyEdit.highlighted)
    for index = 2, 11 do
        assert(ST.AddVistaCapture({ mapID = index, x = index, y = index }))
    end
    assert(#SimpleTweaksDB.vistaHistory == 10, "the history retains the ten latest captures")
    for index, row in ipairs(historyRows) do
        local expected = 12 - index
        assert(row:IsShown() and row:GetText():find(string.format("%.2f, %.2f", expected, expected), 1, true),
            "history rows display captures from newest to oldest")
    end
    ST.ShowVistaCaptureCode(capture)
    local copyWindow
    for _, frame in ipairs(frames) do
        if pcall(Region, frame, "Vista-Code kopieren") then copyWindow = frame end
    end
    assert(copyWindow and copyWindow:IsShown())
    local copyBox = Control(copyWindow, ST.EncodeVistaCapture(capture))
    assert(copyBox.focused and copyBox.highlighted)
    ST.SetUILocale("enUS")
    assert(not Region(historyPanel, "No Vistas captured yet."):IsShown())
    assert(Region(historyPanel, "Select a capture and press Ctrl+C:"):IsShown())
    assert(Region(copyWindow, "Copy Vista code"):IsShown() and copyBox.focused)
    assert(Region(copyWindow, "Press Ctrl+C to copy the code:"):IsShown())
    assert(copyBox:GetText() == ST.EncodeVistaCapture(capture))
    assert(SimpleTweaksOptionsWindow:IsShown())
    function GetCurrentKeyBoardFocus() return copyBox end
    assert(PressEscape(copyWindow) == false)
    assert(copyWindow:IsShown() and SimpleTweaksOptionsWindow:IsShown())
    copyBox:Fire("OnEscapePressed")
    assert(not copyWindow:IsShown())
    GetCurrentKeyBoardFocus = nil
    assert(PressEscape(SimpleTweaksOptionsWindow))
    assert(not SimpleTweaksOptionsWindow:IsShown())
    assert(not EscapeListener(SimpleTweaksOptionsWindow):IsShown())
    ExpectMessage("map", "Keep the map visible: on. /tweaks map on|off")
    ExpectMessage("karte off", "Usage: /tweaks karte an|aus")
    ExpectMessage("fsr", "/tweaks fsr on|off")
    ExpectMessage("rad aus", "Emote wheel disabled.")
    assert(not SimpleTweaksDB.emoteWheel and not ST.optionChecks.emoteWheel:GetChecked())
    assert(not ST.RevertScreenshotQuality())
    assert(messages[#messages]:find("There are no original screenshot settings to restore.", 1, true))
    assert(BINDING_NAME_SIMPLETWEAKS_CLEAN_SCREENSHOT == "Take screenshot with SimpleTweaks")
    assert(BINDING_NAME_SIMPLETWEAKS_TOGGLE_FARMHUD == "Toggle FarmHUD projection")
    assert(BINDING_NAME_SIMPLETWEAKS_TOGGLE_EMOTE_WHEEL == "Hold emote wheel")
    SimpleTweaksDB.suppressAddonToasts = false
    assert(loadfile("SimpleTweaksEvents.lua"))()
    LoadSavedVariables(frames[#frames])
    assert(messages[#messages]:find("Loaded. Use /tweaks to open settings.", 1, true))
    assert(not SimpleTweaksDB.farmHudShowMinimapButton and SimpleTweaksDB.hunterRangeIndicatorPosition == "topLeft")
end

print("native resize, settings layout, registry, search, navigation, locales, color pickers, previews, bindings, and slash commands passed")
