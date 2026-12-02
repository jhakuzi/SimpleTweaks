local Widget = {}
local function noOp() end
for _, method in ipairs({
    "SetFrameLevel", "SetIgnoreParentAlpha", "SetClampedToScreen", "RegisterForClicks", "RegisterForDrag",
    "SetAtlas", "SetTexture", "AddMaskTexture", "SetHighlightTexture",
}) do Widget[method] = noOp end

local function NewWidget(parent)
    local widget = setmetatable({
        shown = true, width = 160, height = 160, alpha = 1, zoom = 2,
        mouseClick = true, mouseMotion = true, mouseWheel = true,
        children = {}, points = {}, scripts = {},
    }, { __index = Widget })
    if parent then parent.children[#parent.children + 1] = widget end
    return widget
end
function Widget:SetScript(key, script) self.scripts[key] = script end
function Widget:GetSize() return self.width, self.height end
function Widget:SetSize(width, height) self.width, self.height = width, height end
function Widget:GetCenter() return 500, 300 end
function Widget:GetEffectiveScale() return 1 end
function Widget:GetFrameLevel() return 1 end
function Widget:GetZoom() return self.zoom end
function Widget:SetZoom(zoom) self.zoom = zoom end
function Widget:GetAlpha() return self.alpha end
function Widget:SetAlpha(alpha) self.alpha = alpha end
function Widget:GetNumPoints() return #self.points end
function Widget:GetPoint(index) return unpack(self.points[index or 1]) end
function Widget:ClearAllPoints() self.points = {} end
function Widget:SetPoint(...) self.points[#self.points + 1] = { ... } end
function Widget:SetAllPoints(relative) self:SetPoint("ALL", relative) end
function Widget:CreateTexture() return NewWidget() end
function Widget:CreateMaskTexture() return NewWidget() end
function Widget:GetChildren() return unpack(self.children) end
function Widget:IsShown() return self.shown end
function Widget:SetShown(shown) if shown then self:Show() else self:Hide() end end
function Widget:Show() self.shown = true end
function Widget:Hide()
    if not self.shown then return end
    self.shown = false
    if self.scripts.OnHide then self.scripts.OnHide(self) end
end
function Widget:IsForbidden() return false end
function Widget:CanChangeProtectedState() return true end
function Widget:EnableMouse(enabled) self.mouseClick, self.mouseMotion = enabled, enabled end
function Widget:EnableMouseWheel(enabled) self.mouseWheel = enabled end
function Widget:IsMouseClickEnabled() return self.mouseClick end
function Widget:IsMouseMotionEnabled() return self.mouseMotion end
function Widget:IsMouseWheelEnabled() return self.mouseWheel end
function Widget:SetMouseClickEnabled(enabled) self.mouseClick = enabled end
function Widget:SetMouseMotionEnabled(enabled) self.mouseMotion = enabled end

local created = {}
function CreateFrame(kind, _, parent)
    assert(kind == "Button" and parent == Minimap)
    local frame = NewWidget(parent)
    created[#created + 1] = frame
    return frame
end

UIParent = NewWidget()
Minimap = NewWidget()
Minimap:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -5, -5)
Minimap.ZoomIn, Minimap.ZoomOut = NewWidget(Minimap), NewWidget(Minimap)
MinimapBackdrop = NewWidget()
GameTooltip = {
    SetOwner = function(self, owner) self.owner = owner end,
    IsOwned = function(self, owner) return self.owner == owner end,
    SetText = noOp,
    AddLine = noOp,
    Show = function(self) self.shown = true end,
    Hide = function(self) self.shown, self.owner = false, nil end,
}
local tickers = {}
C_Timer = {
    NewTicker = function(delay, callback)
        assert(delay == 0.2)
        local ticker = { callback = callback, Cancel = function(self) self.cancelled = true end }
        tickers[#tickers + 1] = ticker
        return ticker
    end,
}
local cvars = { rotateMinimap = "0", questPOI = "1" }
function GetCVar(key) return cvars[key] end
function SetCVar(key, value) cvars[key] = value end
local inCombat = false
function InCombatLockdown() return inCombat end
function GetCursorPosition() return 500, 300 end
EventRegistry = { RegisterCallback = noOp }

assert(loadfile("SimpleTweaks.lua"))("SimpleTweaks")
assert(loadfile("SimpleTweaksLocalization.lua"))()
assert(loadfile("SimpleTweaksFarmHud.lua"))()
local ST = SimpleTweaks
local rim = { x = 0.125, y = -0.5 }
local screen = { x = -24, y = 55 }
SimpleTweaksDB = {
    farmHud = true, farmHudButtonRim = rim, farmHudButtonScreen = screen,
    farmHudSize = ST.DEFAULTS.farmHudSize, farmHudRotate = true, farmHudQuestBlobs = false,
}
assert(ST.DEFAULTS.farmHudShowMinimapButton)

local bindings = assert(io.open("Bindings.xml"))
local bindingSource = bindings:read("*a"):match('name="SIMPLETWEAKS_TOGGLE_FARMHUD"[^>]*>(.-)</Binding>')
bindings:close()
local PressBinding = assert(loadstring(bindingSource))

local function AssertButtonPosition(relative, x, y)
    local button = assert(created[1])
    local point, parent, relativePoint, xOffset, yOffset = button:GetPoint()
    assert(button:IsShown() and point == "CENTER" and parent == relative and relativePoint == "CENTER")
    assert(xOffset == x and yOffset == y)
    assert(SimpleTweaksDB.farmHudButtonRim == rim and SimpleTweaksDB.farmHudButtonScreen == screen)
end

ST.UpdateFarmHudButton()
local button = assert(created[1])
AssertButtonPosition(Minimap, 20, -80)
button.scripts.OnDragStart(button)
assert(button.scripts.OnUpdate)
button.scripts.OnEnter(button)
assert(GameTooltip:IsOwned(button) and GameTooltip.shown)
SimpleTweaksDB.farmHudShowMinimapButton = false
ST.UpdateFarmHudButton()
assert(not button:IsShown() and not button.scripts.OnUpdate and not GameTooltip.shown)

PressBinding()
assert(Minimap.width == 440 and Minimap.alpha == 0 and Minimap.zoom == 0 and not button:IsShown())
assert(Minimap.points[1][2] == UIParent and cvars.rotateMinimap == "1" and cvars.questPOI == "0")
assert(Minimap.mouseClick == false and Minimap.mouseMotion == false and Minimap.mouseWheel == false)
assert(#tickers == 1 and not tickers[1].cancelled)

inCombat = true
SimpleTweaksDB.farmHudShowMinimapButton = true
ST.UpdateFarmHudButton()
AssertButtonPosition(UIParent, -24, 55)
SimpleTweaksDB.farmHudShowMinimapButton = false
ST.UpdateFarmHudButton()
assert(not button:IsShown() and Minimap.width == 440 and not tickers[1].cancelled)
inCombat = false
PressBinding()
assert(Minimap.width == 160 and Minimap.alpha == 1 and Minimap.zoom == 2 and not button:IsShown())
assert(Minimap.points[1][1] == "TOPRIGHT" and cvars.rotateMinimap == "0" and cvars.questPOI == "1")
assert(Minimap.mouseClick and Minimap.mouseMotion and Minimap.mouseWheel and tickers[1].cancelled)

SimpleTweaksDB.farmHudShowMinimapButton = true
ST.UpdateFarmHudButton()
AssertButtonPosition(Minimap, 20, -80)
button.scripts.OnClick(button)
AssertButtonPosition(UIParent, -24, 55)
button.scripts.OnClick(button)
AssertButtonPosition(Minimap, 20, -80)
assert(#created == 1 and tickers[2].cancelled)

-- A saved disabled state prevents construction when the addon loads.
SimpleTweaksDB.farmHudShowMinimapButton = false
assert(loadfile("SimpleTweaksFarmHud.lua"))()
ST.UpdateFarmHudButton()
assert(#created == 1)
PressBinding()
assert(#created == 1 and Minimap.width == 440)
PressBinding()
assert(Minimap.width == 160 and tickers[3].cancelled)

print("FarmHUD optional minimap button, saved positions, and hidden-button key binding passed")
