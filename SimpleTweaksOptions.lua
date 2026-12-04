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
local MIN_WIDTH, MIN_HEIGHT = 700, 400
local SCREEN_MARGIN = 16
local SIDEBAR_WIDTH = 170
local WINDOW_INSET, COLUMN_GAP = 14, 12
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
    elseif setting == "farmHud" or setting == "farmHudShowMinimapButton" then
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
    elseif setting == "emoteWheel" and ST.SetEmoteWheelEnabled then
        ST.SetEmoteWheelEnabled(enabled)
    elseif setting == "emoteWheelShowButton" and ST.UpdateEmoteWheelButton then
        ST.UpdateEmoteWheelButton()
    elseif setting == "emoteWheelNamesOnly" and ST.RefreshEmoteWheelLocale then
        ST.RefreshEmoteWheelLocale()
    elseif setting == "emoteWheelHideListIcons" and ST.RefreshEmoteWheelLocale then
        ST.RefreshEmoteWheelLocale()
    elseif setting == "emoteWheelHideButtonTooltip" and ST.RefreshEmoteWheelLocale then
        ST.RefreshEmoteWheelLocale()
    elseif setting == "emoteWheelFavorites" and ST.SetEmoteWheelFavorites then
        ST.SetEmoteWheelFavorites(enabled)
    end
    if (setting == "hunterRangeIndicator" or setting == "npcNameOnly" or setting == "showFps" or setting == "comboPoints")
        and ST.UpdatePeriodicRefresh then
        ST.UpdatePeriodicRefresh()
    end
    local messageKey = (enabled and "enabled." or "disabled.") .. setting
    Print(L(messageKey, L("optionChanged")))
    if optionChecks[setting] then optionChecks[setting]:SetChecked(enabled) end
end

local PAGE_INSET, CONTROL_COLUMN, MIN_CONTROL_LABEL_WIDTH = 12, 222, 100

local function WrapText(label, width)
    label:SetWidth(math.max(1, width))
    label:SetWordWrap(true)
    return label:GetStringHeight()
end

local function CreatePage(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:Hide()
    frame:SetPoint("TOPLEFT", parent, "TOPLEFT")
    frame:SetPoint("TOPRIGHT", parent, "TOPRIGHT")
    return { frame = frame, rows = {}, labels = {} }
end

local function PageRow(page, height, gap)
    local row = CreateFrame("Frame", nil, page.frame)
    local layout = { frame = row, height = height, gap = gap or 0 }
    page.rows[#page.rows + 1] = layout
    return row, layout
end

local function LayoutPage(page, viewWidth)
    local rowWidth = math.max(1, viewWidth - PAGE_INSET * 2)
    local availableLabelWidth = rowWidth - (page.controlWidth or 0)
    local column = availableLabelWidth >= MIN_CONTROL_LABEL_WIDTH and math.min(CONTROL_COLUMN, availableLabelWidth) or 0
    local offset = 8
    for _, layout in ipairs(page.rows) do
        local row, height = layout.frame, layout.height
        if layout.arrange then height = layout.arrange(rowWidth, column) or height end
        offset = offset + layout.gap
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", PAGE_INSET, -offset)
        row:SetPoint("TOPRIGHT", -PAGE_INSET, -offset)
        row:SetHeight(height)
        offset = offset + height + 4
    end
    page.frame:SetHeight(offset + 4)
    return offset + 4
end

local function PageText(page, widget, key)
    page.labels[#page.labels + 1] = { widget = widget, key = key }
    return widget
end

local function PageSection(page, key)
    local row, layout = PageRow(page, 19, #page.rows > 0 and 8 or 0)
    local label = PageText(page, row:CreateFontString(nil, "ARTWORK", "GameFontNormal"), key)
    label:SetPoint("LEFT")
    label:SetJustifyH("LEFT")
    layout.arrange = function(width) return math.max(19, WrapText(label, width) + 4) end
end

local function AlignPageControl(page, row, layout, key, control, controlWidth, arrange)
    local label = PageText(page, row:CreateFontString(nil, "ARTWORK", "GameFontHighlight"), key)
    label:SetJustifyH("LEFT")
    page.controlWidth = math.max(page.controlWidth or 0, controlWidth)
    layout.arrange = function(width, column)
        label:ClearAllPoints()
        control:ClearAllPoints()
        if column > 0 then
            label:SetPoint("LEFT")
            control:SetPoint("LEFT", column, 0)
            local controlHeight = arrange and arrange(width - column) or layout.height
            return math.max(controlHeight, WrapText(label, column - 12) + 4)
        end
        label:SetPoint("TOPLEFT", 0, -2)
        local labelHeight = WrapText(label, width)
        control:SetPoint("TOPLEFT", 0, -labelHeight - 6)
        local controlHeight = arrange and arrange(width) or layout.height
        return controlHeight + labelHeight + 8
    end
end

local function PageButton(page, row, key, width, onClick)
    local button = UI.CreateButton(row, "", width, 24)
    if key then PageText(page, button, key) end
    button:SetScript("OnClick", onClick)
    return button
end

local function FitPageButton(button, width)
    button:SetWidth(width)
    local height = math.max(24, WrapText(button:GetFontString(), width - 18) + 10)
    button:SetHeight(height)
    return height
end

local function PageCheckbox(page, key, onClick)
    local row, layout = PageRow(page, 28)
    local check = UI.CreateCheckbox(row, "")
    PageText(page, check.Text, key)
    check:SetPoint("LEFT")
    check.Text:ClearAllPoints()
    check.Text:SetPoint("LEFT", check, "RIGHT", 5, 0)
    check.Text:SetJustifyH("LEFT")
    layout.arrange = function(width)
        local textWidth = math.max(1, width - check:GetWidth() - 5)
        check.Text:SetWidth(textWidth)
        check.Text:SetWordWrap(true)
        local textHeight = WrapText(check.Text, textWidth)
        local verticalOverflow = math.max(0, (textHeight - check:GetHeight()) / 2)
        check:SetHitRectInsets(0, -textWidth - 5, -verticalOverflow, -verticalOverflow)
        return math.max(28, textHeight + 6)
    end
    check:SetScript("OnClick", function(self) onClick(self:GetChecked()) end)
    return check
end

local function RefreshPageLocale(page)
    for _, label in ipairs(page.labels) do
        label.widget:SetText(L(label.key))
    end
    if page.refreshLocale then page.refreshLocale() end
end

local function AddBindingButton(page, action)
    PageSection(page, "section.binding")
    local bindingRow, bindingLayout = PageRow(page, 24)
    local keybindListener = CreateFrame("Frame", nil, page.frame)
    local keybindButton = PageButton(page, bindingRow, nil, 228)
    keybindButton:SetPoint("LEFT")
    bindingLayout.arrange = function(width) return FitPageButton(keybindButton, math.min(228, width)) end

    local listening = false
    local escapePending = false
    local bindingStatus

    local function bindingContext()
        return C_KeyBindings.GetBindingContextForAction(action)
    end

    local function bindingKeys(context)
        return {GetBindingKey(action, nil, context)}
    end

    local function refreshButton()
        if bindingStatus then
            keybindButton:SetText(L(bindingStatus))
        else
            local primary = GetBindingKey(action, nil, bindingContext())
            local shortcut = primary and (GetBindingText(primary) or primary) or L("binding.unbound")
            keybindButton:SetText(L("control.binding"):format(shortcut))
        end
    end

    local function setStatus(status)
        bindingStatus = status
        refreshButton()
        if page.reflow then page.reflow() end
    end

    local function stopListening()
        listening = false
        keybindListener:EnableKeyboard(false)
        keybindListener:SetScript("OnKeyDown", nil)
        setStatus(nil)
    end

    local function changeBinding(key, boundAction, context)
        local ok, changed = pcall(SetBinding, key, boundAction, context)
        return ok and changed
    end

    local function sameKeys(actual, expected)
        if #actual ~= #expected then return false end
        for index, key in ipairs(expected) do
            if actual[index] ~= key then return false end
        end
        return true
    end

    -- Keep alternate shortcuts when replacing the primary key.
    local function setKeys(context, keys)
        local current = bindingKeys(context)
        if sameKeys(current, keys) then return true end
        for _, key in ipairs(current) do
            if not changeBinding(key, nil, context) then return false end
        end
        for _, key in ipairs(keys) do
            if not changeBinding(key, action, context) then return false end
        end
        return sameKeys(bindingKeys(context), keys)
    end

    local function assignKey(key)
        local context = bindingContext()
        local oldKeys = bindingKeys(context)
        if key == oldKeys[1] then
            stopListening()
            return
        end

        local conflict = GetBindingAction(key, nil, context)
        local activeAction = GetBindingAction(key, true)
        if (conflict and conflict ~= "" and conflict ~= action)
            or (activeAction and activeAction ~= "" and activeAction ~= action) then
            setStatus("binding.conflict")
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
        local changed = setKeys(context, newKeys)
        local saved = false
        if changed then
            local ok, result = pcall(SaveBindings, bindingSet)
            saved = ok and result ~= false
        end
        if saved then
            stopListening()
            return
        end

        local restored = setKeys(context, oldKeys)
        if changed and restored then pcall(SaveBindings, bindingSet) end
        if restored then
            setStatus("binding.saveFailed")
        else
            stopListening()
            setStatus("binding.restoreFailed")
        end
    end

    local function onKey(_, input)
        -- The binding listener and the window's Escape listener can see Escape in either order.
        if input == "ESCAPE" then
            if listening then
                escapePending = true
                stopListening()
            end
            return
        end
        if InCombatLockdown() then
            stopListening()
            return
        end
        local key = GetConvertedKeyOrButton(input)
        if not IsKeyPressIgnoredForBinding(key) then
            assignKey(CreateKeyChordStringUsingMetaKeyState(key))
        end
    end

    local function startListening()
        if listening then
            stopListening()
            return
        end
        if InCombatLockdown() then
            setStatus("binding.combat")
            return
        end
        listening = true
        keybindListener:SetScript("OnKeyDown", onKey)
        keybindListener:EnableKeyboard(true)
        setStatus("binding.listening")
    end

    keybindListener:EnableKeyboard(false)
    keybindButton:SetScript("OnClick", startListening)
    UI.SetEscapeCloseGuard(optionsWindow, function()
        if not listening and not escapePending then return false end
        escapePending = false
        if listening then stopListening() end
        return true
    end)
    refreshButton()
    return stopListening, refreshButton, keybindListener
end

local function BuildScreenshotSettings(page)
    page.titleKey = "page.screenshot"
    local stopCaptureKeyListening, refreshCaptureKeybindButton, keybindListener =
        AddBindingButton(page, "SIMPLETWEAKS_CLEAN_SCREENSHOT")

    PageSection(page, "section.quality")
    local qualityRow, qualityLayout = PageRow(page, 24)
    local optimizeButton = PageButton(page, qualityRow, "control.optimize", 228)
    local revertButton = PageButton(page, qualityRow, "control.revert", 228)
    qualityLayout.arrange = function(width)
        local sideBySide = width >= 2 * 228 + 8
        local buttonWidth = math.min(228, width)
        local optimizeHeight = FitPageButton(optimizeButton, buttonWidth)
        local revertHeight = FitPageButton(revertButton, buttonWidth)
        optimizeButton:ClearAllPoints()
        revertButton:ClearAllPoints()
        optimizeButton:SetPoint("TOPLEFT")
        if sideBySide then
            revertButton:SetPoint("TOPLEFT", optimizeButton, "TOPRIGHT", 8, 0)
            return math.max(optimizeHeight, revertHeight)
        end
        revertButton:SetPoint("TOPLEFT", optimizeButton, "BOTTOMLEFT", 0, -4)
        return optimizeHeight + 4 + revertHeight
    end

    PageSection(page, "section.vistas")
    local captureCheck = PageCheckbox(page, "control.capture", function(on)
        SetOption("fvCaptureEnabled", on)
    end)
    local historyRow, historyLayout = PageRow(page, 344)
    local historyPanel = ST.CreateVistaHistoryPanel(historyRow, stopCaptureKeyListening)
    historyPanel:SetPoint("TOPLEFT")
    historyPanel:SetPoint("TOPRIGHT")
    historyLayout.arrange = function(width)
        historyPanel:SetWidth(width)
        return historyPanel:GetHeight()
    end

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
        if event == "PLAYER_REGEN_DISABLED" or not keybindListener.keyboard then
            stopCaptureKeyListening()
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
    if not picker then return end
    local modern = picker.SetupColorPickerAndShow
    if not modern and not picker.SetColorRGB then return end

    local r, g, b, a = getColor()
    local callbackField = modern and "swatchFunc" or "func"
    local initialR, initialG, initialB, initialAlpha
    local active = false
    local function ReadRGB()
        if not picker.GetColorRGB then return end
        local read, red, green, blue = pcall(picker.GetColorRGB, picker)
        if read then return red, green, blue end
    end

    local function ReadAlpha()
        if modern and picker.GetColorAlpha then
            local read, value = pcall(picker.GetColorAlpha, picker)
            if read and type(value) == "number" then return value end
        end
        local opacity = picker.opacity
        if not modern and OpacitySliderFrame and OpacitySliderFrame.GetValue then
            opacity = OpacitySliderFrame:GetValue()
        end
        if type(opacity) == "number" then
            return modern and opacity or 1 - opacity
        end
    end

    local function ReadAndApply()
        if not active or picker[callbackField] ~= ReadAndApply then return end
        local red, green, blue = ReadRGB()
        if red == nil then return end
        local alpha = ReadAlpha()
        applyColor(red == initialR and r or red, green == initialG and g or green,
            blue == initialB and b or blue, (alpha == nil or alpha == initialAlpha) and a or alpha)
    end
    local function Cancel()
        if active and picker[callbackField] == ReadAndApply then applyColor(r, g, b, a) end
    end
    picker:Hide()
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
        picker:Show()
    end
    -- Setup may round the channels and fires events before the slider is ready.
    initialR, initialG, initialB = ReadRGB()
    initialAlpha = ReadAlpha()
    active = true
    if picker.Raise then picker:Raise() end

    return function()
        active = false
        if picker[callbackField] == ReadAndApply then
            picker[callbackField] = nil
            if picker.opacityFunc == ReadAndApply then picker.opacityFunc = nil end
            if picker.cancelFunc == Cancel then picker.cancelFunc = nil end
            picker:Hide()
        end
    end
end

local function PageStepper(page, key, read, step, format)
    local row, layout = PageRow(page, 24)
    local value = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    local function Refresh()
        local current = read()
        value:SetText(format and format(current) or tostring(current))
    end
    local less = PageButton(page, row, nil, 24, function() step(-1); Refresh() end)
    local more = PageButton(page, row, nil, 24, function() step(1); Refresh() end)
    less:SetText("-")
    more:SetText("+")
    AlignPageControl(page, row, layout, key, less, 98)
    value:SetPoint("LEFT", less, "RIGHT", 4, 0)
    value:SetWidth(42)
    value:SetJustifyH("CENTER")
    more:SetPoint("LEFT", value, "RIGHT", 4, 0)
    return Refresh
end

local function PageChoices(page, key, choices, width, read, select)
    local row, layout = PageRow(page, 24)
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
        buttons[index] = PageButton(page, row, choice[2], width, function()
            select(value)
            Refresh()
        end)
    end
    local gap = 4
    AlignPageControl(page, row, layout, key, buttons[1], #buttons * (width + gap) - gap, function(available)
        local buttonWidth = math.min(width, available)
        local perLine = math.max(1, math.floor((available + gap) / (buttonWidth + gap)))
        local first, lineHeight, totalHeight = buttons[1], 0, 0
        for index, button in ipairs(buttons) do
            local height = FitPageButton(button, buttonWidth)
            if index > 1 then
                button:ClearAllPoints()
                if (index - 1) % perLine == 0 then
                    button:SetPoint("TOPLEFT", first, "TOPLEFT", 0, -lineHeight - gap)
                    totalHeight = totalHeight + lineHeight + gap
                    first, lineHeight = button, 0
                else
                    button:SetPoint("TOPLEFT", buttons[index - 1], "TOPRIGHT", gap, 0)
                end
            end
            lineHeight = math.max(lineHeight, height)
        end
        return totalHeight + lineHeight
    end)
    return Refresh, buttons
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
        local row, layout = PageRow(page, 24)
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
        AlignPageControl(page, row, layout, key, button, 36)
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

local function BuildHunterRangeSettings(page)
    PageSection(page, "section.nameplate")
    local row, layout = PageRow(page, 26)
    local width = 186
    local choices = {
        { value = ST.DEFAULTS.hunterRangeIndicatorPosition, key = "control.rangeLeftOfHealthBar" },
        { value = "aboveName", key = "control.rangeAboveName" },
        { value = "topLeft", key = "control.rangeTopLeft" },
    }
    for _, choice in ipairs(choices) do choice.label = L(choice.key) end
    local dropdown, refresh, setWidth
    dropdown, refresh, setWidth = UI.CreateDropdown(row, "SimpleTweaksOptionsHunterRangePosition", width,
        choices, ST.GetRangeIndicatorPosition, function(value)
            SimpleTweaksDB.hunterRangeIndicatorPosition = value
            refresh()
            SetNameplateIndicatorEnabled(IsEnabled("hunterRangeIndicator"))
        end)
    AlignPageControl(page, row, layout, "control.position", dropdown, width, function(availableWidth)
        setWidth(math.min(availableWidth, width))
        return 26
    end)
    page.enter = refresh
    page.refreshLocale = function()
        for _, choice in ipairs(choices) do choice.label = L(choice.key) end
        refresh(true)
    end
end

local function BuildFarmHudSettings(page)
    PageSection(page, "section.minimap")
    local showButton = PageCheckbox(page, "control.farmHudShowMinimapButton", function(on)
        SetOption("farmHudShowMinimapButton", on)
    end)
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
        showButton:SetChecked(IsEnabled("farmHudShowMinimapButton"))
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

local function BuildEmoteWheelSettings(page)
    local refreshPreview
    local refreshEditWheel
    local useFavorites
    local editWheel = 1
    local hidePicker = function() end
    local cancelListDrag = function() end
    local FIELD, GAP = 228, 4
    local CHOICE = (FIELD - GAP * 2) / 3
    local INPUT_BORDER = 5
    local function ChoiceSpan(available)
        available = math.max(1, available)
        local buttonWidth = math.min(CHOICE, available)
        local perLine = math.max(1, math.floor((available + GAP) / (buttonWidth + GAP)))
        local count = math.min(3, perLine)
        return count * buttonWidth + (count - 1) * GAP
    end

    local function CurrentStyle()
        if ST.GetEmoteWheelStyle then
            return ST.GetEmoteWheelStyle()
        end
        return ST.NormalizeEmoteWheelStyle(SimpleTweaksDB and SimpleTweaksDB.emoteWheelStyle)
    end
    local function PageLabel(key)
        for _, entry in ipairs(page.labels) do
            if entry.key == key then
                return entry.widget
            end
        end
    end
    local ApplyStyle

    PageSection(page, "section.emoteWheel")
    local refreshStyle = PageChoices(page, "control.emoteWheelStyle", {
        { "wheel", "control.emoteWheelStyleWheel" },
        { "list", "control.emoteWheelStyleList" },
    }, (FIELD - GAP) / 2, CurrentStyle, function(style)
        cancelListDrag()
        if ST.SetEmoteWheelStyle then
            ST.SetEmoteWheelStyle(style)
        elseif SimpleTweaksDB then
            SimpleTweaksDB.emoteWheelStyle = ST.NormalizeEmoteWheelStyle(style)
        end
        if ApplyStyle then
            ApplyStyle()
        end
        if page.reflow then
            page.reflow()
        end
    end)
    local refreshCount = PageChoices(page, "control.emoteWheels", {
        { 1, "control.emoteWheel1" },
        { 2, "control.emoteWheel2" },
        { 3, "control.emoteWheel3" },
    }, CHOICE, ST.GetEmoteWheelCount, function(count)
        if ST.SetEmoteWheelCount then
            ST.SetEmoteWheelCount(count)
        else
            SimpleTweaksDB.emoteWheelCount = ST.NormalizeEmoteWheelCount(count)
        end
    end)
    local stopBinding, refreshBinding, bindingListener = AddBindingButton(page, "SIMPLETWEAKS_TOGGLE_EMOTE_WHEEL")
    local showButton = PageCheckbox(page, "control.emoteWheelShowButton", function(on)
        SetOption("emoteWheelShowButton", on)
    end)
    local hideButtonTooltip = PageCheckbox(page, "control.emoteWheelHideButtonTooltip", function(on)
        SetOption("emoteWheelHideButtonTooltip", on)
    end)
    local resetRow, resetLayout = PageRow(page, 24, 8)
    local reset = PageButton(page, resetRow, "control.emoteWheelReset", FIELD, function()
        if ST.ResetEmoteWheelPosition then
            ST.ResetEmoteWheelPosition()
        end
    end)
    reset:SetPoint("LEFT")
    resetLayout.arrange = function(width)
        return FitPageButton(reset, math.min(FIELD, width))
    end

    PageSection(page, "section.emoteWheelEdit")
    local collectionRow, collectionLayout = PageRow(page, 24, 2)
    local collectionButton = PageButton(page, collectionRow, "emoteCollection.open", FIELD, function()
        cancelListDrag()
        hidePicker()
        if ST.OpenEmoteCollection then
            ST.OpenEmoteCollection(function()
                if useFavorites then
                    useFavorites:SetChecked(ST.EmoteWheelFavoritesEnabled())
                end
                if refreshEditWheel then refreshEditWheel() end
                if refreshPreview then refreshPreview() end
                if page.reflow then page.reflow() end
            end, editWheel)
        end
    end)
    collectionButton:SetPoint("LEFT")
    collectionLayout.arrange = function(width)
        return FitPageButton(collectionButton, math.min(FIELD, width))
    end

    local namesOnly = PageCheckbox(page, "control.emoteWheelNamesOnly", function(on)
        SetOption("emoteWheelNamesOnly", on)
    end)
    local hideListIcons = PageCheckbox(page, "control.emoteWheelHideListIcons", function(on)
        SetOption("emoteWheelHideListIcons", on)
    end)
    local selectedSlot
    local resizingList = false
    local nameBox
    local suppressName
    local editButtons
    local favoritesButton
    local function ShowWheelNames()
        if not editButtons then
            return
        end
        for index, button in ipairs(editButtons) do
            button:SetText(ST.EmoteWheelName(index))
        end
        if favoritesButton then
            favoritesButton:SetText(ST.EmoteWheelName(4))
        end
    end
    local function ShowName()
        if not nameBox then
            return
        end
        suppressName = true
        nameBox:SetText(ST.EmoteWheelName(editWheel))
        suppressName = false
    end
    useFavorites = PageCheckbox(page, "control.emoteWheelFavorites", function(on)
        cancelListDrag()
        SetOption("emoteWheelFavorites", on)
        if not on and editWheel == 4 then
            editWheel = 1
            selectedSlot = nil
            hidePicker()
        end
        ShowName()
        if refreshEditWheel then
            refreshEditWheel()
        end
        if refreshPreview then
            refreshPreview()
        end
        if page.reflow then
            page.reflow()
        end
    end)
    local refreshBuiltEditWheel
    refreshBuiltEditWheel, editButtons = PageChoices(page, "control.emoteWheelEdit", {
        { 1, "emoteWheel.name.1" },
        { 2, "emoteWheel.name.2" },
        { 3, "emoteWheel.name.3" },
    }, CHOICE, function() return editWheel end, function(index)
        cancelListDrag()
        editWheel = index
        selectedSlot = nil
        hidePicker()
        ShowName()
        favoritesButton:UnlockHighlight()
        refreshPreview()
    end)
    refreshEditWheel = function()
        refreshBuiltEditWheel()
        if editWheel == 4 and ST.EmoteWheelFavoritesEnabled() then
            favoritesButton:LockHighlight()
        else
            favoritesButton:UnlockHighlight()
        end
    end
    local editRow = editButtons[1]:GetParent()
    local editLayout
    for _, layout in ipairs(page.rows) do
        if layout.frame == editRow then
            editLayout = layout
        end
    end
    favoritesButton = PageButton(page, editRow, "emoteWheel.name.4", CHOICE, function()
        cancelListDrag()
        editWheel = 4
        selectedSlot = nil
        hidePicker()
        ShowName()
        refreshEditWheel()
        refreshPreview()
    end)
    favoritesButton:Hide()
    local placeEditChoices = editLayout.arrange
    editLayout.arrange = function(width, column)
        local height = placeEditChoices(width, column)
        local on = ST.EmoteWheelFavoritesEnabled()
        favoritesButton:SetShown(on)
        if not on then
            return height
        end
        local buttonWidth = editButtons[3]:GetWidth()
        local buttonHeight = FitPageButton(favoritesButton, buttonWidth)
        favoritesButton:ClearAllPoints()
        favoritesButton:SetPoint("TOPLEFT", editButtons[3], "TOPRIGHT", 4, 0)
        return math.max(height, buttonHeight)
    end

    local nameRow, nameLayout = PageRow(page, 24)
    nameBox = CreateFrame("EditBox", "SimpleTweaksEmoteWheelName", nameRow, "InputBoxTemplate")
    nameBox:SetAutoFocus(false)
    nameBox:SetSize(FIELD - INPUT_BORDER, 20)
    nameBox:SetMaxLetters(24)
    nameBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    nameBox:SetScript("OnEscapePressed", function(self)
        ShowName()
        self:ClearFocus()
    end)
    nameBox:SetScript("OnTextChanged", function(self)
        if suppressName then
            return
        end
        ST.SetEmoteWheelName(editWheel, self:GetText())
        ShowWheelNames()
        if refreshPreview then
            refreshPreview()
        end
    end)
    AlignPageControl(page, nameRow, nameLayout, "control.emoteWheelName", nameBox, FIELD)
    local placeName = nameLayout.arrange
    nameLayout.arrange = function(width, column)
        local height = placeName(width, column)
        local available = column > 0 and (width - column) or width
        local span = math.min(FIELD, ChoiceSpan(available))
        nameBox:SetWidth(math.max(1, span - INPUT_BORDER))
        nameBox:ClearAllPoints()
        if column > 0 then
            nameBox:SetPoint("LEFT", column + INPUT_BORDER, 0)
        else
            local label = PageLabel("control.emoteWheelName")
            local labelHeight = label and WrapText(label, width) or 0
            nameBox:SetPoint("TOPLEFT", INPUT_BORDER, -labelHeight - 6)
        end
        return height
    end

    local previewSize, previewRadius, previewSlot = 202, 55, 24
    local previewRow, previewLayout = PageRow(page, previewSize + 18)
    local previewTitle = previewRow:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    previewTitle:SetPoint("TOP", previewRow, "TOP", 0, 0)
    previewTitle:SetJustifyH("CENTER")
    previewTitle:SetWidth(previewSize)
    local previewShift = -9
    local function PreviewLayer(name, r, g, b)
        local texture = previewRow:CreateTexture(nil, "BACKGROUND")
        texture:SetSize(previewSize, previewSize)
        texture:SetPoint("CENTER", previewRow, "CENTER", 0, previewShift)
        texture:SetTexture("Interface\\AddOns\\" .. ST.addonName .. "\\Media\\Wheel\\" .. name .. ".tga")
        if texture.SetVertexColor then
            texture:SetVertexColor(r, g, b)
        end
    end
    PreviewLayer("wheel_disc", 0.07, 0.05, 0.035)
    PreviewLayer("wheel_lines", 0.55, 0.36, 0.16)
    PreviewLayer("wheel_rim", 0.82, 0.50, 0.22)
    local previewNumber = previewRow:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    previewNumber:SetPoint("CENTER", previewRow, "CENTER", 0, previewShift)
    local previewSlots = {}
    local OpenEmoteList
    for index = 1, 12 do
        local button = CreateFrame("Button", nil, previewRow)
        button:SetSize(previewSlot, previewSlot)
        button.slot = index
        local angle = ST.EmoteSlotAngle(index)
        button:SetPoint("CENTER", previewRow, "CENTER", math.cos(angle) * previewRadius, math.sin(angle) * previewRadius + previewShift)
        local icon = button:CreateTexture(nil, "ARTWORK")
        if icon.SetAllPoints then
            icon:SetAllPoints(button)
        end
        button.icon = icon
        if button.RegisterForClicks then
            button:RegisterForClicks("LeftButtonUp")
        end
        button:SetScript("OnClick", function(self)
            selectedSlot = self.slot
            refreshPreview()
            OpenEmoteList(self)
        end)
        previewSlots[index] = button
    end
    previewLayout.arrange = function()
        local wheelMode = CurrentStyle() ~= "list"
        previewRow:SetShown(wheelMode)
        return wheelMode and previewSize or 0
    end

    local listRowHeight = 22
    local listPreviewRow, listPreviewLayout = PageRow(page, listRowHeight * 12)
    local listEditor = {}
    local dragSource, dragWheel, dropTarget
    local function ClearDropFeedback()
        if dropTarget and dropTarget.dropHighlight then
            dropTarget.dropHighlight:Hide()
        end
        dropTarget = nil
    end
    cancelListDrag = function()
        ClearDropFeedback()
        dragSource = nil
        dragWheel = nil
        listPreviewRow:SetScript("OnUpdate", nil)
    end
    local function CursorInside(frame, x, y)
        if not frame or not frame.IsShown or not frame:IsShown() then return false end
        if frame.IsVisible and not frame:IsVisible() then return false end
        local left, right = frame:GetLeft(), frame:GetRight()
        local top, bottom = frame:GetTop(), frame:GetBottom()
        return left and right and top and bottom
            and x >= left and x <= right and y <= top and y >= bottom
    end
    local function DropTargetAtCursor()
        local cursorX, cursorY = GetCursorPosition()
        local scale = UIParent:GetEffectiveScale()
        if not scale or scale == 0 then scale = 1 end
        cursorX, cursorY = cursorX / scale, cursorY / scale
        local list = page.frame:GetParent()
        local viewport = list and list:GetParent()
        if not CursorInside(viewport, cursorX, cursorY) then return nil end
        for _, row in ipairs(listEditor) do
            if row:IsShown() and CursorInside(row, cursorX, cursorY) then
                return row
            end
        end
    end
    local function UpdateDropFeedback()
        local target = DropTargetAtCursor()
        if target == dropTarget then return end
        ClearDropFeedback()
        if target then
            target.dropHighlight:Show()
            dropTarget = target
        end
    end
    for index = 1, 20 do
        local button = CreateFrame("Button", nil, listPreviewRow)
        button:SetHeight(listRowHeight)
        button.listSlot = index
        button:SetPoint("TOPLEFT", listPreviewRow, "TOPLEFT", 0, -(index - 1) * listRowHeight)
        button:SetPoint("TOPRIGHT", listPreviewRow, "TOPRIGHT", 0, -(index - 1) * listRowHeight)
        local highlight = button:CreateTexture(nil, "BACKGROUND")
        highlight:SetAllPoints(button)
        if highlight.SetColorTexture then
            highlight:SetColorTexture(1, 0.82, 0.15, 0.28)
        end
        highlight:Hide()
        button.highlight = highlight
        local dropHighlight = button:CreateTexture(nil, "OVERLAY")
        dropHighlight:SetAllPoints(button)
        if dropHighlight.SetColorTexture then
            dropHighlight:SetColorTexture(1, 0.82, 0.15, 0.2)
        end
        dropHighlight:Hide()
        button.dropHighlight = dropHighlight
        local marker = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        marker:SetText("•")
        marker:SetPoint("LEFT", button, "LEFT", 4, 0)
        if marker.SetTextColor then
            marker:SetTextColor(1, 0.82, 0.15)
        end
        button.marker = marker
        local icon = button:CreateTexture(nil, "ARTWORK")
        icon:SetSize(16, 16)
        icon:SetPoint("LEFT", marker, "RIGHT", 4, 0)
        button.icon = icon
        local label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        label:SetPoint("LEFT", icon, "RIGHT", 6, 0)
        label:SetPoint("RIGHT", button, "RIGHT", -4, 0)
        label:SetJustifyH("LEFT")
        button.label = label
        if button.RegisterForClicks then
            button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        end
        if button.RegisterForDrag then
            button:RegisterForDrag("LeftButton")
        end
        button:SetScript("OnDragStart", function(self)
            if CurrentStyle() ~= "list" or not self:IsShown() then return end
            local tokens = ST.EmoteWheelTokens(editWheel)
            local emote = ST.EmoteByToken(tokens[self.listSlot])
            if not emote then return end
            cancelListDrag()
            hidePicker()
            dragSource = self.listSlot
            dragWheel = editWheel
            self.dropHighlight:Show()
            dropTarget = self
            listPreviewRow:SetScript("OnUpdate", UpdateDropFeedback)
            UpdateDropFeedback()
        end)
        button:SetScript("OnDragStop", function()
            if not dragSource then return end
            local source, wheel = dragSource, dragWheel
            local target = DropTargetAtCursor()
            cancelListDrag()
            if not target or wheel ~= editWheel or CurrentStyle() ~= "list"
                or not target:IsShown() then
                return
            end
            if ST.MoveEmoteWheelSlot(wheel, source, target.listSlot) then
                selectedSlot = nil
                hidePicker()
                refreshPreview()
            end
        end)
        button:SetScript("OnClick", function(self, mouseButton)
            if mouseButton == "RightButton" then
                cancelListDrag()
                ST.ClearEmoteWheelSlot(editWheel, self.listSlot)
                if selectedSlot == self.listSlot then
                    selectedSlot = nil
                end
                hidePicker()
                refreshPreview()
                return
            end
            cancelListDrag()
            selectedSlot = self.listSlot
            refreshPreview()
            OpenEmoteList(self)
        end)
        if index > 12 then
            button:Hide()
        end
        listEditor[index] = button
    end
    local function EditorListSlots()
        if CurrentStyle() ~= "list" then
            return 0
        end
        local capacity = ST.EmoteWheelSlotCount(editWheel)
        if editWheel ~= 4 then
            return capacity
        end
        local tokens = ST.EmoteWheelTokens(editWheel)
        local last = 0
        for index = 1, capacity do
            if type(tokens[index]) == "string" and ST.EmoteByToken(tokens[index]) then
                last = index
            end
        end
        return math.min(capacity, math.max(1, last + 1))
    end
    listPreviewLayout.arrange = function()
        local slots = EditorListSlots()
        listPreviewRow:SetShown(slots > 0)
        return slots * listRowHeight
    end

    local hintRow, hintLayout = PageRow(page, 22)
    local hint = PageText(page, hintRow:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall"), "emoteWheel.editHint")
    hint:SetJustifyH("CENTER")
    hintLayout.arrange = function(width)
        if CurrentStyle() == "list" then
            hint:Hide()
            return 0
        end
        hint:Show()
        hint:ClearAllPoints()
        hint:SetPoint("TOPLEFT")
        hint:SetPoint("TOPRIGHT")
        hint:SetJustifyH("CENTER")
        return math.max(22, WrapText(hint, width) + 2)
    end

    local emoteChoices = {}
    local seenEmote = {}
    local function AddEmoteChoice(emote)
        local id = emote.id or emote.token
        if not seenEmote[id] then
            seenEmote[id] = true
            emoteChoices[#emoteChoices + 1] = { value = id }
        end
    end
    for _, wheelData in ipairs(ST.EMOTE_WHEELS) do
        for _, emote in ipairs(wheelData.emotes) do
            AddEmoteChoice(emote)
        end
    end
    for _, emote in ipairs(ST.EMOTE_CATALOG or {}) do
        AddEmoteChoice(emote)
    end
    local function RefreshChoiceLabels()
        for _, choice in ipairs(emoteChoices) do
            choice.label = L("emote." .. choice.value)
        end
        table.sort(emoteChoices, function(a, b)
            if a.label == b.label then
                return a.value < b.value
            end
            return a.label < b.label
        end)
    end
    RefreshChoiceLabels()
    local labelsReady = true
    local PICK_ROW = 22
    local PICK_ROWS = 12
    local PICK_WIDTH = 252
    local function FillTexture(texture, r, g, b, a)
        if texture.SetColorTexture then
            texture:SetColorTexture(r, g, b, a)
        else
            texture:SetTexture("Interface\\Buttons\\WHITE8X8")
            texture:SetVertexColor(r, g, b, a)
        end
    end
    local function ShowEmoteIcon(button, emote)
        local path = emote and emote.icon
        local icon = button.icon
        local marker = button.marker
        if icon and marker then
            icon:ClearAllPoints()
            icon:SetPoint("LEFT", marker, "RIGHT", 4, 0)
        end
        if path and icon and icon.SetTexture then
            icon:SetTexture(path)
            if icon.Show then
                icon:Show()
            end
        elseif icon and icon.Hide then
            icon:Hide()
        end
        if not button.label then
            return
        end
        button.label:ClearAllPoints()
        button.label:SetPoint("RIGHT", button, "RIGHT", -6, 0)
        if path and icon then
            button.label:SetPoint("LEFT", icon, "RIGHT", 6, 0)
        elseif marker then
            button.label:SetPoint("LEFT", marker, "RIGHT", 6, 0)
        else
            button.label:SetPoint("LEFT", button, "LEFT", 8, 0)
        end
        button.label:SetJustifyH("LEFT")
    end
    local picker = CreateFrame("Frame", "SimpleTweaksEmotePick", UIParent, "BackdropTemplate")
    picker:Hide()
    picker:SetFrameStrata("FULLSCREEN_DIALOG")
    picker:SetFrameLevel(200)
    picker:SetClampedToScreen(true)
    picker:EnableMouse(true)
    picker:SetSize(PICK_WIDTH, PICK_ROWS * PICK_ROW + 16)
    local background = picker:CreateTexture(nil, "BACKGROUND")
    background:SetPoint("TOPLEFT", 4, -4)
    background:SetPoint("BOTTOMRIGHT", -4, 4)
    FillTexture(background, 0.07, 0.05, 0.035, 1)
    if picker.SetBackdrop then
        picker:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        picker:SetBackdropColor(0.07, 0.05, 0.035, 1)
        picker:SetBackdropBorderColor(0.78, 0.58, 0.28, 0.95)
    end
    local scroll = CreateFrame("ScrollFrame", "SimpleTweaksEmotePickScroll", picker)
    scroll:SetSize(PICK_WIDTH - 28, PICK_ROWS * PICK_ROW)
    scroll:SetPoint("TOPLEFT", picker, "TOPLEFT", 8, -8)
    scroll:EnableMouseWheel(true)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(scroll:GetWidth(), scroll:GetHeight())
    scroll:SetScrollChild(content)
    local track = picker:CreateTexture(nil, "ARTWORK")
    track:SetWidth(5)
    track:SetPoint("TOPRIGHT", picker, "TOPRIGHT", -8, -8)
    track:SetPoint("BOTTOMRIGHT", picker, "BOTTOMRIGHT", -8, 8)
    FillTexture(track, 0.22, 0.16, 0.09, 0.85)
    local thumb = picker:CreateTexture(nil, "OVERLAY")
    thumb:SetWidth(5)
    FillTexture(thumb, 0.82, 0.62, 0.28, 1)
    local grip = CreateFrame("Button", "SimpleTweaksEmotePickThumb", picker)
    grip:SetWidth(12)
    grip:SetFrameLevel(scroll:GetFrameLevel() + 5)
    grip:EnableMouse(true)
    grip:EnableMouseWheel(true)
    grip:Hide()
    local function ScrollChoices(_, delta)
        local offset = scroll:GetVerticalScroll() - delta * PICK_ROW
        if offset < 0 then
            offset = 0
        end
        local range = scroll:GetVerticalScrollRange()
        if offset > range then
            offset = range
        end
        scroll:SetVerticalScroll(offset)
    end
    scroll:SetScript("OnMouseWheel", ScrollChoices)
    grip:SetScript("OnMouseWheel", ScrollChoices)
    local thumbDrag
    local function StopThumbDrag()
        thumbDrag = nil
        grip:SetScript("OnUpdate", nil)
    end
    local function ThumbMetrics()
        local range = scroll:GetVerticalScrollRange()
        local visible = scroll:GetHeight()
        if range <= 0 then
            return 0, 0, 0
        end
        local thumbHeight = math.max(24, visible * visible / (visible + range))
        return range, thumbHeight, math.max(0, visible - thumbHeight)
    end
    local function ClampScroll(offset)
        if offset < 0 then
            offset = 0
        end
        local range = scroll:GetVerticalScrollRange()
        if offset > range then
            offset = range
        end
        return offset
    end
    local function DragThumb()
        if not thumbDrag or not IsMouseButtonDown("LeftButton") then
            StopThumbDrag()
            return
        end
        local _, cursorY = GetCursorPosition()
        local scale = picker:GetEffectiveScale()
        if not scale or scale == 0 then
            scale = 1
        end
        local range, _, travel = ThumbMetrics()
        if travel <= 0 then
            return
        end
        local delta = thumbDrag.cursorY - (cursorY / scale)
        scroll:SetVerticalScroll(ClampScroll(thumbDrag.offset + delta * range / travel))
    end
    grip:SetScript("OnMouseDown", function(_, button)
        if button ~= "LeftButton" then
            return
        end
        local range = scroll:GetVerticalScrollRange()
        if range <= 0 then
            return
        end
        local _, cursorY = GetCursorPosition()
        local scale = picker:GetEffectiveScale()
        if not scale or scale == 0 then
            scale = 1
        end
        thumbDrag = { cursorY = cursorY / scale, offset = scroll:GetVerticalScroll() }
        grip:SetScript("OnUpdate", DragThumb)
    end)
    grip:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" then
            StopThumbDrag()
        end
    end)
    picker:HookScript("OnHide", StopThumbDrag)
    local function LayoutThumb()
        local range, thumbHeight, travel = ThumbMetrics()
        if range <= 0 then
            thumb:Hide()
            grip:Hide()
            return
        end
        thumb:Show()
        grip:Show()
        local along = travel * scroll:GetVerticalScroll() / range
        thumb:SetHeight(thumbHeight)
        thumb:ClearAllPoints()
        thumb:SetPoint("TOPRIGHT", track, "TOPRIGHT", 0, -along)
        grip:SetHeight(thumbHeight)
        grip:ClearAllPoints()
        grip:SetPoint("TOPRIGHT", track, "TOPRIGHT", 0, -along)
    end
    local rows = {}
    local painting = false
    local function EnsureLabels()
        if labelsReady then
            return
        end
        RefreshChoiceLabels()
        labelsReady = true
    end
    local function SelectedIndex()
        local current = selectedSlot and ST.EmoteWheelTokens(editWheel)[selectedSlot]
        for index, choice in ipairs(emoteChoices) do
            if choice.value == current then
                return index
            end
        end
    end
    local function FitContent()
        content:SetHeight(math.max(#emoteChoices * PICK_ROW, scroll:GetHeight()))
        scroll:UpdateScrollChildRect()
    end
    local function PaintRows()
        if painting then
            return
        end
        painting = true
        local first = math.floor(scroll:GetVerticalScroll() / PICK_ROW + 0.001)
        local current = selectedSlot and ST.EmoteWheelTokens(editWheel)[selectedSlot]
        for row = 1, PICK_ROWS do
            local button = rows[row]
            local choice = emoteChoices[first + row]
            if not choice then
                button:Hide()
            else
                local y = -((first + row - 1) * PICK_ROW)
                button:Show()
                button:ClearAllPoints()
                button:SetPoint("TOPLEFT", content, "TOPLEFT", 0, y)
                button:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, y)
                button.emoteId = choice.value
                if button.label then
                    button.label:SetText(choice.label)
                end
                ShowEmoteIcon(button, ST.EmoteByToken(choice.value))
                if button.highlight and button.highlight.SetShown then
                    button.highlight:SetShown(choice.value == current)
                end
            end
        end
        LayoutThumb()
        painting = false
    end
    for row = 1, PICK_ROWS do
        local button = CreateFrame("Button", nil, content)
        button:SetHeight(PICK_ROW)
        button:Hide()
        local highlight = button:CreateTexture(nil, "BACKGROUND")
        highlight:SetAllPoints(button)
        FillTexture(highlight, 1, 0.82, 0.15, 0.35)
        highlight:Hide()
        button.highlight = highlight
        local icon = button:CreateTexture(nil, "ARTWORK")
        icon:SetSize(16, 16)
        icon:SetPoint("LEFT", button, "LEFT", 6, 0)
        icon:Hide()
        button.icon = icon
        local label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        label:SetJustifyH("LEFT")
        if label.SetWordWrap then
            label:SetWordWrap(false)
        end
        button.label = label
        if button.RegisterForClicks then
            button:RegisterForClicks("LeftButtonUp")
        end
        button:EnableMouseWheel(true)
        button:SetScript("OnMouseWheel", ScrollChoices)
        button:SetScript("OnClick", function(self)
            ST.SetEmoteWheelSlot(editWheel, selectedSlot, self.emoteId)
            refreshPreview()
            picker:Hide()
        end)
        rows[row] = button
    end
    scroll:SetScript("OnVerticalScroll", PaintRows)
    local function ApplyPicker()
        EnsureLabels()
        PaintRows()
    end
    local function Reveal(index)
        local offset = 0
        if index then
            offset = (index - 1) * PICK_ROW
        end
        if offset < 0 then
            offset = 0
        end
        local range = scroll:GetVerticalScrollRange()
        if offset > range then
            offset = range
        end
        -- A scroll frame that is still hidden, or already at this offset, does not
        -- draw its rows until the offset changes while the frame is shown.
        if scroll:GetVerticalScroll() == offset then
            scroll:SetVerticalScroll(offset == 0 and 1 or offset - 1)
        end
        scroll:SetVerticalScroll(offset)
        PaintRows()
    end
    local function PlacePicker(anchor)
        picker:ClearAllPoints()
        local bottom = anchor.GetBottom and anchor:GetBottom()
        local screenBottom = UIParent.GetBottom and UIParent:GetBottom() or 0
        local openAbove = bottom and (bottom - (screenBottom or 0)) < picker:GetHeight() + 12
        if openAbove then
            picker:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", 0, 2)
        else
            picker:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
        end
        local window = _G.SimpleTweaksOptionsWindow
        if window and window.GetFrameLevel then
            picker:SetFrameLevel((window:GetFrameLevel() or 1) + 20)
        end
        if picker.Raise then
            picker:Raise()
        end
    end
    hidePicker = function()
        picker:Hide()
    end
    OpenEmoteList = function(anchor)
        if picker:IsShown() and picker.anchor == anchor then
            picker:Hide()
            return
        end
        picker.anchor = anchor
        PlacePicker(anchor)
        picker:Show()
        EnsureLabels()
        FitContent()
        Reveal(SelectedIndex())
    end
    if ST.UI.RegisterEscapeClose then
        ST.UI.RegisterEscapeClose(picker)
    end

    local resetWheelRow, resetWheelLayout = PageRow(page, 24, 8)
    local resetWheel = PageButton(page, resetWheelRow, "control.emoteWheelResetLayout", FIELD, function()
        cancelListDrag()
        ST.ResetEmoteWheelLayout(editWheel)
        selectedSlot = nil
        refreshPreview()
    end)
    resetWheel:SetPoint("LEFT")
    resetWheelLayout.arrange = function(width)
        return FitPageButton(resetWheel, math.min(FIELD, width))
    end

    local function StyleText(listMode, wheelKey, listKey)
        local widget = PageLabel(wheelKey)
        if widget then
            widget:SetText(L(listMode and listKey or wheelKey))
        end
    end
    ApplyStyle = function()
        local listMode = CurrentStyle() == "list"
        StyleText(listMode, "section.emoteWheel", "section.emoteLists")
        StyleText(listMode, "control.emoteWheels", "control.emoteLists")
        StyleText(listMode, "control.emoteWheel1", "control.emoteList1")
        StyleText(listMode, "control.emoteWheel2", "control.emoteList2")
        StyleText(listMode, "control.emoteWheel3", "control.emoteList3")
        StyleText(listMode, "section.emoteWheelEdit", "section.emoteListEdit")
        StyleText(listMode, "control.emoteWheelEdit", "control.emoteListEdit")
        StyleText(listMode, "control.emoteWheelResetLayout", "control.emoteListResetLayout")
        if hint and not listMode then
            hint:SetText(L("emoteWheel.editHint"))
        end
        if refreshPreview then
            refreshPreview()
        end
    end

    refreshPreview = function()
        local tokens = ST.EmoteWheelTokens(editWheel)
        local listMode = CurrentStyle() == "list"
        previewTitle:SetText(ST.EmoteWheelName(editWheel))
        previewNumber:SetText(editWheel == 4 and "1" or tostring(editWheel))
        for index, button in ipairs(previewSlots) do
            local emote = ST.EmoteByToken(tokens[index])
            ShowEmoteIcon(button, emote)
            button.chosen = index == selectedSlot or nil
            if button.icon and button.icon.SetVertexColor then
                if index == selectedSlot then
                    button.icon:SetVertexColor(1, 0.82, 0.48)
                else
                    button.icon:SetVertexColor(0.96, 0.90, 0.78)
                end
            end
        end
        local listSlots = EditorListSlots()
        for index, button in ipairs(listEditor) do
            local visible = index <= listSlots
            if button.SetShown then
                button:SetShown(visible)
            end
            local emote = visible and ST.EmoteByToken(tokens[index]) or nil
            ShowEmoteIcon(button, emote)
            if button.label then
                button.label:SetText(emote and ST.EmoteLabel(emote) or "")
            end
            button.chosen = visible and index == selectedSlot or nil
            if button.highlight and button.highlight.SetShown then
                button.highlight:SetShown(visible and index == selectedSlot)
            end
        end
        if picker:IsShown() then
            ApplyPicker()
        end
        if not resizingList and listMode and page.reflow then
            resizingList = true
            page.reflow()
            resizingList = false
        end
    end

    page.enter = function()
        refreshStyle()
        refreshCount()
        refreshEditWheel()
        ApplyStyle()
        namesOnly:SetChecked(SimpleTweaksDB.emoteWheelNamesOnly == true)
        hideListIcons:SetChecked(SimpleTweaksDB.emoteWheelHideListIcons == true)
        hideButtonTooltip:SetChecked(SimpleTweaksDB.emoteWheelHideButtonTooltip == true)
        useFavorites:SetChecked(SimpleTweaksDB.emoteWheelFavorites == true)
        showButton:SetChecked(SimpleTweaksDB.emoteWheelShowButton ~= false)
        refreshPreview()
        ShowName()
        ShowWheelNames()
        stopBinding()
        bindingListener:RegisterEvent("UPDATE_BINDINGS")
        bindingListener:RegisterEvent("PLAYER_REGEN_DISABLED")
        bindingListener:RegisterEvent("PLAYER_REGEN_ENABLED")
    end
    page.leave = function()
        cancelListDrag()
        if ST.CloseEmoteCollection then ST.CloseEmoteCollection() end
        picker:Hide()
        bindingListener:UnregisterEvent("UPDATE_BINDINGS")
        bindingListener:UnregisterEvent("PLAYER_REGEN_DISABLED")
        bindingListener:UnregisterEvent("PLAYER_REGEN_ENABLED")
        stopBinding()
    end
    page.refreshLocale = function()
        refreshBinding()
        ShowWheelNames()
        if nameBox and not nameBox.focused then
            ShowName()
        end
        labelsReady = false
        refreshPreview()
        ApplyStyle()
        if picker:IsShown() then
            EnsureLabels()
            FitContent()
            Reveal(SelectedIndex())
        end
    end
    bindingListener:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_DISABLED" or not bindingListener.keyboard then
            stopBinding()
        end
    end)
end

local PAGE_BUILDERS = {
    hunterRange = BuildHunterRangeSettings,
    swing = function(page) BuildTimerSettings(page, "swingTimer", SimpleTweaksSwing) end,
    fiveSec = function(page) BuildTimerSettings(page, "fiveSec", SimpleTweaksFiveSec) end,
    farmHud = BuildFarmHudSettings,
    loot = BuildLootSettings,
    screenshot = BuildScreenshotSettings,
    emoteWheel = BuildEmoteWheelSettings,
}

local function FoldSearch(text)
    for upper, lower in pairs(SEARCH_FOLDS) do
        text = text:gsub(upper, lower)
    end
    return text:lower()
end

local function ScrollViewSize(width, height)
    local paneWidth = width - WINDOW_INSET * 2 - SIDEBAR_WIDTH - COLUMN_GAP
    return math.max(1, paneWidth - 40), math.max(1, height - BODY_TOP - BODY_BOTTOM - LIST_TOP - LIST_BOTTOM)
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
    heading:SetJustifyH("LEFT")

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

    local viewWidth, viewHeight = ScrollViewSize(window:GetSize())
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
    for _, tweak in ipairs(registry.entries) do
        local key = tweak.key
        local row = CreateFrame("Frame", nil, list)
        row:SetHeight(ROW_HEIGHT)

        local check = UI.CreateCheckbox(row, "")
        check:SetPoint("TOPLEFT", 8, -1)
        check.Text:ClearAllPoints()
        check.Text:SetPoint("TOPLEFT", check, "TOPRIGHT", 3, -6)
        check.Text:SetJustifyH("LEFT")
        check:SetChecked(IsEnabled(key))
        check:SetScript("OnClick", function(self) SetOption(key, self:GetChecked()) end)
        optionChecks[key] = check

        local description = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        description:SetPoint("TOPLEFT", check.Text, "BOTTOMLEFT", 0, -2)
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
        WrapText(heading, viewWidth + 12)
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
                    local textWidth = math.max(1, viewWidth - row.check:GetWidth() - 11 - (row.settings and 124 or 8))
                    local labelHeight = WrapText(row.check.Text, textWidth)
                    local descriptionHeight = WrapText(row.description, textWidth)
                    local height = math.max(ROW_HEIGHT, labelHeight + descriptionHeight + 20)
                    row.check:SetHitRectInsets(0, -textWidth - 3, 0, 0)
                    row.frame:SetHeight(height)
                    y = y + height
                end
            end
            group.title:SetShown(showTitle)
        end
        empty:SetShown(y == 0)
        empty:SetText(L(searching and "searchEmpty" or "categoryEmpty"))
        LayoutScroll(y + 6, offset)
    end

    local function RenderPage(offset)
        heading:SetText(L(activePage.titleKey))
        WrapText(heading, viewWidth - 90)
        LayoutScroll(LayoutPage(activePage, viewWidth), offset)
    end

    window:HookScript("OnSizeChanged", function(_, width, height)
        local offset = viewOffset
        viewWidth, viewHeight = ScrollViewSize(width, height)
        scroll:SetSize(viewWidth, viewHeight)
        list:SetWidth(viewWidth)
        if activePage then RenderPage(offset) else RenderContent(offset) end
    end)

    local function ReturnToList(category)
        local page = activePage
        if not page then return end
        page.reflow = nil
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
        back:Show()
        page.frame:Show()
        page.reflow = function() RenderPage(viewOffset) end
        viewOffset = 0
        scroll:SetVerticalScroll(0)
        RenderPage(0)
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
            RenderPage(viewOffset)
        else
            RenderContent(viewOffset)
        end
    end

    ST.RefreshOptionsLocale = RefreshLocale
    RefreshSelection()
    RefreshLocale()
end

local function FitOptionsWindow(window)
    if UI.IsPanelResizing(window) then return end
    local defaults = ST.DEFAULTS
    local maxWidth = math.max(1, UIParent:GetWidth() - SCREEN_MARGIN)
    local maxHeight = math.max(1, UIParent:GetHeight() - SCREEN_MARGIN)
    local minWidth = math.min(MIN_WIDTH, maxWidth)
    local minHeight = math.min(MIN_HEIGHT, maxHeight)
    local function Clamp(saved, fallback, minimum, maximum)
        local requested = tonumber(saved)
        if not requested or requested ~= requested then requested = fallback end
        return math.max(minimum, math.min(maximum, requested))
    end
    local width = Clamp(SimpleTweaksDB.optionsWidth, defaults.optionsWidth, minWidth, maxWidth)
    local height = Clamp(SimpleTweaksDB.optionsHeight, defaults.optionsHeight, minHeight, maxHeight)
    UI.SetPanelResizeBounds(window, minWidth, minHeight, maxWidth, maxHeight)
    if window:GetWidth() ~= width or window:GetHeight() ~= height then window:SetSize(width, height) end
end

local function CreateOptionsWindow()
    if optionsWindow then return optionsWindow end

    local window, nativeTitle = UI.CreatePanel("SimpleTweaksOptionsWindow", UIParent)
    optionsWindow = window
    UI.RegisterEscapeClose(window)
    window:Hide()
    window:SetPoint("CENTER")
    window:SetFrameStrata("DIALOG")
    window:SetClampedToScreen(true)
    window:SetMovable(true)
    window:EnableMouse(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", function(self)
        if not UI.IsPanelResizing(self) then self:StartMoving() end
    end)
    window:SetScript("OnDragStop", function(self)
        if not UI.IsPanelResizing(self) then self:StopMovingOrSizing() end
    end)
    UI.SetPanelTitle(window, "SimpleTweaks", nativeTitle)

    UI.AddPanelCloseButton(window)
    UI.AddPanelResizeHandle(window, function(width, height)
        SimpleTweaksDB.optionsWidth, SimpleTweaksDB.optionsHeight = width, height
        FitOptionsWindow(window)
    end)
    FitOptionsWindow(window)
    window:HookScript("OnShow", FitOptionsWindow)
    UIParent:HookScript("OnSizeChanged", function()
        if window:IsShown() and not UI.IsPanelResizing(window) then FitOptionsWindow(window) end
    end)

    BuildOptionsContent(window)

    return window
end

local function OpenOptions()
    local window = CreateOptionsWindow()
    window:Show()
end

local function PrintSlashStatus(setting)
    local state = L(IsEnabled(setting) and "slash.on" or "slash.off")
    Print(L("slash." .. setting):format(state))
end

local function HandleSlashCommand(message)
    local feature, value = message:match("^(%S+)%s*(%S*)$")
    feature = feature and feature:lower()
    value = value and value:lower()

    if feature == "map" or feature == "mapfade" then
        if value == "on" or value == "off" then
            SetOption("disableMapFade", value == "on")
        else
            PrintSlashStatus("disableMapFade")
        end
    elseif feature == "macros" or feature == "macro" then
        if value == "on" or value == "off" then
            SetOption("hideMacroNames", value == "on")
        else
            PrintSlashStatus("hideMacroNames")
        end
    elseif feature == "swing" or feature == "timer" or feature == "schwung" then
        if value == "on" or value == "an" then
            SetOption("swingTimer", true)
        elseif value == "off" or value == "aus" then
            SetOption("swingTimer", false)
        else
            PrintSlashStatus("swingTimer")
        end
    elseif feature == "haltung" or feature == "stance" then
        if value == "on" or value == "an" then
            SetOption("hideStanceBar", true)
        elseif value == "off" or value == "aus" then
            SetOption("hideStanceBar", false)
        else
            PrintSlashStatus("hideStanceBar")
        end
    elseif feature == "nsc" or feature == "npc" then
        if value == "on" or value == "an" then
            SetOption("npcNameOnly", true)
        elseif value == "off" or value == "aus" then
            SetOption("npcNameOnly", false)
        else
            PrintSlashStatus("npcNameOnly")
        end
    elseif feature == "fps" then
        if value == "on" or value == "an" then
            SetOption("showFps", true)
        elseif value == "off" or value == "aus" then
            SetOption("showFps", false)
        else
            PrintSlashStatus("showFps")
        end
    elseif feature == "combo" or feature == "punkte" then
        if value == "on" or value == "an" then
            SetOption("comboPoints", true)
        elseif value == "off" or value == "aus" then
            SetOption("comboPoints", false)
        else
            PrintSlashStatus("comboPoints")
        end
    elseif feature == "regel" or feature == "fsr" or feature == "fuenf" then
        if value == "on" or value == "an" then
            SetOption("fiveSec", true)
        elseif value == "off" or value == "aus" then
            SetOption("fiveSec", false)
        else
            PrintSlashStatus("fiveSec")
        end
    elseif feature == "emote" or feature == "rad" then
        if value == "on" or value == "an" then
            SetOption("emoteWheel", true)
        elseif value == "off" or value == "aus" then
            SetOption("emoteWheel", false)
        else
            PrintSlashStatus("emoteWheel")
        end
    elseif feature == "karte" or feature == "makros" or feature == "fenster" or feature == "optionen" then
        if feature == "karte" then
            if value == "an" or value == "aus" then SetOption("disableMapFade", value == "an") else Print(L("slash.usageKarte")) end
        elseif feature == "makros" then
            if value == "an" or value == "aus" then SetOption("hideMacroNames", value == "an") else Print(L("slash.usageMakros")) end
        else OpenOptions() end
    else
        OpenOptions()
    end
end

SLASH_SIMPLETWEAKS1 = "/tweaks"
SlashCmdList.SIMPLETWEAKS = HandleSlashCommand

ST.OpenOptions = OpenOptions
