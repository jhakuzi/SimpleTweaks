local frames = {}
local fallbackPanel = false
local Widget = {}
local function noOp() end
for _, method in ipairs({
    "SetWidth", "SetClampedToScreen", "SetMovable",
    "EnableMouse", "RegisterForDrag", "StartMoving", "StopMovingOrSizing",
    "SetTextColor", "SetColorTexture", "SetFontObject", "SetNormalFontObject",
    "SetJustifyH", "SetAllPoints", "SetBackdropColor", "SetBackdropBorderColor",
}) do
    Widget[method] = noOp
end

local function NewWidget(owner, template)
    return setmetatable({
        owner = owner, template = template, scripts = {}, hooks = {}, events = {}, shown = true,
    }, { __index = Widget })
end

function Widget:SetScript(event, handler) self.scripts[event] = handler end
function Widget:HookScript(event, handler) self.hooks[event] = handler end
function Widget:Fire(event)
    if self.scripts[event] then self.scripts[event](self) end
    if self.hooks[event] then self.hooks[event](self) end
end
function Widget:RegisterEvent(event) self.events[event] = true end
function Widget:SetPoint(...) self.point = { ... } end
function Widget:SetText(value)
    self.text = value
    if self.Text then self.Text:SetText(value) end
end
function Widget:SetTitle(value) self.title = value end
function Widget:SetBackdrop(value) self.backdrop = value end
function Widget:SetChecked(value) self.checked = value end
function Widget:GetChecked() return self.checked end
function Widget:GetFrameLevel() return self.frameLevel or 1 end
function Widget:SetFrameLevel(level) self.frameLevel = level end
function Widget:SetFrameStrata(strata) self.strata = strata end
function Widget:SetSize(width, height) self.width, self.height = width, height end
function Widget:SetHeight(height) self.height = height end
function Widget:SetEnabled(on) self.enabled = on end
function Widget:EnableKeyboard(on) self.keyboard = on end
function Widget:Raise() self.raised = true end
function Widget:IsShown() return self.shown end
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
function Widget:CreateFontString() return NewWidget(self) end
function Widget:CreateTexture() return NewWidget(self) end
function Widget:Click()
    if self.template == "UICheckButtonTemplate" then self:SetChecked(not self:GetChecked()) end
    self.scripts.OnClick(self)
end

function CreateFrame(_, name, owner, template)
    if fallbackPanel and template == "DefaultPanelTemplate" then error("template unavailable") end
    local frame = NewWidget(owner, template)
    if template == "GameMenuButtonTemplate" or template == "UICheckButtonTemplate" then
        frame.Text = NewWidget(frame)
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
SimpleTweaksDB = {}
for key, value in pairs(ST.DEFAULTS) do SimpleTweaksDB[key] = value end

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
}
for path in toc:lines() do
    if settingsFiles[path] then
        assert(loadfile(path))("SimpleTweaks")
        settingsFiles[path] = nil
    end
end
toc:close()
assert(next(settingsFiles) == nil, "settings files loaded from TOC")

assert(ST.GetUILocale() == "deDE" and ST.GetUIString("settings") == "Einstellungen")
assert(ST.SetUILocale("enUS") == "enUS" and ST.GetUIString("settings") == "Settings")
assert(ST.GetUIString("unknown", "fallback") == "fallback" and ST.GetUIString("unknown") == "unknown")
assert(ST.SetUILocale("unsupported") == "deDE" and ST.GetUIString("settings") == "Einstellungen")

fallbackPanel = true
local fallback, nativeTitle = ST.UI.CreatePanel(nil, UIParent)
assert(not nativeTitle and fallback.backdrop.edgeFile == "Interface\\Tooltips\\UI-Tooltip-Border")
ST.UI.SetPanelTitle(fallback, "Fallback title", nativeTitle)
fallbackPanel = false

assert(SLASH_SIMPLETWEAKS1 == "/tweaks")
SlashCmdList.SIMPLETWEAKS("")
local window = assert(SimpleTweaksOptionsWindow)
assert(window:IsShown() and window.template == "DefaultPanelTemplate" and window.strata == "DIALOG")
assert(window.title == "SimpleTweaks" and window.width == 680 and window.height == 656)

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
    local y = -68 - (math.min(index, 13) - 1) * 44
    assert(check.owner == window and check.point[2] == (index == 14 and 350 or 28) and check.point[3] == y)
    assert(check.Text.text == ST.GetUIString(entry.label) and check.Text.text ~= entry.label)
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

local pageButtons, pages, closeButtons = {}, {}, {}
for _, frame in ipairs(frames) do
    if frame.owner == window and frame.text == "Einstellungen" then
        assert(frame.width == 118 and frame.height == 22)
        assert(frame.point[1] == "TOPLEFT" and frame.point[3] == "TOPLEFT")
        assert(frame.point[4] + frame.point[2].point[2] == 430 and frame.point[5] == 4)
        pageButtons[frame.point[2]] = frame
    elseif frame.owner == UIParent and frame.title and frame ~= window then
        pages[frame.title] = frame
    elseif frame.template == "UIPanelCloseButtonDefaultAnchors" then
        closeButtons[frame.owner] = frame
        assert(frame:GetFrameLevel() > frame.owner:GetFrameLevel())
    end
end
for _, entry in ipairs(entries) do
    local button = pageButtons[ST.optionChecks[entry.key]]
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

local function Control(parent, label)
    for _, frame in ipairs(frames) do
        if frame.owner == parent and (frame.text == label or frame.Text and frame.Text.text == label) then
            return frame
        end
    end
    error(label)
end

local farm = pages.FarmHUD
pageButtons[ST.optionChecks.farmHud]:Click()
Control(farm, "Karte mit Blickrichtung drehen"):Click()
assert(SimpleTweaksDB.farmHudRotate and calls[#calls][1] == "farmHudOptions")
Control(farm, "Blaue Questbereiche anzeigen"):Click()
assert(not SimpleTweaksDB.farmHudQuestBlobs and calls[#calls][1] == "farmHudOptions")
Control(farm, "Groß"):Click()
assert(SimpleTweaksDB.farmHudSize == 560 and calls[#calls][1] == "farmHudOptions")
closeButtons[farm]:Click()
assert(not farm:IsShown())

local loot = pages["Sofort plündern"]
pageButtons[ST.optionChecks.instantLoot]:Click()
Control(loot, "Lootfenster anzeigen"):Click()
assert(not SimpleTweaksDB.lootReceiptEnabled and calls[#calls][1] == "lootReceiptEnabled" and calls[#calls][2] == false)
assert(messages[#messages]:find("Einstellung geändert.", 1, true))
closeButtons[loot]:Click()

local screenshot = pages.Screenshot
pageButtons[ST.optionChecks.hideInterfaceScreenshot]:Click()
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
pageButtons[ST.optionChecks.hideInterfaceScreenshot]:Click()
captureKey:Click()
closeButtons[window]:Click()
assert(not window:IsShown() and not screenshot:IsShown() and not listener.keyboard)

ST.SetUILocale("enUS")
SlashCmdList.SIMPLETWEAKS("optionen")
assert(window:IsShown() and pageButtons[ST.optionChecks.swingTimer].text == "Settings")
assert(ST.optionChecks.swingTimer.Text.text == "Swing timer")
for _, entry in ipairs(entries) do
    assert(ST.optionChecks[entry.key].Text.text == ST.GetUIString(entry.label))
    assert(ST.optionChecks[entry.key].Text.text ~= entry.label)
end
SlashCmdList.SIMPLETWEAKS("schwung aus")
assert(not SimpleTweaksDB.swingTimer and not ST.optionChecks.swingTimer:GetChecked())
assert(messages[#messages]:find("Swing timer disabled.", 1, true))
ST.SetUILocale("deDE")
SlashCmdList.SIMPLETWEAKS("map on")
assert(SimpleTweaksDB.disableMapFade and ST.optionChecks.disableMapFade:GetChecked())
assert(calls[#calls][1] == "disableMapFade" and calls[#calls][2] == true)
SlashCmdList.SIMPLETWEAKS("makros aus")
assert(not SimpleTweaksDB.hideMacroNames and not ST.optionChecks.hideMacroNames:GetChecked())
assert(messages[#messages]:find("Makronamen wiederhergestellt.", 1, true))

print("options registry order, native layouts, toggle callbacks, popups, bindings, slash commands, and both locales passed")
