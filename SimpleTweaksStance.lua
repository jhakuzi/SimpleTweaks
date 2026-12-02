-- Haltungsanzeige ausblenden.
local ST = SimpleTweaks
local IsEnabled = ST.IsEnabled
local hiddenAlphas = setmetatable({}, { __mode = "k" })

local function ShouldHideStance()
    if not IsEnabled("hideStanceBar") then
        return false
    end
    local manager = EditModeManagerFrame
    if manager and manager.IsEditModeActive and manager:IsEditModeActive() then
        return false
    end
    return true
end

local function SetStanceHidden(frame, hide)
    if not frame then
        return
    end
    if hide then
        if hiddenAlphas[frame] == nil then
            hiddenAlphas[frame] = frame:GetAlpha()
        end
        if frame:GetAlpha() ~= 0 then
            frame:SetAlpha(0)
        end
    elseif hiddenAlphas[frame] ~= nil then
        local originalAlpha = hiddenAlphas[frame]
        hiddenAlphas[frame] = nil
        if frame:GetAlpha() ~= originalAlpha then
            frame:SetAlpha(originalAlpha)
        end
    end
end

local function UpdateStanceBar()
    if InCombatLockdown and InCombatLockdown() then
        return
    end
    local hide = ShouldHideStance()
    SetStanceHidden(StanceBar, hide)
    SetStanceHidden(StanceBarFrame, hide)
    SetStanceHidden(ShapeshiftBarFrame, hide)
end

ST.UpdateStanceBar = UpdateStanceBar
