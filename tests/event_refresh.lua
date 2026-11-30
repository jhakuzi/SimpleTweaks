local frame={}
function frame:RegisterEvent() end
function frame:UnregisterEvent() end
function frame:SetScript(name, fn) self[name]=fn end
function CreateFrame() return frame end
local count=0
SimpleTweaks={addonName='SimpleTweaks', DEFAULTS={}, activeNameplateUnits={}, nameplateByUnit={}, IsEnabled=function() return false end, RefreshMacroNames=function() count=count+1 end}
setmetatable(SimpleTweaks,{__index=function() return function() end end})
SimpleTweaksDB={suppressAddonToasts=true}
assert(loadfile('SimpleTweaksEvents.lua'))()
frame.OnEvent(frame,'ADDON_LOADED','SimpleTweaks'); assert(count==1)
count=0; frame.OnEvent(frame,'ACTIONBAR_SLOT_CHANGED'); assert(count==1)
print('initialization and action-bar events refresh once')
