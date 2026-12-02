-- Makronamen auf den Aktionsleisten ausblenden.
local ST = SimpleTweaks
local IsEnabled = ST.IsEnabled
local hiddenButtons = setmetatable({}, { __mode = "k" })

local function UpdateMacroName(button)
    local name = button and button.Name
    if not name then
        return
    end

    if not IsEnabled("hideMacroNames") then
        if hiddenButtons[button] then
            hiddenButtons[button] = nil
            if name:IsShown() then
                return
            end
            name:Show()
        end
        return
    end

    local actionType
    if button.action then
        actionType = GetActionInfo(button.action)
    end

    if actionType == "macro" then
        if name:IsShown() then
            name:Hide()
            hiddenButtons[button] = true
        end
    elseif hiddenButtons[button] then
        hiddenButtons[button] = nil
        if not name:IsShown() then
            name:Show()
        end
    end
end

local function HookMacroName(button)
    UpdateMacroName(button)
end

local function RefreshMacroNames()
    if InCombatLockdown and InCombatLockdown() then
        return
    end

    if not IsEnabled("hideMacroNames") then
        for button in pairs(hiddenButtons) do
            UpdateMacroName(button)
        end
        return
    end

    local seen = {}
    local actionFrames = ActionBarActionEventsFrame and ActionBarActionEventsFrame.frames
    if actionFrames then
        for button in pairs(actionFrames) do
            seen[button] = true
            HookMacroName(button)
        end
    end

    local buttonFrames = ActionBarButtonEventsFrame and ActionBarButtonEventsFrame.frames
    if buttonFrames then
        for _, button in pairs(buttonFrames) do
            if not seen[button] then
                HookMacroName(button)
                seen[button] = true
            end
        end
    end
end

local function HookFutureMacroButtons()
    RefreshMacroNames()
end

ST.RefreshMacroNames = RefreshMacroNames
ST.HookFutureMacroButtons = HookFutureMacroButtons
