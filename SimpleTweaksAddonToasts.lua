-- Temporarily hide ordinary addon chat output during startup and world entry.
local ST = SimpleTweaks
local frame = CreateFrame("Frame")
local started = false
local active = false
local hookedFrames = {}
local originalPrint = print
local wrappedPrint

local function optionEnabled()
    return SimpleTweaksDB ~= nil and SimpleTweaksDB.suppressAddonToasts == true
end

local function callerIsExternalAddon()
    if type(debugstack) ~= "function" then
        return false
    end
    local ok, stack = pcall(debugstack)
    if not ok or type(stack) ~= "string" then
        return false
    end
    stack = stack:gsub("\\", "/"):lower()

    for line in stack:gmatch("[^\r\n]+") do
        if not line:find("simpletweaksaddontoasts.lua", 1, true) then
            local addonFolder = line:match("addons/([^/]+)/")
            if addonFolder then
                return addonFolder ~= "simpletweaks" and addonFolder:sub(1, 8) ~= "blizzard"
            end
        end
    end
    return false
end

local function hookChatFrame(chatFrame)
    if not chatFrame or hookedFrames[chatFrame] or type(chatFrame.AddMessage) ~= "function" then
        return
    end

    local original = chatFrame.AddMessage
    local wrapper = function(self, message, ...)
        if active and optionEnabled() then
            local chatTypeID, messageAccessID = select(4, ...)
            if chatTypeID == nil and messageAccessID == nil and callerIsExternalAddon() then
                return
            end
        end
        return original(self, message, ...)
    end
    hookedFrames[chatFrame] = {original = original, wrapper = wrapper}
    chatFrame.AddMessage = wrapper
end

local function hookChatFrames()
    local frameCount = tonumber(NUM_CHAT_WINDOWS) or 10
    for index = 1, frameCount do
        hookChatFrame(_G["ChatFrame" .. index])
    end
    hookChatFrame(DEFAULT_CHAT_FRAME)
end

local function installPrintWrapper()
    if wrappedPrint or type(originalPrint) ~= "function" then
        return
    end
    wrappedPrint = function(...)
        if active and optionEnabled() and callerIsExternalAddon() then
            return
        end
        return originalPrint(...)
    end
    _G.print = wrappedPrint
end

local function restoreHooks()
    active = false
    for chatFrame, hook in pairs(hookedFrames) do
        if chatFrame.AddMessage == hook.wrapper then
            chatFrame.AddMessage = hook.original
            hookedFrames[chatFrame] = nil
        end
    end
    if wrappedPrint and _G.print == wrappedPrint then
        _G.print = originalPrint
        wrappedPrint = nil
    end
end

local function stopAfterWorldEntry()
    if frame.UnregisterEvent then
        frame:UnregisterEvent("PLAYER_ENTERING_WORLD")
        frame:UnregisterEvent("UPDATE_CHAT_WINDOWS")
        frame:UnregisterEvent("ADDON_LOADED")
    end
    if type(C_Timer) == "table" and type(C_Timer.After) == "function" then
        C_Timer.After(3, restoreHooks)
    else
        restoreHooks()
    end
end

local function start()
    if started or not optionEnabled() then
        return
    end
    started = true
    active = true
    hookChatFrames()
    installPrintWrapper()
    frame:RegisterEvent("UPDATE_CHAT_WINDOWS")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
end

frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(_, event, loadedAddon)
    if event == "ADDON_LOADED" then
        if loadedAddon == ST.addonName then
            if type(SimpleTweaksDB) == "table" and SimpleTweaksDB.suppressAddonToasts == true then
                start()
            end
        elseif active then
            hookChatFrames()
        end
    elseif event == "UPDATE_CHAT_WINDOWS" and active then
        hookChatFrames()
    elseif event == "PLAYER_ENTERING_WORLD" and active then
        stopAfterWorldEntry()
    end
end)

-- Saved variables are available before addon Lua files load, so install early when enabled.
if optionEnabled() then
    start()
end
