local path = assert(arg[1])
local actionCalls, changes = 0, 0
local enabled = false
local inCombat = false
SimpleTweaks = {IsEnabled = function() return enabled end}
function InCombatLockdown() return inCombat end
function GetActionInfo(i) actionCalls = actionCalls + 1; return i % 2 == 0 and 'macro' or 'spell' end
ActionBarActionEventsFrame = {frames = {}}
ActionBarButtonEventsFrame = {frames = {}}
local buttons = {}
for i=1,120 do
  local name = {shown = true}
  function name:IsShown() return self.shown end
  function name:Hide() self.shown=false; changes=changes+1 end
  function name:Show() self.shown=true; changes=changes+1 end
  local b = {action=i, Name=name}
  buttons[i] = b
  ActionBarActionEventsFrame.frames[b] = true
  if i <= 60 then ActionBarButtonEventsFrame.frames[i]=b end
end
buttons[1].Name.shown = false
assert(loadfile(path))()
SimpleTweaks.RefreshMacroNames()
assert(actionCalls == 0 and changes == 0 and not buttons[1].Name.shown, "disabled macro names must not inspect or modify buttons")
enabled = true
SimpleTweaks.RefreshMacroNames()
for i,b in ipairs(buttons) do assert(b.Name.shown == (i % 2 ~= 0 and i ~= 1)) end
local firstCalls, firstChanges = actionCalls, changes
actionCalls, changes = 0, 0
for _=1,1000 do SimpleTweaks.RefreshMacroNames() end
print(path, 'initial API/visibility calls', firstCalls, firstChanges, 'steady API/visibility calls', actionCalls, changes)
enabled=false; SimpleTweaks.RefreshMacroNames()
for i,b in ipairs(buttons) do assert(b.Name.shown == (i ~= 1)) end
enabled=true; buttons[2].Name.shown=true; SimpleTweaks.RefreshMacroNames(); assert(not buttons[2].Name.shown)
buttons[2].action=3; SimpleTweaks.RefreshMacroNames(); assert(buttons[2].Name.shown)
buttons[4].Name.shown=true; inCombat=true; enabled=false
local beforeCombatCalls, beforeCombatChanges = actionCalls, changes
SimpleTweaks.RefreshMacroNames()
assert(buttons[4].Name.shown and actionCalls == beforeCombatCalls and changes == beforeCombatChanges)
inCombat=false; SimpleTweaks.RefreshMacroNames(); assert(buttons[4].Name.shown)
enabled=true; SimpleTweaks.RefreshMacroNames(); assert(not buttons[4].Name.shown)
inCombat=true; buttons[4].action=5; SimpleTweaks.RefreshMacroNames(); assert(not buttons[4].Name.shown)
inCombat=false; SimpleTweaks.RefreshMacroNames(); assert(buttons[4].Name.shown)
