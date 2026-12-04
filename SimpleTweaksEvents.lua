-- Ereignisse und der kurze Prüfintervall. Die Funktionen selbst stehen in den anderen Dateien.
local ST = SimpleTweaks
local frame = CreateFrame("Frame")
local rangeUpdateElapsed = 0

local function OnNameplateAdded(unit)
    ST.activeNameplateUnits[unit] = true
    local plate = ST.NamePlateFor(unit)
    if plate then
        ST.nameplateByUnit[unit] = plate
    end
    if ST.IsEnabled("hunterRangeIndicator") then
        ST.SetNameplateIndicatorEnabled(true)
    end
    if ST.IsEnabled("npcNameOnly") then
        ST.ApplyNpcNameOnly(unit)
    end
    if SimpleTweaksDB and SimpleTweaksDB.comboPoints then
        ST.UpdateComboPlate(unit)
    end
end

local function OnNameplateRemoved(unit)
    local plate = ST.nameplateByUnit[unit]
    ST.nameplateByUnit[unit] = nil
    if not plate then
        plate = ST.NamePlateFor(unit)
    end
    if plate then
        ST.RestoreNpcPlate(plate)
        ST.HideCombo(plate)
    end
    ST.activeNameplateUnits[unit] = nil
    ST.ClearRangeIndicator(unit)
    if ST.IsEnabled("hunterRangeIndicator") then
        ST.SetNameplateIndicatorEnabled(true)
    end
end

frame:RegisterEvent("ADDON_LOADED")
pcall(frame.RegisterEvent, frame, "NAME_PLATE_UNIT_ADDED")
pcall(frame.RegisterEvent, frame, "NAME_PLATE_UNIT_REMOVED")
pcall(frame.RegisterEvent, frame, "PLAYER_TARGET_CHANGED")
pcall(frame.RegisterEvent, frame, "UNIT_COMBO_POINTS")
pcall(frame.RegisterEvent, frame, "UNIT_POWER_UPDATE")
pcall(frame.RegisterEvent, frame, "PLAYER_ENTERING_WORLD")
pcall(frame.RegisterEvent, frame, "PLAYER_LOGOUT")
pcall(frame.RegisterEvent, frame, "ACTIONBAR_SLOT_CHANGED")
pcall(frame.RegisterEvent, frame, "UPDATE_BONUS_ACTIONBAR")
pcall(frame.RegisterEvent, frame, "UPDATE_VEHICLE_ACTIONBAR")
pcall(frame.RegisterEvent, frame, "UPDATE_OVERRIDE_ACTIONBAR")
pcall(frame.RegisterEvent, frame, "ACTIONBAR_PAGE_CHANGED")
pcall(frame.RegisterEvent, frame, "UPDATE_SHAPESHIFT_FORM")
pcall(frame.RegisterEvent, frame, "UPDATE_SHAPESHIFT_FORMS")
pcall(frame.RegisterEvent, frame, "PLAYER_REGEN_ENABLED")
if EventRegistry and EventRegistry.RegisterCallback then
    EventRegistry:RegisterCallback("EditMode.Enter", ST.UpdateStanceBar, ST)
    EventRegistry:RegisterCallback("EditMode.Exit", ST.UpdateStanceBar, ST)
end
frame:SetScript("OnEvent", function(_, event, loadedAddon, arg2)
    if event == "PLAYER_LOGOUT" then
        ST.RestoreFarmHudCVars()
        return
    elseif event == "NAME_PLATE_UNIT_ADDED" then
        OnNameplateAdded(loadedAddon)
        return
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        OnNameplateRemoved(loadedAddon)
        return
    elseif event == "PLAYER_TARGET_CHANGED" or event == "UNIT_COMBO_POINTS" or (event == "UNIT_POWER_UPDATE" and (arg2 == nil or arg2 == "COMBO_POINTS")) then
        if ST.IsEnabled("hunterRangeIndicator") and event == "PLAYER_TARGET_CHANGED" then
            ST.SetNameplateIndicatorEnabled(true)
        end
        if SimpleTweaksDB and SimpleTweaksDB.comboPoints then
            ST.RefreshComboPoints()
        end
        return
    elseif event == "PLAYER_REGEN_ENABLED" then
        ST.RefreshMacroNames()
        ST.UpdateStanceBar()
        ST.UpdateFarmHud()
        return
    elseif event == "PLAYER_ENTERING_WORLD" or event == "ACTIONBAR_SLOT_CHANGED" or event == "UPDATE_BONUS_ACTIONBAR" or event == "UPDATE_VEHICLE_ACTIONBAR" or event == "UPDATE_OVERRIDE_ACTIONBAR" or event == "ACTIONBAR_PAGE_CHANGED" or event == "UPDATE_SHAPESHIFT_FORM" or event == "UPDATE_SHAPESHIFT_FORMS" then
        if event == "PLAYER_ENTERING_WORLD" then
            ST.UpdateFarmHud()
            if ST.UpdateEmoteWheelButton then
                ST.UpdateEmoteWheelButton()
            end
        end
        ST.RefreshMacroNames()
        ST.UpdateStanceBar()
        ST.UpdateFpsCounter()
        if ST.IsEnabled("npcNameOnly") then
            ST.RefreshNpcNameOnly()
        end
        if SimpleTweaksDB and SimpleTweaksDB.comboPoints then
            ST.RefreshComboPoints()
        end
        return
    end
    if event ~= "ADDON_LOADED" or loadedAddon ~= ST.addonName then
        return
    end

    SimpleTweaksDB = SimpleTweaksDB or {}
    for key, value in pairs(ST.DEFAULTS) do
        if SimpleTweaksDB[key] == nil then
            SimpleTweaksDB[key] = value
        end
    end
    ST.SetUILocale(SimpleTweaksDB.uiLanguage)
    ST.SetInstantLootEnabled(SimpleTweaksDB.instantLoot)
    ST.SetLootReceiptEnabled(SimpleTweaksDB.lootReceiptEnabled)
    ST.SetQuestTrackerOutline(SimpleTweaksDB.questTrackerOutline)

    if ST.IsEnabled("disableMapFade") then
        ST.UpdateMapFade(true)
    end
    if ST.IsEnabled("hunterRangeIndicator") then
        ST.SetNameplateIndicatorEnabled(true)
    end

    ST.RefreshMacroNames()
    ST.UpdateStanceBar()
    ST.UpdateFpsCounter()
    if SimpleTweaksSwing and SimpleTweaksSwing.Init then
        SimpleTweaksSwing.Init()
    end
    if SimpleTweaksFiveSec and SimpleTweaksFiveSec.Init then
        SimpleTweaksFiveSec.Init()
    end
    if AddonCompartmentFrame and AddonCompartmentFrame.RegisterAddon then
        AddonCompartmentFrame:RegisterAddon({
            text = "SimpleTweaks",
            icon = C_AddOns.GetAddOnMetadata(ST.addonName, "IconTexture"),
            notCheckable = true,
            func = ST.OpenOptions,
        })
    end
    if ST.UpdateEmoteWheelButton then
        ST.UpdateEmoteWheelButton()
    end
    if not SimpleTweaksDB.suppressAddonToasts then
        ST.Print(ST.GetUIString("loaded"))
    end
    frame:UnregisterEvent("ADDON_LOADED")
    ST.UpdatePeriodicRefresh()
end)

local periodicRunning = false

local function NeedsPeriodicRefresh()
    if not SimpleTweaksDB then
        return false
    end
    return ST.IsEnabled("hunterRangeIndicator")
        or ST.IsEnabled("npcNameOnly")
        or SimpleTweaksDB.showFps == true
        or SimpleTweaksDB.comboPoints == true
end

local function OnPeriodicUpdate(_, elapsed)
    rangeUpdateElapsed = rangeUpdateElapsed + elapsed
    if rangeUpdateElapsed < 0.2 then
        return
    end
    rangeUpdateElapsed = 0
    if ST.IsEnabled("hunterRangeIndicator") then
        ST.SetNameplateIndicatorEnabled(true)
    end
    if ST.IsEnabled("npcNameOnly") then
        ST.RefreshNpcNameOnly()
    end
    if SimpleTweaksDB.showFps then
        ST.UpdateFpsCounter()
    end
    if SimpleTweaksDB.comboPoints then
        ST.RefreshComboPoints()
    end
end

function ST.UpdatePeriodicRefresh()
    local needed = NeedsPeriodicRefresh()
    if needed == periodicRunning then
        return
    end
    periodicRunning = needed
    rangeUpdateElapsed = 0
    frame:SetScript("OnUpdate", needed and OnPeriodicUpdate or nil)
end

ST.UpdatePeriodicRefresh()
