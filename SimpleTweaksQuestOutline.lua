-- Schwarze Kontur nur auf den Texten der nativen Questblöcke.
local ST = SimpleTweaks
local fontStates = setmetatable({}, { __mode = "k" })
local updateHookInstalled = false

local function OutlineFlags(flags)
    return flags and flags:find("MONOCHROME", 1, true) and "OUTLINE, MONOCHROME" or "OUTLINE"
end

local function ApplyToFontString(fontString)
    if not fontString or not fontString.GetFont or not fontString.SetFont then
        return
    end

    local face, size, flags = fontString:GetFont()
    if not face or not size then return end

    local state = fontStates[fontString]
    local outlineFlags = OutlineFlags(flags)
    if not state then
        state = { face = face, size = size, flags = flags, outlineFlags = outlineFlags }
        fontStates[fontString] = state
    else
        -- Tracker-Updates dürfen Schrift und Größe ändern. Diese Werte behalten,
        -- während die Kontur bei der späteren Deaktivierung zurückgesetzt wird.
        if face ~= state.face then state.face = face end
        if size ~= state.size then state.size = size end
        if flags ~= state.outlineFlags then
            state.flags = flags
            state.outlineFlags = outlineFlags
        end
    end

    if flags ~= state.outlineFlags then
        fontString:SetFont(face, size, state.outlineFlags)
    end
end

local function RefreshQuestTracker()
    local tracker = QuestObjectiveTracker
    local blocksByTemplate = tracker and tracker.usedBlocks
        and tracker.usedBlocks["ObjectiveTrackerQuestPOIBlockTemplate"]
    if not blocksByTemplate then return end

    local activeFontStrings = {}
    for _, block in pairs(blocksByTemplate) do
        if block.used then
            if block.HeaderText then
                activeFontStrings[block.HeaderText] = true
            end
            for _, line in pairs(block.usedLines or {}) do
                if line.used and line.Text then
                    activeFontStrings[line.Text] = true
                end
            end
        end
    end

    for fontString in pairs(activeFontStrings) do
        ApplyToFontString(fontString)
    end
    -- Gepoolte Questzeilen, die bei diesem Layout nicht mehr aktiv sind,
    -- sofort zurücksetzen, bevor der Tracker sie anderweitig wiederverwendet.
    for fontString, state in pairs(fontStates) do
        if not activeFontStrings[fontString] then
            local _, _, currentFlags = fontString:GetFont()
            if currentFlags == state.outlineFlags then
                fontString:SetFont(state.face, state.size, state.flags)
            end
            fontStates[fontString] = nil
        end
    end
end

local function RestoreQuestTracker()
    for fontString, state in pairs(fontStates) do
        if fontString.GetFont and fontString.SetFont then
            local _, _, currentFlags = fontString:GetFont()
            -- Nur überschreiben, wenn unser OUTLINE noch aktiv ist.
            if currentFlags == state.outlineFlags then
                fontString:SetFont(state.face, state.size, state.flags)
            end
        end
        fontStates[fontString] = nil
    end
end

local function InstallUpdateHook()
    if updateHookInstalled or not ObjectiveTrackerFrame or not ObjectiveTrackerFrame.Update
        or not hooksecurefunc then
        return
    end
    hooksecurefunc(ObjectiveTrackerFrame, "Update", function()
        if ST.IsEnabled("questTrackerOutline") then
            RefreshQuestTracker()
        end
    end)
    updateHookInstalled = true
end

function ST.SetQuestTrackerOutline(enabled)
    InstallUpdateHook()
    if enabled then
        RefreshQuestTracker()
    else
        RestoreQuestTracker()
    end
end

local hookFrame = CreateFrame("Frame")
hookFrame:RegisterEvent("ADDON_LOADED")
hookFrame:SetScript("OnEvent", function(_, _, loadedAddon)
    if loadedAddon == "Blizzard_ObjectiveTracker" then
        InstallUpdateHook()
        if ST.IsEnabled("questTrackerOutline") then
            RefreshQuestTracker()
        end
    end
end)
InstallUpdateHook()
