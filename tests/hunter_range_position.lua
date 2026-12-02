local widgets = {}
local Widget = {}
local function NewWidget(kind, parent, x, y, width, height)
    local widget = setmetatable({
        kind = kind, parent = parent, rect = { x, y, width, height },
        children = {}, regions = {}, shown = true, alpha = 1, scale = 1,
        events = {}, unitEvents = {}, scripts = {}, anchorChanges = 0, boundsReads = 0,
    }, { __index = Widget })
    if parent then
        local list = (kind == "Frame" or kind == "StatusBar") and parent.children or parent.regions
        list[#list + 1] = widget
    end
    return widget
end

function Widget:GetObjectType() return self.kind end
function Widget:GetParent() return self.parent end
function Widget:GetChildren() return unpack(self.children) end
function Widget:GetRegions() return unpack(self.regions) end
function Widget:IsForbidden() return self.forbidden or false end
function Widget:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function Widget:DoesClipChildren() return self.clips or false end
function Widget:GetAlpha() return self.alpha end
function Widget:GetEffectiveScale() return self.scale end
function Widget:GetText() return self.text end
function Widget:GetStringWidth() return self.textWidth end
function Widget:GetJustifyH() return self.justifyH or "CENTER" end
function Widget:GetTexture() return self.texture end
function Widget:GetAtlas() return self.atlas end
function Widget:GetRect()
    self.boundsReads = self.boundsReads + 1
    if self.unreadable then error("restricted bounds") end
    return unpack(self.rect)
end
function Widget:ClearAllPoints()
    assert(self.addonOwned, "nameplate elements must remain untouched")
    self.point = nil
end
function Widget:SetPoint(...)
    assert(self.addonOwned, "nameplate elements must remain untouched")
    self.anchorChanges = self.anchorChanges + 1
    self.point = { ... }
end
function Widget:SetAllPoints(relative) self:SetPoint("ALL", relative) end
function Widget:SetSize(width, height)
    assert(self.addonOwned)
    self.rect[3], self.rect[4] = width, height
end
function Widget:SetTexture(texture) self.texture = texture end
function Widget:SetColorTexture(...) self.color = { ... } end
function Widget:Show() assert(self.addonOwned); self.shown = true end
function Widget:Hide() assert(self.addonOwned); self.shown = false end
function Widget:AddMaskTexture(mask) self.mask = mask end
function Widget:CreateTexture()
    local texture = NewWidget("Texture", self)
    texture.addonOwned = true
    return texture
end
function Widget:CreateMaskTexture()
    local texture = NewWidget("MaskTexture", self)
    texture.addonOwned = true
    return texture
end
function Widget:RegisterEvent(event) self.events[event] = true end
function Widget:RegisterUnitEvent(event, unit)
    if event == "UNIT_NAME_UPDATE" then error("unit registration unavailable") end
    self.unitEvents[event] = unit
    self:RegisterEvent(event)
end
function Widget:UnregisterEvent(event) self.events[event] = nil end
function Widget:UnregisterAllEvents() self.events, self.unitEvents = {}, {} end
function Widget:SetScript(key, script) self.scripts[key] = script end
function Widget:Fire(event, ...)
    if self.events[event] then self.scripts.OnEvent(self, event, ...) end
end

function CreateFrame()
    local frame = NewWidget("Frame")
    widgets[#widgets + 1] = frame
    return frame
end

local function BuildNameplate(x, y)
    local plate = NewWidget("Frame", UIParent, x - 4, y - 4, 158, 65)
    local frame = NewWidget("Frame", plate, x, y, 150, 55)
    local bars = NewWidget("Frame", frame, x + 12, y + 12, 112, 12)
    local health = NewWidget("StatusBar", bars, x + 12, y + 12, 112, 12)
    local name = NewWidget("FontString", frame, x + 12, y + 28, 112, 10)
    name.text, name.textWidth, name.justifyH = "Target", 36, "LEFT"
    local auras = NewWidget("Frame", frame, x + 10, y + 38, 130, 25)
    plate.UnitFrame, frame.HealthBarsContainer, frame.name = frame, bars, name
    bars.healthBar = health
    return plate, frame, health, name, auras
end

local function AddArt(parent, x, y, width, height)
    local art = NewWidget("Texture", parent, x, y, width, height)
    art.texture, art.shown = "art", false
    return art
end

local function AssertAnchor(border, relative, x, y, point, relativePoint)
    assert(border.shown and border.point[1] == (point or "CENTER") and border.point[2] == relative
        and border.point[3] == (relativePoint or "BOTTOMLEFT"), "unexpected indicator anchor")
    assert(math.abs(border.point[4] - x) < 0.001 and math.abs(border.point[5] - y) < 0.001,
        ("unexpected indicator position (%s, %s), expected (%s, %s)"):format(border.point[4], border.point[5], x, y))
end

UIParent = NewWidget("Frame", nil, 0, 0, 600, 500)
local firstPlate, firstFrame, health, name, auras = BuildNameplate(100, 100)
local secondPlate, secondFrame = BuildNameplate(250, 140)
local aura = AddArt(auras, 120, 143, 20, 12)
local decoration = AddArt(firstPlate, 120, 158, 18, 10)
local leftBorder = AddArt(health, 107, 140, 18, 13)
local plates = { nameplate1 = firstPlate, nameplate2 = secondPlate }
local target, class, attackable = "nameplate1", "HUNTER", true
local melee, ranged = false, true
local rangeQueries = 0
local function AssertTarget(unit)
    assert(unit == target, "range must only be queried for the targeted nameplate")
    rangeQueries = rangeQueries + 1
end
C_NamePlate = { GetNamePlateForUnit = function(unit) return plates[unit] end }
C_Item = { IsItemInRange = function(id, unit) assert(id == 8149 or not melee); AssertTarget(unit); return melee end }
C_Spell = { IsSpellInRange = function(id, unit) assert(id == 75); AssertTarget(unit); return ranged end }
function UnitClass(unit) assert(unit == "player"); return class, class end
function UnitExists(unit) return unit == "target" and target ~= nil end
function UnitCanAttack(_, unit) return attackable and (unit == "target" or unit == target) end
function UnitIsUnit(unit, other) return other == "target" and unit == target end
local pending = {}
C_Timer = { After = function(delay, callback) assert(delay == 0); pending[#pending + 1] = callback end }
local function FlushEvents()
    local callbacks = pending
    pending = {}
    for _, callback in ipairs(callbacks) do callback() end
end

assert(loadfile("SimpleTweaks.lua"))("SimpleTweaks")
local ST = SimpleTweaks
SimpleTweaksDB = { hunterRangeIndicator = true, npcNameOnly = false }
ST.RestoreNpcPlate = function() end
ST.HideCombo = function() end
ST.RefreshMacroNames = function() end
ST.UpdateStanceBar = function() end
ST.UpdateFarmHud = function() end
assert(loadfile("SimpleTweaksRange.lua"))()
assert(loadfile("SimpleTweaksEvents.lua"))()
local events = widgets[1]
events:Fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
events:Fire("NAME_PLATE_UNIT_ADDED", "nameplate2")
local border, dot = firstFrame.regions[2], firstFrame.regions[3]
assert(dot.shown and dot.color[2] == 1 and #secondFrame.regions == 1)
assert(dot.point[2] == border and dot.mask and border.mask)
AssertAnchor(border, health, -12, 0, "CENTER", "LEFT")
assert(#widgets == 1 and firstFrame.boundsReads == 0)
aura.shown, decoration.shown, leftBorder.shown = true, true, true
events.scripts.OnUpdate(events, 0.2)
AssertAnchor(border, health, -12, 0, "CENTER", "LEFT")
assert(border.anchorChanges == 1 and firstFrame.boundsReads == 0)

local function SetPosition(value)
    SimpleTweaksDB.hunterRangeIndicatorPosition = value
    ST.SetNameplateIndicatorEnabled(true)
end

aura.shown, decoration.shown, leftBorder.shown = false, false, false
SetPosition("aboveName")
AssertAnchor(border, firstFrame, 30, 45.5)
local layout = widgets[2]
assert(layout.events.UNIT_AURA and layout.events.PLAYER_REGEN_DISABLED and layout.events.PLAYER_REGEN_ENABLED)
assert(layout.unitEvents.UNIT_AURA == "target" and layout.events.UNIT_NAME_UPDATE)
local count = rangeQueries
aura.shown = true
layout:Fire("UNIT_AURA", "nameplate2")
assert(#pending == 0, "unrelated nameplates must not trigger layout work")
layout:Fire("UNIT_AURA", "nameplate1")
layout:Fire("UNIT_NAME_UPDATE", "target")
assert(#pending == 1, "events in the same frame should coalesce")
FlushEvents()
AssertAnchor(border, firstFrame, 30, 62.5)
assert(rangeQueries == count, "layout events must leave the range checks alone")

decoration.shown = true
events.scripts.OnUpdate(events, 0.2)
AssertAnchor(border, firstFrame, 30, 75.5)
local changes = border.anchorChanges
events.scripts.OnUpdate(events, 0.2)
assert(border.anchorChanges == changes)
decoration.alpha = 0
events.scripts.OnUpdate(events, 0.2)
AssertAnchor(border, firstFrame, 30, 62.5)
aura.shown = false
layout:Fire("UNIT_AURA", "target")
FlushEvents()
AssertAnchor(border, firstFrame, 30, 45.5)
name.textWidth = 56
layout:Fire("UNIT_NAME_UPDATE", "nameplate1")
FlushEvents()
AssertAnchor(border, firstFrame, 40, 45.5)

local customName = NewWidget("FontString", firstFrame, 164, 130, 70, 10)
customName.text, customName.textWidth = "Custom name", 44
firstFrame.NameText, name.shown = customName, false
layout:Fire("UNIT_NAME_UPDATE", "target")
FlushEvents()
AssertAnchor(border, firstFrame, 99, 47.5)
name.shown, name.unreadable = true, true
layout:Fire("UNIT_NAME_UPDATE", "target")
FlushEvents()
AssertAnchor(border, firstFrame, 99, 47.5)
name.unreadable, customName.shown = false, false
layout:Fire("UNIT_NAME_UPDATE", "target")
FlushEvents()
AssertAnchor(border, firstFrame, 40, 45.5)

SetPosition("topLeft")
AssertAnchor(border, firstFrame, 16.5, 45.5)
leftBorder.shown = true
events.scripts.OnUpdate(events, 0.2)
AssertAnchor(border, firstFrame, 16.5, 60.5)
local scaledBuff = AddArt(auras, 218, 300, 30, 34)
scaledBuff.shown, scaledBuff.scale = true, 0.5
layout:Fire("PLAYER_REGEN_DISABLED")
FlushEvents()
AssertAnchor(border, firstFrame, 16.5, 74.5)
leftBorder.shown, scaledBuff.shown = false, false
events:Fire("PLAYER_REGEN_ENABLED")
layout:Fire("PLAYER_REGEN_ENABLED")
FlushEvents()
AssertAnchor(border, firstFrame, 16.5, 45.5)
health.rect = { 118, 112, 100, 30 }
firstFrame.rect = { 100, 100, 140, 70 }
layout:Fire("CVAR_UPDATE", "nameplateSize")
FlushEvents()
AssertAnchor(border, firstFrame, 22.5, 49.5)
health.rect = { 112, 112, 112, 12 }

-- A clipped custom nameplate tries open space below the preferred anchor.
firstFrame.rect, firstFrame.clips = { 100, 100, 150, 44 }, true
SetPosition("aboveName")
local clippedX, clippedY = border.point[4], border.point[5]
assert(border.shown and clippedX >= 4.5 and clippedX <= 145.5 and clippedY >= 4.5 and clippedY <= 39.5)

firstFrame.rect = { 100, 100, 150, 55 }
local wideArt = AddArt(firstFrame, 100, 100, 150, 40)
local narrowArt = AddArt(firstFrame, 120, 146, 20, 9)
wideArt.shown, narrowArt.shown = true, true
events.scripts.OnUpdate(events, 0.2)
AssertAnchor(border, firstFrame, 47.5, 47.5)
wideArt.shown, narrowArt.shown = false, false

firstFrame.rect = { 100, 100, 6, 6 }
events.scripts.OnUpdate(events, 0.2)
assert(not border.shown and not dot.shown)
firstFrame.rect, firstFrame.clips = { 100, 100, 150, 55 }, false
events.scripts.OnUpdate(events, 0.2)
AssertAnchor(border, firstFrame, 40, 45.5)

firstFrame.unreadable = true
SetPosition("aboveName")
AssertAnchor(border, health, 28, 33.5)
health.unreadable, name.justifyH = true, "RIGHT"
events.scripts.OnUpdate(events, 0.2)
AssertAnchor(border, name, 84, 17.5)
name.unreadable = true
events.scripts.OnUpdate(events, 0.2)
AssertAnchor(border, name, 0, 3, "BOTTOM", "TOP")
firstFrame.unreadable, health.unreadable, name.unreadable = false, false, false
name.justifyH = "LEFT"
events.scripts.OnUpdate(events, 0.2)
AssertAnchor(border, firstFrame, 40, 45.5)

melee = true
events.scripts.OnUpdate(events, 0.2)
assert(dot.color[1] == 1 and dot.color[2] == 0.65)
melee, ranged = false, false
events.scripts.OnUpdate(events, 0.2)
assert(dot.color[1] == 1 and dot.color[2] == 0)
melee, ranged = nil, false
events.scripts.OnUpdate(events, 0.2)
assert(not dot.shown)
melee, ranged = false, true

layout:Fire("UNIT_AURA", "target")
target = "nameplate2"
events:Fire("PLAYER_TARGET_CHANGED")
FlushEvents()
local secondBorder = secondFrame.regions[2]
assert(not border.shown)
AssertAnchor(secondBorder, secondFrame, 30, 45.5)
events:Fire("NAME_PLATE_UNIT_REMOVED", "nameplate2")
assert(not secondBorder.shown and not next(layout.events))

-- Blizzard reuses the same physical frame for a new unit token.
plates.nameplate3 = secondPlate
target = "nameplate3"
events:Fire("NAME_PLATE_UNIT_ADDED", target)
assert(#secondFrame.regions == 5 and not border.shown)
AssertAnchor(secondBorder, secondFrame, 30, 45.5)
SetPosition("invalid")
assert(ST.GetRangeIndicatorPosition() == "leftOfHealthBar" and not next(layout.events))
AssertAnchor(secondBorder, secondFrame.HealthBarsContainer.healthBar, -12, 0, "CENTER", "LEFT")
attackable = false
events:Fire("PLAYER_TARGET_CHANGED")
assert(not secondBorder.shown)
attackable, class = true, "DRUID"
events:Fire("PLAYER_TARGET_CHANGED")
assert(not secondBorder.shown)

print("Hunter range placement, nameplate geometry, target recycling, and combat events passed")
