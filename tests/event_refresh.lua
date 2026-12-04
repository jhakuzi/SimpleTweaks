local frame={}
local registeredEvents = {}
function frame:RegisterEvent(event) registeredEvents[event] = true end
function frame:UnregisterEvent() end
function frame:SetScript(name, fn) self[name]=fn end
function CreateFrame() return frame end
local editModeCallbacks = {}
EventRegistry = { RegisterCallback = function(_, event, callback) editModeCallbacks[event] = callback end }
local macroRefreshes, stanceUpdates = 0, 0
SimpleTweaks={addonName='SimpleTweaks', DEFAULTS={}, activeNameplateUnits={}, nameplateByUnit={}, IsEnabled=function(key) return key == 'hideMacroNames' or key == 'hideStanceBar' end, RefreshMacroNames=function() macroRefreshes=macroRefreshes+1 end, UpdateStanceBar=function() stanceUpdates=stanceUpdates+1 end}
setmetatable(SimpleTweaks,{__index=function() return function() end end})
SimpleTweaksDB={suppressAddonToasts=true}
assert(loadfile('SimpleTweaksEvents.lua'))()
assert(registeredEvents['UPDATE_VEHICLE_ACTIONBAR'] and registeredEvents['UPDATE_OVERRIDE_ACTIONBAR'])
frame.OnEvent(frame,'ADDON_LOADED','SimpleTweaks'); assert(macroRefreshes==1 and stanceUpdates==1)
macroRefreshes, stanceUpdates = 0, 0
frame.OnEvent(frame,'ACTIONBAR_SLOT_CHANGED'); assert(macroRefreshes==1 and stanceUpdates==1)
macroRefreshes, stanceUpdates = 0, 0
frame.OnEvent(frame,'UPDATE_VEHICLE_ACTIONBAR'); assert(macroRefreshes==1 and stanceUpdates==1)
macroRefreshes, stanceUpdates = 0, 0
frame.OnEvent(frame,'UPDATE_OVERRIDE_ACTIONBAR'); assert(macroRefreshes==1 and stanceUpdates==1)
macroRefreshes, stanceUpdates = 0, 0
frame.OnEvent(frame,'UPDATE_SHAPESHIFT_FORM'); assert(macroRefreshes==1 and stanceUpdates==1)
macroRefreshes, stanceUpdates = 0, 0
assert(editModeCallbacks['EditMode.Enter'] and editModeCallbacks['EditMode.Exit'])
editModeCallbacks['EditMode.Enter'](); assert(macroRefreshes==0 and stanceUpdates==1)
stanceUpdates = 0; editModeCallbacks['EditMode.Exit'](); assert(macroRefreshes==0 and stanceUpdates==1)
macroRefreshes, stanceUpdates = 0, 0
frame.OnEvent(frame,'PLAYER_REGEN_ENABLED'); assert(macroRefreshes==1 and stanceUpdates==1)
macroRefreshes, stanceUpdates = 0, 0
assert(not frame.OnUpdate, "the refresh loop stays off while nothing needs it")
print('action, shapeshift, Edit Mode, and combat-end events refresh; 200 ms loop does not')
