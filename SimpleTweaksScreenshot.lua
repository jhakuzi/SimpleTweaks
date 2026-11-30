-- Screenshot capture and quality controls adapted from Forever Vistas Capture.
local ST = SimpleTweaks
BINDING_HEADER_SIMPLETWEAKS = "SimpleTweaks"
BINDING_NAME_SIMPLETWEAKS_CLEAN_SCREENSHOT = "Screenshot mit SimpleTweaks"

local function message(text)
    ST.Print(text)
end

local function readScreenshotQuality()
    if type(C_CVar) ~= "table" or type(C_CVar.GetCVar) ~= "function" then
        return nil
    end
    local formatOK, format = pcall(C_CVar.GetCVar, "screenshotFormat")
    local qualityOK, quality = pcall(C_CVar.GetCVar, "screenshotQuality")
    if not formatOK or type(format) ~= "string" or not qualityOK or type(quality) ~= "string" then
        return nil
    end
    return format, quality
end

local function writeScreenshotQuality(name, value, acceptsJpegAlias)
    if type(C_CVar) ~= "table" or type(C_CVar.SetCVar) ~= "function" then
        return false
    end
    local currentOK, current = pcall(C_CVar.GetCVar, name)
    if not currentOK or type(current) ~= "string" then
        return false
    end
    if acceptsJpegAlias and (current == "jpeg" or current == "jpg") then
        return true
    end
    if current == value then
        return true
    end
    local setOK, success = pcall(C_CVar.SetCVar, name, value)
    if not setOK or success == false then
        return false
    end
    local verifyOK, updated = pcall(C_CVar.GetCVar, name)
    if not verifyOK or type(updated) ~= "string" then
        return false
    end
    if acceptsJpegAlias and (updated == "jpeg" or updated == "jpg") then
        return true
    end
    return updated == value
end

local function writeScreenshotQualityPair(format, quality, acceptsJpegAlias)
    local formatOK = writeScreenshotQuality("screenshotFormat", format, acceptsJpegAlias)
    local qualityOK = writeScreenshotQuality("screenshotQuality", quality, false)
    return formatOK and qualityOK
end

function ST.OptimizeScreenshotQuality()
    if type(SimpleTweaksDB) ~= "table" then
        message("Screenshot-Einstellungen sind nicht verfügbar.")
        return false
    end

    local saved = SimpleTweaksDB
    local hadBackup = saved.screenshotQualityBackup ~= nil
    if hadBackup then
        local backup = saved.screenshotQualityBackup
        if type(backup) ~= "table" or type(backup.format) ~= "string" or type(backup.quality) ~= "string" then
            message("Die gespeicherten Screenshot-Einstellungen sind ungültig.")
            return false
        end
    end

    local originalFormat, originalQuality = readScreenshotQuality()
    if not originalFormat then
        message("Screenshot-Format und Qualität konnten nicht gelesen werden.")
        return false
    end
    if not hadBackup then
        saved.screenshotQualityBackup = {format = originalFormat, quality = originalQuality}
    end

    if writeScreenshotQualityPair("jpeg", "10", true) then
        message("Screenshot-Qualität auf JPEG mit Qualität 10 optimiert.")
        return true
    end

    local restored = writeScreenshotQualityPair(originalFormat, originalQuality, false)
    if not hadBackup and restored then
        saved.screenshotQualityBackup = nil
    end
    if restored then
        message("Screenshot-Qualität konnte nicht geändert werden. Die vorherigen Einstellungen wurden wiederhergestellt.")
    else
        message("Die Änderung war unvollständig. Die ursprünglichen Werte können über Einstellungen wiederhergestellt werden.")
    end
    return false
end

function ST.RevertScreenshotQuality()
    local saved = SimpleTweaksDB
    local backup = type(saved) == "table" and saved.screenshotQualityBackup or nil
    if type(backup) ~= "table" or type(backup.format) ~= "string" or type(backup.quality) ~= "string" then
        message("Es sind keine ursprünglichen Screenshot-Einstellungen gespeichert.")
        return false
    end

    local previousFormat, previousQuality = readScreenshotQuality()
    if not previousFormat then
        message("Screenshot-Einstellungen konnten nicht gelesen werden. Die gespeicherten Werte bleiben erhalten.")
        return false
    end

    if writeScreenshotQualityPair(backup.format, backup.quality, false) then
        saved.screenshotQualityBackup = nil
        message("Screenshot-Format und Qualität wurden wiederhergestellt.")
        return true
    end

    local restored = writeScreenshotQualityPair(previousFormat, previousQuality, false)
    if restored then
        message("Die ursprünglichen Screenshot-Einstellungen konnten nicht wiederhergestellt werden. Die aktuellen Werte wurden zurückgesetzt.")
    else
        message("Die Wiederherstellung war unvollständig. Die gespeicherten Originalwerte bleiben für einen erneuten Versuch erhalten.")
    end
    return false
end

local captureEvents = CreateFrame("Frame")
local pendingCapture
local completionUncertain = false
local screenshotEvents = pcall(function()
    captureEvents:RegisterEvent("SCREENSHOT_SUCCEEDED")
    captureEvents:RegisterEvent("SCREENSHOT_FAILED")
end)
local screenshotDelay = 0.2
local fallbackRestoreDelay = 0.5

local captureCVars = {
    {"ObjectSelectionCircle", "0", true},
    {"findYourselfInRaid", "0"},
    {"findYourselfInRaidOnlyInCombat", "0"},
    {"findYourselfAnywhere", "0"},
    {"findYourselfAnywhereOnlyInCombat", "0"},
    {"findYourselfInBG", "0"},
    {"findYourselfInBGOnlyInCombat", "0"},
    {"findYourselfModeCircle", "0"},
    {"findYourselfModeIcon", "0"},
    {"findYourselfModeOutline", "0"},
    {"targetHighlightAlwaysShown", "0"},
    {"UnitNameOwn", "0", true},
    {"UnitNameNPC", "0", true},
    {"UnitNameHostleNPC", "0", true},
    {"UnitNameInteractiveNPC", "0", true},
    {"UnitNameNonCombatCreatureName", "0", true},
    {"UnitNameFriendlyPlayerName", "0", true},
    {"UnitNameEnemyPlayerName", "0", true},
    {"UnitNameFriendlySpecialNPCName", "0", true},
    {"UnitNameFriendlyPetName", "0", true},
    {"UnitNameFriendlyMinionName", "0", true},
    {"UnitNameFriendlyGuardianName", "0", true},
    {"UnitNameFriendlyTotemName", "0", true},
    {"UnitNameEnemyPetName", "0", true},
    {"UnitNameEnemyMinionName", "0", true},
    {"UnitNameEnemyGuardianName", "0", true},
    {"UnitNameEnemyTotemName", "0", true},
    {"UnitNameFocused", "0", true},
    {"UnitNameGuildTitle", "0", true},
    {"UnitNamePlayerGuild", "0", true},
    {"UnitNamePlayerPVPTitle", "0", true},
    {"UnitSurnameOwn", "0", true},
    {"UnitNameForceHideMinus", "1", true},
    {"nameplateShowAll", "0"},
    {"nameplateShowEnemies", "0", true},
    {"nameplateShowFriendlyPlayers", "0", true},
    {"nameplateShowFriendlyNpcs", "0", true},
    {"nameplateShowSelf", "0", true},
    {"nameplateShowEnemyGuardians", "0"},
    {"nameplateShowEnemyMinions", "0"},
    {"nameplateShowEnemyMinus", "0"},
    {"nameplateShowEnemyPets", "0"},
    {"nameplateShowEnemyTotems", "0"},
    {"nameplateShowFriendlyPlayerGuardians", "0"},
    {"nameplateShowFriendlyPlayerMinions", "0"},
    {"nameplateShowFriendlyPlayerPets", "0"},
    {"nameplateShowFriendlyPlayerTotems", "0"},
    {"SoftTargetIconEnemy", "0", false, true},
    {"SoftTargetIconFriend", "0", false, true},
    {"SoftTargetIconInteract", "0", false, true},
    {"SoftTargetIconGameObject", "0", false, true},
    {"SoftTargetNameplateEnemy", "0", false, true},
    {"SoftTargetNameplateFriend", "0"},
    {"SoftTargetNameplateInteract", "0", false, true},
    {"SoftTargetTooltipEnemy", "0", false, true},
    {"SoftTargetTooltipFriend", "0", false, true},
    {"SoftTargetTooltipInteract", "0"},
    {"SoftTargetTooltipLocked", "0"},
    {"chatBubbles", "0", true},
    {"chatBubblesParty", "0", true},
    {"chatBubblesRaid", "0", true},
    {"ShowQuestUnitCircles", "0", true},
}

local function gamepadUIEnabled()
    if type(InputUtil) ~= "table" or type(InputUtil.IsGamepadUIEnabled) ~= "function" then
        return false
    end
    local ok, enabled = pcall(InputUtil.IsGamepadUIEnabled)
    return ok and enabled == true
end

local function restoreCaptureUI(capture)
    if capture.hiddenMinimap then
        pcall(capture.hiddenMinimap.Show, capture.hiddenMinimap)
        capture.hiddenMinimap = nil
    end
    if capture.uiAlpha ~= nil then
        pcall(UIParent.SetAlpha, UIParent, capture.uiAlpha)
        capture.uiAlpha = nil
    end
end

local function restoreCaptureCVars(capture)
    if not capture.cvars then
        return
    end
    local currentGamepadMode = gamepadUIEnabled()
    for index = #capture.cvars, 1, -1 do
        local cvar = capture.cvars[index]
        if not cvar.gamepadOwned or capture.gamepadUIEnabled == currentGamepadMode then
            if cvar.gamepadOwned and currentGamepadMode then
                pcall(C_CVar.SetTempCVar, cvar.name, cvar.value)
            else
                pcall(C_CVar.RemoveTempCVar, cvar.name)
            end
        end
    end
    capture.cvars = nil
end

local function applyCaptureCVars(capture)
    if type(C_CVar) ~= "table"
        or type(C_CVar.GetCVar) ~= "function"
        or type(C_CVar.GetCVarInfo) ~= "function"
        or type(C_CVar.SetTempCVar) ~= "function"
        or type(C_CVar.RemoveTempCVar) ~= "function" then
        return false
    end

    capture.cvars = {}
    capture.gamepadUIEnabled = gamepadUIEnabled()
    for _, setting in ipairs(captureCVars) do
        local name, desired, required, gamepadOwned = setting[1], setting[2], setting[3], setting[4]
        local infoOK, _, _, _, _, _, isSecure, isReadOnly = pcall(C_CVar.GetCVarInfo, name)
        local valueOK, current = pcall(C_CVar.GetCVar, name)
        if infoOK and valueOK and type(current) == "string" and not isSecure and not isReadOnly and current ~= desired then
            capture.cvars[#capture.cvars + 1] = {name = name, value = current, gamepadOwned = gamepadOwned}
            local setOK, success = pcall(C_CVar.SetTempCVar, name, desired)
            local verifyOK, updated = pcall(C_CVar.GetCVar, name)
            if not setOK or success == false or not verifyOK or updated ~= desired then
                if verifyOK and updated == current then
                    table.remove(capture.cvars)
                end
                if required then
                    return false
                end
            end
        end
    end
    return true
end

local function finishCapture(capture, event)
    if pendingCapture ~= capture then
        return
    end
    pendingCapture = nil
    if capture.markerAttempted then
        pcall(ST.HideVistaCaptureMarker)
        capture.markerAttempted = nil
    end
    restoreCaptureCVars(capture)
    restoreCaptureUI(capture)
    if event == "SCREENSHOT_SUCCEEDED" and capture.location and not capture.markerShown then
        ST.ShowVistaCaptureCode(capture.location)
    elseif event == "SCREENSHOT_FAILED" then
        if capture.location then
            message("Screenshot fehlgeschlagen. Der Aufnahmeort bleibt im Verlauf gespeichert.")
        else
            message("Screenshot fehlgeschlagen. Die Oberfläche wurde wiederhergestellt.")
        end
    end
end

function ST.CleanScreenshot()
    local hideInterface = ST.IsEnabled("hideInterfaceScreenshot")
    local saveVistaLocation = ST.IsEnabled("fvCaptureEnabled")
    if not hideInterface and not saveVistaLocation then
        return false
    end
    if pendingCapture then
        message("Ein Screenshot wird bereits aufgenommen.")
        return false
    end
    if type(Screenshot) ~= "function" then
        message("Screenshots werden von diesem Client nicht unterstützt.")
        return false
    end

    local capture = {
        waitForEvent = screenshotEvents and not completionUncertain,
        location = saveVistaLocation and ST.GetVistaCaptureLocation() or nil,
    }
    if capture.location then
        capture.location.timestamp = time()
        ST.HideVistaCaptureCode()
    end
    pendingCapture = capture
    if hideInterface then
        if not applyCaptureCVars(capture) then
            finishCapture(capture)
            message("Namen und Markierungen konnten nicht ausgeblendet werden. Screenshot abgebrochen.")
            return false
        end
    end

    if hideInterface and UIParent:IsShown() then
        local ok, alpha = pcall(UIParent.GetAlpha, UIParent)
        if not ok or type(alpha) ~= "number" then
            finishCapture(capture)
            message("Die Spieloberfläche konnte nicht ausgeblendet werden. Screenshot abgebrochen.")
            return false
        elseif alpha > 0 then
            capture.uiAlpha = alpha
            local hidden = pcall(UIParent.SetAlpha, UIParent, 0)
            local alphaOK, hiddenAlpha = pcall(UIParent.GetAlpha, UIParent)
            if not hidden or not alphaOK or hiddenAlpha ~= 0 then
                finishCapture(capture)
                message("Die Spieloberfläche konnte nicht ausgeblendet werden. Screenshot abgebrochen.")
                return false
            end
        end
    end

    local map = Minimap
    if hideInterface and map and not map:IsForbidden() and not map:IsProtected() and map:IsShown() then
        -- Die nativen Minimap-Symbole und der FarmHUD-Schalter können die Deckkraft ignorieren.
        if pcall(map.Hide, map) and not map:IsShown() then
            capture.hiddenMinimap = map
        end
    end

    if capture.location and type(ST.ShowVistaCaptureMarker) == "function" then
        capture.markerAttempted = true
        local markerCallOK, markerShown = pcall(ST.ShowVistaCaptureMarker, capture.location)
        capture.markerShown = markerCallOK and markerShown == true
        if not capture.markerShown then
            pcall(ST.HideVistaCaptureMarker)
        end
    end

    C_Timer.After(screenshotDelay, function()
        if pendingCapture ~= capture then
            return
        end
        capture.requested = true
        if capture.waitForEvent then
            C_Timer.After(5, function()
                if pendingCapture == capture then
                    finishCapture(capture)
                    completionUncertain = true
                    if capture.location then
                        message("Zeitüberschreitung beim Screenshot. Die Oberfläche wurde wiederhergestellt. Der Code bleibt im Aufnahmeverlauf verfügbar.")
                    else
                        message("Zeitüberschreitung beim Screenshot. Die Oberfläche wurde wiederhergestellt.")
                    end
                end
            end)
        end

        local tookScreenshot = pcall(Screenshot)
        if not tookScreenshot then
            finishCapture(capture)
            message("Screenshot fehlgeschlagen. Die Oberfläche wurde wiederhergestellt.")
            return
        end
        if capture.location then
            ST.AddVistaCapture(capture.location)
        end
        if not capture.waitForEvent then
            C_Timer.After(fallbackRestoreDelay, function()
                finishCapture(capture)
            end)
            if capture.location then
                message("Aufnahme gespeichert. Den Code findest du im Vista-Verlauf.")
            end
        end
    end)
    return true
end

captureEvents:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGOUT" then
        if pendingCapture then
            finishCapture(pendingCapture)
        end
    elseif event == "SCREENSHOT_SUCCEEDED" or event == "SCREENSHOT_FAILED" then
        local capture = pendingCapture
        if capture and capture.requested and capture.waitForEvent then
            finishCapture(capture, event)
        end
    end
end)
captureEvents:RegisterEvent("PLAYER_LOGOUT")
