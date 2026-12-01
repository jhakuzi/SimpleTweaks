-- Einstellungsfenster und /tweaks.
local ST = SimpleTweaks
local UI = ST.UI
local L = ST.GetUIString
local registry = ST.TweakRegistry
local Print = ST.Print
local IsEnabled = ST.IsEnabled
local optionChecks = ST.optionChecks
local optionsWindow
local SWING_CIRCLE_SIZES = { 9, 12, 16, 20, 24, 32, 40, 48 }
local WINDOW_WIDTH, WINDOW_HEIGHT = 780, 540
local SIDEBAR_WIDTH = 170
local WINDOW_INSET, COLUMN_GAP = 14, 12
local CONTENT_WIDTH = WINDOW_WIDTH - WINDOW_INSET * 2 - SIDEBAR_WIDTH - COLUMN_GAP
local BODY_TOP, BODY_BOTTOM = 44, 16
local LIST_TOP, LIST_BOTTOM = 69, 10
local ROW_HEIGHT, GROUP_HEADING_HEIGHT = 51, 26
local ALL_CATEGORY = { id = "all", label = "category.all" }
local LANGUAGES = {
    { value = "deDE", label = "Deutsch" },
    { value = "enUS", label = "English" },
}
local SEARCH_FOLDS = { ["Ä"] = "ä", ["Ö"] = "ö", ["Ü"] = "ü", ["ẞ"] = "ß" }

local UpdateMapFade = ST.UpdateMapFade
local RefreshMacroNames = ST.RefreshMacroNames
local UpdateStanceBar = ST.UpdateStanceBar
local RefreshNpcNameOnly = ST.RefreshNpcNameOnly
local UpdateFpsCounter = ST.UpdateFpsCounter
local RefreshComboPoints = ST.RefreshComboPoints
local SetNameplateIndicatorEnabled = ST.SetNameplateIndicatorEnabled

local function SetOption(setting, enabled)
    SimpleTweaksDB[setting] = enabled

    if setting == "disableMapFade" then
        UpdateMapFade(enabled)
    elseif setting == "hideMacroNames" then
        RefreshMacroNames()
    elseif setting == "hideStanceBar" then
        UpdateStanceBar()
    elseif setting == "npcNameOnly" then
        RefreshNpcNameOnly()
    elseif setting == "showFps" then
        UpdateFpsCounter()
    elseif setting == "comboPoints" then
        RefreshComboPoints()
    elseif setting == "hunterRangeIndicator" then
        SetNameplateIndicatorEnabled(enabled)
    elseif setting == "farmHud" then
        ST.UpdateFarmHudButton()
    elseif setting == "farmHudRotate" or setting == "farmHudQuestBlobs" then
        ST.UpdateFarmHud()
    elseif setting == "swingTimer" and SimpleTweaksSwing and SimpleTweaksSwing.SetEnabled then
        SimpleTweaksSwing.SetEnabled(enabled)
    elseif setting == "fiveSec" and SimpleTweaksFiveSec and SimpleTweaksFiveSec.SetEnabled then
        SimpleTweaksFiveSec.SetEnabled(enabled)
    elseif setting == "instantLoot" then
        ST.SetInstantLootEnabled(enabled)
    elseif setting == "lootReceiptEnabled" then
        ST.SetLootReceiptEnabled(enabled)
    elseif setting == "questTrackerOutline" then
        ST.SetQuestTrackerOutline(enabled)
    end
    local messageKey = (enabled and "enabled." or "disabled.") .. setting
    Print(L(messageKey, L("optionChanged")))
    if optionChecks[setting] then optionChecks[setting]:SetChecked(enabled) end
end

local PAGE_INSET, CONTROL_COLUMN = 12, 222

local function CreatePage(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:Hide()
    frame:SetPoint("TOPLEFT", parent, "TOPLEFT")
    frame:SetPoint("TOPRIGHT", parent, "TOPRIGHT")
    return { frame = frame, height = 8, labels = {} }
end

local function PageRow(page, height)
    local row = CreateFrame("Frame", nil, page.frame)
    row:SetPoint("TOPLEFT", PAGE_INSET, -page.height)
    row:SetPoint("TOPRIGHT", -PAGE_INSET, -page.height)
    row:SetHeight(height)
    page.height = page.height + height + 4
    page.frame:SetHeight(page.height + 4)
    return row
end

local function PageText(page, widget, key)
    page.labels[#page.labels + 1] = { widget = widget, key = key }
    return widget
end

local function PageSection(page, key)
    if page.height > 8 then page.height = page.height + 8 end
    local row = PageRow(page, 19)
    local label = PageText(page, row:CreateFontString(nil, "ARTWORK", "GameFontNormal"), key)
    label:SetPoint("LEFT")
end

local function PageControlLabel(page, row, key)
    local label = PageText(page, row:CreateFontString(nil, "ARTWORK", "GameFontHighlight"), key)
    label:SetPoint("LEFT")
end

local function PageButton(page, row, key, width, onClick)
    local button = UI.CreateButton(row, "", width, 24)
    if key then PageText(page, button, key) end
    button:SetScript("OnClick", onClick)
    return button
end

local function PageCheckbox(page, key, onClick)
    local row = PageRow(page, 28)
    local check = UI.CreateCheckbox(row, "")
    PageText(page, check.Text, key)
    check:SetPoint("LEFT")
    check:SetHitRectInsets(0, -320, 0, 0)
    check:SetScript("OnClick", function(self) onClick(self:GetChecked()) end)
    return check
end

local function RefreshPageLocale(page)
    for _, label in ipairs(page.labels) do
        label.widget:SetText(L(label.key))
    end
    if page.refreshLocale then page.refreshLocale() end
end

local function BuildScreenshotSettings(page)
    page.titleKey = "page.screenshot"
    PageSection(page, "section.binding")
    local bindingRow = PageRow(page, 24)
    local keybindListener = CreateFrame("Frame", nil, page.frame)
    local keybindButton = PageButton(page, bindingRow, nil, 465)
    keybindButton:SetPoint("LEFT")

    local listeningForCaptureKey = false
    local captureBindingAction = "SIMPLETWEAKS_CLEAN_SCREENSHOT"
    local bindingStatus

    local function captureBindingContext()
        return C_KeyBindings.GetBindingContextForAction(captureBindingAction)
    end

    local function captureBindingKeys(context)
        return {GetBindingKey(captureBindingAction, nil, context)}
    end

    local function refreshCaptureKeybindButton()
        if bindingStatus then
            keybindButton:SetText(L(bindingStatus))
            return
        end
        local primary = GetBindingKey(captureBindingAction, nil, captureBindingContext())
        local shortcut = primary and (GetBindingText(primary) or primary) or L("binding.unbound")
        keybindButton:SetText(L("control.binding"):format(shortcut))
    end

    local function setBindingStatus(status)
        bindingStatus = status
        refreshCaptureKeybindButton()
    end

    local function stopCaptureKeyListening()
        listeningForCaptureKey = false
        keybindListener:EnableKeyboard(false)
        keybindListener:SetScript("OnKeyDown", nil)
        setBindingStatus(nil)
    end

    local function changeBinding(key, action, context)
        local ok, changed = pcall(SetBinding, key, action, context)
        return ok and changed
    end

    local function sameBindingKeys(actual, expected)
        if #actual ~= #expected then return false end
        for index, key in ipairs(expected) do
            if actual[index] ~= key then return false end
        end
        return true
    end

    -- Keep alternate shortcuts when replacing the primary key.
    local function setCaptureBindingKeys(context, keys)
        local current = captureBindingKeys(context)
        if sameBindingKeys(current, keys) then return true end
        for _, key in ipairs(current) do
            if not changeBinding(key, nil, context) then return false end
        end
        for _, key in ipairs(keys) do
            if not changeBinding(key, captureBindingAction, context) then return false end
        end

        return sameBindingKeys(captureBindingKeys(context), keys)
    end

    local function assignCaptureKey(key)
        local context = captureBindingContext()
        local oldKeys = captureBindingKeys(context)
        if key == oldKeys[1] then
            stopCaptureKeyListening()
            return
        end

        local conflict = GetBindingAction(key, nil, context)
        local activeAction = GetBindingAction(key, true)
        if (conflict and conflict ~= "" and conflict ~= captureBindingAction)
            or (activeAction and activeAction ~= "" and activeAction ~= captureBindingAction) then
            setBindingStatus("binding.conflict")
            return
        end

        local newKeys = {key}
        local replacesPrimary = true
        for _, oldKey in ipairs(oldKeys) do
            if oldKey == key then replacesPrimary = false end
        end
        for index, oldKey in ipairs(oldKeys) do
            if oldKey ~= key and (index > 1 or not replacesPrimary) then
                newKeys[#newKeys + 1] = oldKey
            end
        end

        local bindingSet = GetCurrentBindingSet()
        local changed = setCaptureBindingKeys(context, newKeys)
        local saved = false
        if changed then
            local ok, result = pcall(SaveBindings, bindingSet)
            saved = ok and result ~= false
        end
        if saved then
            stopCaptureKeyListening()
            return
        end

        local restored = setCaptureBindingKeys(context, oldKeys)
        if changed and restored then pcall(SaveBindings, bindingSet) end
        if restored then
            setBindingStatus("binding.saveFailed")
        else
            stopCaptureKeyListening()
            setBindingStatus("binding.restoreFailed")
        end
    end

    local function onCaptureKeyInput(_, input)
        if InCombatLockdown() or input == "ESCAPE" then
            stopCaptureKeyListening()
            return
        end
        local key = GetConvertedKeyOrButton(input)
        if not IsKeyPressIgnoredForBinding(key) then
            assignCaptureKey(CreateKeyChordStringUsingMetaKeyState(key))
        end
    end

    local function startCaptureKeyListening()
        if listeningForCaptureKey then
            stopCaptureKeyListening()
            return
        end
        if InCombatLockdown() then
            setBindingStatus("binding.combat")
            return
        end
        listeningForCaptureKey = true
        keybindListener:SetScript("OnKeyDown", onCaptureKeyInput)
        keybindListener:EnableKeyboard(true)
        setBindingStatus("binding.listening")
    end

    keybindListener:EnableKeyboard(false)
    keybindButton:SetScript("OnClick", startCaptureKeyListening)

    PageSection(page, "section.quality")
    local qualityRow = PageRow(page, 24)
    local optimizeButton = PageButton(page, qualityRow, "control.optimize", 228)
    optimizeButton:SetPoint("LEFT")
    local revertButton = PageButton(page, qualityRow, "control.revert", 228)
    revertButton:SetPoint("LEFT", optimizeButton, "RIGHT", 8, 0)

    PageSection(page, "section.vistas")
    local captureCheck = PageCheckbox(page, "control.capture", function(on)
        SetOption("fvCaptureEnabled", on)
    end)
    local historyRow = PageRow(page, 24)
    local historyButton = PageButton(page, historyRow, "control.history", 228, function()
        stopCaptureKeyListening()
        ST.OpenVistaHistory(optionsWindow)
    end)
    historyButton:SetPoint("LEFT")

    local function RefreshQualityButtons()
        local backup = SimpleTweaksDB.screenshotQualityBackup
        revertButton:SetEnabled(type(backup) == "table"
            and type(backup.format) == "string" and type(backup.quality) == "string")
    end
    optimizeButton:SetScript("OnClick", function()
        ST.OptimizeScreenshotQuality()
        RefreshQualityButtons()
    end)
    revertButton:SetScript("OnClick", function()
        ST.RevertScreenshotQuality()
        RefreshQualityButtons()
    end)

    page.enter = function()
        stopCaptureKeyListening()
        RefreshQualityButtons()
        captureCheck:SetChecked(IsEnabled("fvCaptureEnabled"))
        keybindListener:RegisterEvent("UPDATE_BINDINGS")
        keybindListener:RegisterEvent("PLAYER_REGEN_DISABLED")
        keybindListener:RegisterEvent("PLAYER_REGEN_ENABLED")
    end
    page.leave = function()
        keybindListener:UnregisterEvent("UPDATE_BINDINGS")
        keybindListener:UnregisterEvent("PLAYER_REGEN_DISABLED")
        keybindListener:UnregisterEvent("PLAYER_REGEN_ENABLED")
        stopCaptureKeyListening()
    end
    page.refreshLocale = refreshCaptureKeybindButton
    keybindListener:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_DISABLED" then
            stopCaptureKeyListening()
        elseif not listeningForCaptureKey then
            setBindingStatus(nil)
        end
    end)
end

local function ClampColor(value, fallback)
    value = tonumber(value)
    if not value or value ~= value then return fallback end
    return math.max(0, math.min(1, value))
end

local function OpenPageColorPicker(getColor, applyColor)
    local picker = ColorPickerFrame
    if not picker or not picker.SetColorRGB then return end

    local r, g, b, a = getColor()
    local modern = picker.SetupColorPickerAndShow
    local callbackField = modern and "swatchFunc" or "func"
    local active = true
    local function ReadAndApply()
        if not active or not picker.GetColorRGB then return end
        local ok, red, green, blue = pcall(picker.GetColorRGB, picker)
        if not ok or red == nil then return end

        local alpha
        if picker.GetColorAlpha then
            local read, value = pcall(picker.GetColorAlpha, picker)
            if read and type(value) == "number" then alpha = value end
        end
        if alpha == nil and type(picker.opacity) == "number" then
            alpha = modern and picker.opacity or 1 - picker.opacity
        end
        applyColor(red, green, blue, alpha or a)
    end
    local function Cancel(previous)
        if not active then return end
        if type(previous) ~= "table" then previous = {} end
        applyColor(previous.r or r, previous.g or g, previous.b or b, previous.a or a)
    end
    if modern then
        picker:SetupColorPickerAndShow({
            r = r, g = g, b = b, opacity = a, a = a, hasOpacity = true,
            swatchFunc = ReadAndApply, opacityFunc = ReadAndApply, cancelFunc = Cancel,
        })
    else
        picker.func = ReadAndApply
        picker.opacityFunc = ReadAndApply
        picker.hasOpacity = true
        picker.opacity = 1 - a
        picker.previousValues = { r = r, g = g, b = b, a = a }
        picker.cancelFunc = Cancel
        picker:SetColorRGB(r, g, b)
        picker:Hide()
        picker:Show()
    end
    if picker.Raise then picker:Raise() end

    return function()
        active = false
        if picker[callbackField] == ReadAndApply then picker:Hide() end
    end
end

local function PageStepper(page, key, read, step, format)
    local row = PageRow(page, 24)
    PageControlLabel(page, row, key)
    local value = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    local function Refresh()
        local current = read()
        value:SetText(format and format(current) or tostring(current))
    end
    local less = PageButton(page, row, nil, 24, function() step(-1); Refresh() end)
    local more = PageButton(page, row, nil, 24, function() step(1); Refresh() end)
    less:SetText("-")
    more:SetText("+")
    less:SetPoint("LEFT", CONTROL_COLUMN, 0)
    value:SetPoint("LEFT", less, "RIGHT", 4, 0)
    value:SetWidth(42)
    value:SetJustifyH("CENTER")
    more:SetPoint("LEFT", value, "RIGHT", 4, 0)
    return Refresh
end

local function PageChoices(page, key, choices, width, read, select)
    local row = PageRow(page, 24)
    PageControlLabel(page, row, key)
    local buttons = {}
    local function Refresh()
        local selected = read()
        for index, choice in ipairs(choices) do
            local button = buttons[index]
            if selected == choice[1] then button:LockHighlight() else button:UnlockHighlight() end
        end
    end
    for index, choice in ipairs(choices) do
        local value = choice[1]
        local button = PageButton(page, row, choice[2], width, function()
            select(value)
            Refresh()
        end)
        local previous = buttons[index - 1]
        if previous then
            button:SetPoint("LEFT", previous, "RIGHT", 4, 0)
        else
            button:SetPoint("LEFT", CONTROL_COLUMN, 0)
        end
        buttons[index] = button
    end
    return Refresh
end

local function BuildTimerSettings(page, prefix, mod)
    local function DB(field) return SimpleTweaksDB[prefix .. field] end
    local function Apply(field, method, value)
        if mod and mod[method] then
            mod[method](value)
        else
            SimpleTweaksDB[prefix .. field] = value
        end
    end
    local function Integer(field, fallback)
        local value = tonumber(DB(field)) or fallback
        return math.floor(math.max(1, math.min(8, value)) + 0.5)
    end
    local function SizeIndex()
        local size = tonumber(DB("CircleSize")) or 9
        local best, distance = 1, math.huge
        for index, candidate in ipairs(SWING_CIRCLE_SIZES) do
            local difference = math.abs(candidate - size)
            if difference < distance then best, distance = index, difference end
        end
        return best
    end
    local function ReadBorder()
        local size = tonumber(DB("CircleSize")) or 9
        return Integer("BorderThickness", math.max(1, math.floor(size / 9 + 0.5)))
    end
    local function ReadLineThickness() return Integer("LineThickness", 1) end
    local function ReadLineOpacity() return math.floor(ClampColor(DB("LineA"), 1) * 100 + 0.5) end

    PageSection(page, "section.preview")
    local previewRow = PageRow(page, 112)
    local preview = UI.CreateInset(previewRow)
    preview:SetAllPoints()
    preview:EnableMouse(false)

    PageSection(page, "section.circle")
    local refreshBorder
    local refreshSize = PageStepper(page, "control.size", function()
        return SWING_CIRCLE_SIZES[SizeIndex()]
    end, function(direction)
        local index = math.max(1, math.min(#SWING_CIRCLE_SIZES, SizeIndex() + direction))
        Apply("CircleSize", "SetCircleSize", SWING_CIRCLE_SIZES[index])
        refreshBorder()
    end)
    local refreshPie = PageChoices(page, "control.direction",
        { { "drain", "control.draining" }, { "fill", "control.filling" } }, 96, function()
            return DB("Pie") == "fill" and "fill" or "drain"
        end, function(value)
            Apply("Pie", "SetPie", value)
        end)
    local spark = PageCheckbox(page, "control.spark", function(on)
        Apply("Spark", "SetSpark", on and true or false)
    end)

    PageSection(page, "section.colors")
    local closePicker
    local swatches = {}
    local function AddSwatch(key, field, method, defaults)
        local row = PageRow(page, 24)
        PageControlLabel(page, row, key)
        local function ReadColor()
            return ClampColor(DB(field .. "R"), defaults[1]), ClampColor(DB(field .. "G"), defaults[2]),
                ClampColor(DB(field .. "B"), defaults[3]), ClampColor(DB(field .. "A"), defaults[4])
        end

        local sample
        local button = PageButton(page, row, nil, 36, function()
            if closePicker then closePicker() end
            closePicker = OpenPageColorPicker(ReadColor, function(r, g, b, a)
                sample:SetVertexColor(r, g, b, a)
                if mod and mod[method] then
                    mod[method](r, g, b, a)
                else
                    local keyPrefix = prefix .. field
                    SimpleTweaksDB[keyPrefix .. "R"] = r
                    SimpleTweaksDB[keyPrefix .. "G"] = g
                    SimpleTweaksDB[keyPrefix .. "B"] = b
                    SimpleTweaksDB[keyPrefix .. "A"] = a
                end
            end)
        end)
        button:SetPoint("LEFT", CONTROL_COLUMN, 0)
        sample = button:CreateTexture(nil, "ARTWORK")
        sample:SetTexture("Interface\\Buttons\\WHITE8X8")
        sample:SetSize(14, 14)
        sample:SetPoint("CENTER")
        local function ShowTooltip(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(L(key), 1, 0.85, 0.55)
            GameTooltip:Show()
        end
        local function HideTooltip(self)
            if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end
        button:SetScript("OnEnter", ShowTooltip)
        button:SetScript("OnLeave", HideTooltip)
        swatches[#swatches + 1] = {
            button = button, showTooltip = ShowTooltip, hideTooltip = HideTooltip,
            refresh = function() sample:SetVertexColor(ReadColor()) end,
        }
    end
    AddSwatch("control.fillColor", "Circle", "SetCircleColor", { 1, 0.86, 0.55, 1 })
    AddSwatch("control.borderColor", "Border", "SetBorderColor", { 0, 0, 0, 1 })
    AddSwatch("control.backgroundColor", "Back", "SetBackColor", { 0.02, 0.02, 0.02, 0.82 })
    refreshBorder = PageStepper(page, "control.borderThickness", ReadBorder, function(direction)
        Apply("BorderThickness", "SetBorderThickness", math.max(1, math.min(8, ReadBorder() + direction)))
    end)

    PageSection(page, "section.line")
    local refreshLineOpacity = PageStepper(page, "control.lineOpacity", ReadLineOpacity, function(direction)
        local opacity = math.max(0, math.min(100, ReadLineOpacity() + direction * 5))
        Apply("LineA", "SetLineAlpha", opacity / 100)
    end, function(value) return value .. "%" end)
    local refreshLineThickness = PageStepper(page, "control.lineThickness", ReadLineThickness, function(direction)
        Apply("LineThickness", "SetLineThickness", math.max(1, math.min(8, ReadLineThickness() + direction)))
    end)

    local anchorCheck
    if prefix == "swingTimer" then
        PageSection(page, "section.position")
        anchorCheck = PageCheckbox(page, "control.playerAnchor", function(on)
            Apply("AnchorPlayer", "SetPlayerFrameAnchor", on)
        end)
    end

    page.enter = function()
        refreshSize()
        refreshPie()
        refreshBorder()
        refreshLineOpacity()
        refreshLineThickness()
        spark:SetChecked(DB("Spark"))
        for _, swatch in ipairs(swatches) do swatch.refresh() end
        if anchorCheck then anchorCheck:SetChecked(DB("AnchorPlayer")) end
        if mod and mod.SetPreview then mod.SetPreview(preview, true) end
    end
    page.leave = function()
        if closePicker then closePicker(); closePicker = nil end
        for _, swatch in ipairs(swatches) do swatch.hideTooltip(swatch.button) end
        if mod and mod.SetPreview then mod.SetPreview(nil, false) end
    end
    page.refreshLocale = function()
        for _, swatch in ipairs(swatches) do
            if GameTooltip:IsOwned(swatch.button) then swatch.showTooltip(swatch.button) end
        end
    end
end

local function BuildFarmHudSettings(page)
    PageSection(page, "section.minimap")
    local rotate = PageCheckbox(page, "control.rotate", function(on) SetOption("farmHudRotate", on) end)
    local questAreas = PageCheckbox(page, "control.questAreas", function(on) SetOption("farmHudQuestBlobs", on) end)
    local refreshSize = PageChoices(page, "control.size",
        { { 320, "control.small" }, { 440, "control.medium" }, { 560, "control.large" } }, 78, function()
            return SimpleTweaksDB.farmHudSize
        end, function(size)
            SimpleTweaksDB.farmHudSize = size
            ST.UpdateFarmHud()
        end)
    page.enter = function()
        rotate:SetChecked(SimpleTweaksDB.farmHudRotate)
        questAreas:SetChecked(SimpleTweaksDB.farmHudQuestBlobs)
        refreshSize()
    end
end

local function BuildLootSettings(page)
    PageSection(page, "section.loot")
    local receipt = PageCheckbox(page, "control.lootReceipt", function(on) SetOption("lootReceiptEnabled", on) end)
    page.enter = function() receipt:SetChecked(SimpleTweaksDB.lootReceiptEnabled) end
end

local PAGE_BUILDERS = {
    swing = function(page) BuildTimerSettings(page, "swingTimer", SimpleTweaksSwing) end,
    fiveSec = function(page) BuildTimerSettings(page, "fiveSec", SimpleTweaksFiveSec) end,
    farmHud = BuildFarmHudSettings,
    loot = BuildLootSettings,
    screenshot = BuildScreenshotSettings,
}

local function FoldSearch(text)
    for upper, lower in pairs(SEARCH_FOLDS) do
        text = text:gsub(upper, lower)
    end
    return text:lower()
end

local function BuildOptionsContent(window)
    local sidebar = UI.CreateInset(window)
    sidebar:SetWidth(SIDEBAR_WIDTH)
    sidebar:SetPoint("TOPLEFT", WINDOW_INSET, -BODY_TOP)
    sidebar:SetPoint("BOTTOMLEFT", WINDOW_INSET, BODY_BOTTOM)

    local pane = UI.CreateInset(window)
    pane:SetPoint("TOPLEFT", sidebar, "TOPRIGHT", COLUMN_GAP, 0)
    pane:SetPoint("BOTTOMRIGHT", -WINDOW_INSET, BODY_BOTTOM)
    local heading = pane:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    heading:SetPoint("TOPLEFT", 14, -10)

    local back = UI.CreateButton(pane, "", 90, 24)
    back:SetPoint("TOPRIGHT", -17, -9)
    back:Hide()

    local searchLabel = pane:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    searchLabel:SetPoint("TOPLEFT", 14, -43)
    local search = UI.CreateSearchBox(pane, "SimpleTweaksOptionsSearch")
    search:SetPoint("TOPLEFT", searchLabel, "TOPRIGHT", 12, 5)
    search:SetPoint("TOPRIGHT", -17, -38)
    search:SetHeight(22)
    search:SetMaxLetters(80)

    local viewWidth = CONTENT_WIDTH - 40
    local viewHeight = WINDOW_HEIGHT - BODY_TOP - BODY_BOTTOM - LIST_TOP - LIST_BOTTOM
    local scroll, list = UI.CreateScrollFrame(pane, "SimpleTweaksOptionsScroll", viewWidth, viewHeight, ROW_HEIGHT)
    scroll:SetPoint("TOPLEFT", 10, -LIST_TOP)

    local empty = list:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    empty:SetPoint("TOPLEFT", 8, -14)
    empty:SetPoint("TOPRIGHT", -8, -14)
    empty:SetJustifyH("LEFT")

    local groups, groupsById = {}, {}
    for _, category in ipairs(registry.categories) do
        local title = list:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        local group = { category = category, title = title, rows = {} }
        groups[#groups + 1] = group
        groupsById[category.id] = group
    end

    local openPage
    local textWidth = viewWidth - 166
    for _, tweak in ipairs(registry.entries) do
        local key = tweak.key
        local row = CreateFrame("Frame", nil, list)
        row:SetHeight(ROW_HEIGHT)

        local check = UI.CreateCheckbox(row, "")
        check:SetPoint("TOPLEFT", 8, -1)
        check.Text:ClearAllPoints()
        check.Text:SetPoint("LEFT", check, "RIGHT", 3, 0)
        check.Text:SetWidth(textWidth)
        check.Text:SetJustifyH("LEFT")
        check:SetHitRectInsets(0, -textWidth, 0, 0)
        check:SetChecked(IsEnabled(key))
        check:SetScript("OnClick", function(self) SetOption(key, self:GetChecked()) end)
        optionChecks[key] = check

        local description = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        description:SetPoint("TOPLEFT", check.Text, "BOTTOMLEFT", 0, -2)
        description:SetWidth(textWidth)
        description:SetJustifyH("LEFT")
        description:SetTextColor(0.79, 0.73, 0.63)

        local settings
        if tweak.page then
            settings = UI.CreateButton(row, "", 108, 22)
            settings:SetPoint("TOPRIGHT", -8, -6)
            settings:SetScript("OnClick", function() openPage(tweak) end)
        end
        local rows = groupsById[tweak.category].rows
        rows[#rows + 1] = { frame = row, tweak = tweak, check = check, description = description, settings = settings }
    end

    local selected, query, previousScroll = ALL_CATEGORY, "", 0
    local navigation = {}
    local viewOffset = 0
    local pages, activePage, returnOffset = {}, nil, 0

    local function LayoutScroll(height, offset)
        height = math.max(viewHeight, height)
        list:SetHeight(height)
        scroll:UpdateScrollChildRect()
        scroll:SetVerticalScroll(math.min(offset, height - viewHeight))
    end

    local function RenderContent(offset)
        local searching = query ~= ""
        heading:SetText(L(searching and "searchResults" or selected.label))
        local grouped = searching or selected == ALL_CATEGORY
        local y = 0
        for _, group in ipairs(groups) do
            local available = grouped or selected == group.category
            local showTitle = false
            for _, row in ipairs(group.rows) do
                local matches = available and (not searching or row.searchText:find(query, 1, true))
                row.frame:SetShown(not not matches)
                if matches then
                    if grouped and not showTitle then
                        if y > 0 then y = y + 8 end
                        group.title:ClearAllPoints()
                        group.title:SetPoint("TOPLEFT", 9, -y - 5)
                        showTitle = true
                        y = y + GROUP_HEADING_HEIGHT
                    end
                    row.frame:ClearAllPoints()
                    row.frame:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -y)
                    row.frame:SetPoint("TOPRIGHT", list, "TOPRIGHT", 0, -y)
                    y = y + ROW_HEIGHT
                end
            end
            group.title:SetShown(showTitle)
        end
        empty:SetShown(y == 0)
        empty:SetText(L(searching and "searchEmpty" or "categoryEmpty"))
        LayoutScroll(y + 6, offset)
    end

    local function ReturnToList(category)
        local page = activePage
        if not page then return end
        if page.leave then page.leave() end
        page.frame:Hide()
        activePage = nil
        back:Hide()
        searchLabel:Show()
        search:Show()
        if category then
            selected, query, previousScroll = category, "", 0
            search:SetText("")
        end
        RenderContent(category and 0 or returnOffset)
    end

    function openPage(tweak)
        local page = pages[tweak.page]
        if not page then
            page = CreatePage(list)
            page.titleKey = tweak.label
            PAGE_BUILDERS[tweak.page](page)
            RefreshPageLocale(page)
            pages[tweak.page] = page
        end
        returnOffset = viewOffset
        activePage = page
        search:ClearFocus()
        search:Hide()
        searchLabel:Hide()
        for _, group in ipairs(groups) do
            group.title:Hide()
            for _, row in ipairs(group.rows) do row.frame:Hide() end
        end
        empty:Hide()
        heading:SetText(L(page.titleKey))
        back:Show()
        page.frame:Show()
        LayoutScroll(page.frame:GetHeight(), 0)
        page.enter()
    end
    back:SetScript("OnClick", function() ReturnToList() end)

    local function RefreshSelection()
        for _, item in ipairs(navigation) do
            if item.category == selected then
                item.button:LockHighlight()
            else
                item.button:UnlockHighlight()
            end
        end
    end

    local function AddCategory(category)
        local button = UI.CreateButton(sidebar, "", SIDEBAR_WIDTH - 20, 26)
        button:SetPoint("TOPLEFT", 10, -12 - #navigation * 31)
        button:SetScript("OnClick", function()
            if activePage then
                ReturnToList(category)
                RefreshSelection()
                return
            end
            local changed = selected ~= category
            selected = category
            if query ~= "" then
                if changed then previousScroll = 0 end
                search:SetText("")
            elseif changed then
                RenderContent(0)
            end
            search:ClearFocus()
            RefreshSelection()
        end)
        navigation[#navigation + 1] = { category = category, button = button }
    end
    AddCategory(ALL_CATEGORY)
    for _, category in ipairs(registry.categories) do AddCategory(category) end

    local language = sidebar:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    language:SetPoint("BOTTOMLEFT", 15, 47)
    local dropdown, refreshDropdown = UI.CreateDropdown(sidebar, "SimpleTweaksOptionsLanguage", 122,
        LANGUAGES, ST.GetUILocale, function(value)
            search:ClearFocus()
            ST.SetUILocale(value)
        end)
    dropdown:SetPoint("BOTTOMLEFT", 19, 13)

    scroll:HookScript("OnVerticalScroll", function(_, offset) viewOffset = offset end)
    search:HookScript("OnTextChanged", function(self)
        if activePage then return end
        local nextQuery = FoldSearch(self:GetText():match("^%s*(.-)%s*$"))
        if nextQuery == query then return end
        if query == "" then previousScroll = viewOffset end
        query = nextQuery
        RenderContent(query == "" and previousScroll or 0)
    end)
    window:HookScript("OnHide", function()
        ReturnToList()
        search:ClearFocus()
    end)

    local function RefreshLocale()
        for _, item in ipairs(navigation) do
            item.button:SetText(L(item.category.label))
        end
        language:SetText(L("language"))
        back:SetText(L("back"))
        searchLabel:SetText(L("search"))
        if search.Instructions then
            search.instructionText = L("searchPlaceholder")
            search.Instructions:SetText(search.instructionText)
            search.Instructions:SetTextColor(0.72, 0.66, 0.56)
        end
        refreshDropdown()
        for _, group in ipairs(groups) do
            group.title:SetText(L(group.category.label))
            for _, row in ipairs(group.rows) do
                local label, description = L(row.tweak.label), L(row.tweak.description)
                row.check.Text:SetText(label)
                row.description:SetText(description)
                row.searchText = FoldSearch(label .. "\n" .. description)
                if row.settings then row.settings:SetText(L("settings")) end
            end
        end
        for _, page in pairs(pages) do RefreshPageLocale(page) end
        if activePage then
            heading:SetText(L(activePage.titleKey))
        else
            RenderContent(viewOffset)
        end
    end

    ST.RefreshOptionsLocale = RefreshLocale
    RefreshSelection()
    RefreshLocale()
end

local function CreateOptionsWindow()
    if optionsWindow then return optionsWindow end

    local window, nativeTitle = UI.CreatePanel("SimpleTweaksOptionsWindow", UIParent)
    optionsWindow = window
    window:Hide()
    window:SetSize(WINDOW_WIDTH, WINDOW_HEIGHT)
    window:SetPoint("CENTER")
    window:SetFrameStrata("DIALOG")
    window:SetClampedToScreen(true)
    window:SetMovable(true)
    window:EnableMouse(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", window.StopMovingOrSizing)
    UI.SetPanelTitle(window, "SimpleTweaks", nativeTitle)

    UI.AddPanelCloseButton(window)

    BuildOptionsContent(window)

    return window
end

local function OpenOptions()
    local window = CreateOptionsWindow()
    window:Show()
end

local function HandleSlashCommand(message)
    local feature, value = message:match("^(%S+)%s*(%S*)$")
    feature = feature and feature:lower()
    value = value and value:lower()

    if feature == "map" or feature == "mapfade" then
        if value == "on" or value == "off" then
            SetOption("disableMapFade", value == "on")
        else
            Print("Karte nicht ausblenden: " .. (IsEnabled("disableMapFade") and "an" or "aus") .. ". /tweaks karte an|aus")
        end
    elseif feature == "macros" or feature == "macro" then
        if value == "on" or value == "off" then
            SetOption("hideMacroNames", value == "on")
        else
            Print("Makronamen ausblenden: " .. (IsEnabled("hideMacroNames") and "an" or "aus") .. ". /tweaks makros an|aus")
        end
    elseif feature == "swing" or feature == "timer" or feature == "schwung" then
        if value == "on" or value == "an" then
            SetOption("swingTimer", true)
        elseif value == "off" or value == "aus" then
            SetOption("swingTimer", false)
        else
            Print("Schwungtimer: " .. (IsEnabled("swingTimer") and "an" or "aus") .. ". /tweaks schwung an|aus")
        end
    elseif feature == "haltung" or feature == "stance" then
        if value == "on" or value == "an" then
            SetOption("hideStanceBar", true)
        elseif value == "off" or value == "aus" then
            SetOption("hideStanceBar", false)
        else
            Print("Haltungsanzeige ausblenden: " .. (IsEnabled("hideStanceBar") and "an" or "aus") .. ". /tweaks haltung an|aus")
        end
    elseif feature == "nsc" or feature == "npc" then
        if value == "on" or value == "an" then
            SetOption("npcNameOnly", true)
        elseif value == "off" or value == "aus" then
            SetOption("npcNameOnly", false)
        else
            Print("Freundliche NSCs nur als Name: " .. (IsEnabled("npcNameOnly") and "an" or "aus") .. ". /tweaks nsc an|aus")
        end
    elseif feature == "fps" then
        if value == "on" or value == "an" then
            SetOption("showFps", true)
        elseif value == "off" or value == "aus" then
            SetOption("showFps", false)
        else
            Print("FPS-Anzeige: " .. (IsEnabled("showFps") and "an" or "aus") .. ". /tweaks fps an|aus")
        end
    elseif feature == "combo" or feature == "punkte" then
        if value == "on" or value == "an" then
            SetOption("comboPoints", true)
        elseif value == "off" or value == "aus" then
            SetOption("comboPoints", false)
        else
            Print("Combo-Punkte: " .. (IsEnabled("comboPoints") and "an" or "aus") .. ". /tweaks combo an|aus")
        end
    elseif feature == "regel" or feature == "fsr" or feature == "fuenf" then
        if value == "on" or value == "an" then
            SetOption("fiveSec", true)
        elseif value == "off" or value == "aus" then
            SetOption("fiveSec", false)
        else
            Print("5-Sekunden-Regel: " .. (IsEnabled("fiveSec") and "an" or "aus") .. ". /tweaks regel an|aus")
        end
    elseif feature == "karte" or feature == "makros" or feature == "fenster" or feature == "optionen" then
        if feature == "karte" then
            if value == "an" or value == "aus" then SetOption("disableMapFade", value == "an") else Print("Verwendung: /tweaks karte an|aus") end
        elseif feature == "makros" then
            if value == "an" or value == "aus" then SetOption("hideMacroNames", value == "an") else Print("Verwendung: /tweaks makros an|aus") end
        else OpenOptions() end
    else
        OpenOptions()
    end
end

SLASH_SIMPLETWEAKS1 = "/tweaks"
SlashCmdList.SIMPLETWEAKS = HandleSlashCommand

ST.OpenOptions = OpenOptions
