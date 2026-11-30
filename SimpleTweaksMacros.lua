-- Makronamen auf den Aktionsleisten ausblenden.
local ST = SimpleTweaks
local IsEnabled = ST.IsEnabled

local function UpdateMacroName(button)
    local name = button and button.Name
    if not name then
        return
    end

    local actionType
    if button.action then
        actionType = GetActionInfo(button.action)
    end

    local hide = actionType == "macro" and IsEnabled("hideMacroNames")
    if not name.IsShown or name:IsShown() == hide then
        if hide then
            name:Hide()
        else
            name:Show()
        end
    end
end

local function HookMacroName(button)
    UpdateMacroName(button)
end

local function RefreshMacroNames()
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
