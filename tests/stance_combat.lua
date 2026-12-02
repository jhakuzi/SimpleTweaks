local enabled, inCombat = false, false
local setAlphaCalls, showCalls = 0, 0
SimpleTweaks = { IsEnabled = function(key) return key == "hideStanceBar" and enabled end }
function InCombatLockdown() return inCombat end

local stance = { alpha = 0.6, shown = false }
function stance:GetAlpha() return self.alpha end
function stance:SetAlpha(alpha) self.alpha = alpha; setAlphaCalls = setAlphaCalls + 1 end
function stance:IsShown() return self.shown end
function stance:Show() self.shown = true; showCalls = showCalls + 1 end
StanceBar, StanceBarFrame, ShapeshiftBarFrame = stance, nil, nil

local unregisterCalls = 0
function UnregisterStateDriver() unregisterCalls = unregisterCalls + 1 end
assert(loadfile("SimpleTweaksStance.lua"))()

SimpleTweaks.UpdateStanceBar()
assert(setAlphaCalls == 0 and unregisterCalls == 0, "disabled stance feature must not touch the frame or driver")

enabled = true
SimpleTweaks.UpdateStanceBar()
assert(stance.alpha == 0)
assert(unregisterCalls == 0, "native visibility driver must remain registered")

inCombat = true
enabled = false
SimpleTweaks.UpdateStanceBar()
assert(stance.alpha == 0 and setAlphaCalls == 1, "stance restoration must defer during combat")
inCombat = false
SimpleTweaks.UpdateStanceBar()
assert(stance.alpha == 0.6)
assert(not stance.shown and showCalls == 0, "restoring alpha must not override Blizzard visibility")
assert(unregisterCalls == 0)

enabled = true
SimpleTweaks.UpdateStanceBar()
EditModeManagerFrame = { IsEditModeActive = function() return true end }
SimpleTweaks.UpdateStanceBar()
assert(stance.alpha == 0.6, "Edit Mode must restore the prior alpha")
print("stance option, combat deferral, native driver, and Edit Mode behavior passed")
