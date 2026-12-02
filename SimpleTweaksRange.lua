-- Reichweitenpunkt für Jäger am feindlichen Ziel.
local ST = SimpleTweaks
local IsEnabled = ST.IsEnabled
local activeNameplateUnits = ST.activeNameplateUnits

local indicatorsByFrame = {}
local meleeRangeItems = { 8149, 136605, 63427 }
local INDICATOR_SIZE, GAP = 9, 3
local DEFAULT_POSITION = ST.DEFAULTS.hunterRangeIndicatorPosition
local currentTargetUnit, currentEntry

local function SetIndicatorColor(entry, color)
    local indicator = entry.indicator
    if color then
        if color == "orange" then
            indicator:SetColorTexture(1, 0.65, 0, 1)
        elseif color == "green" then
            indicator:SetColorTexture(0, 1, 0, 1)
        elseif color == "red" then
            indicator:SetColorTexture(1, 0, 0, 1)
        end
        entry.border:Show()
        indicator:Show()
    else
        entry.border:Hide()
        indicator:Hide()
    end
end

local function GetSpellRange(spellID, unit)
    if type(C_Spell) == "table" and type(C_Spell.IsSpellInRange) == "function" then
        local ok, inRange = pcall(C_Spell.IsSpellInRange, spellID, unit)
        if not ok then return nil end
        if inRange == true or inRange == 1 then return true end
        if inRange == false or inRange == 0 then return false end
        return nil
    end
    if type(IsSpellInRange) ~= "function" or type(GetSpellInfo) ~= "function" then return nil end
    local spellName = GetSpellInfo(spellID)
    if not spellName then return nil end
    local ok, inRange = pcall(IsSpellInRange, spellName, unit)
    if not ok then return nil end
    if inRange == 1 or inRange == true then return true end
    if inRange == 0 or inRange == false then return false end
    return nil
end

local function GetMeleeRange(unit)
    -- Raptor Strike has a 0–0/next-swing range entry in Forever, so its
    -- spell range check can report "in range" at any distance. A five-yard
    -- item check is the client-supported melee probe used by Forever addons.
    local isItemInRange = C_Item and C_Item.IsItemInRange or IsItemInRange
    if type(isItemInRange) ~= "function" then return nil end
    for _, itemID in ipairs(meleeRangeItems) do
        local ok, inRange = pcall(isItemInRange, itemID, unit)
        if ok then
            if inRange == true or inRange == 1 then return true end
            if inRange == false or inRange == 0 then return false end
        end
    end
    return nil
end

local function IsSecret(value)
    return issecretvalue and issecretvalue(value)
end

local function PlainNumber(value)
    return not IsSecret(value) and type(value) == "number"
end

local function CanRead(widget)
    local kind = type(widget)
    return (kind == "table" or kind == "userdata") and not IsSecret(widget)
        and not (widget.IsForbidden and widget:IsForbidden())
end

local function IsVisible(widget)
    if not CanRead(widget) then return false end
    local test = widget.IsVisible or widget.IsShown
    return not test or ST.PlainBoolean(test(widget)) ~= false
end

local function GetBounds(widget, units, isText)
    if not CanRead(widget) or not widget.GetRect then return nil end
    local ok, x, y, width, height = pcall(widget.GetRect, widget)
    if not ok or not PlainNumber(x) or not PlainNumber(y) or not PlainNumber(width) or not PlainNumber(height)
        or width <= 0 or height <= 0 then return nil end
    local scale = widget.GetEffectiveScale and widget:GetEffectiveScale() or units
    if not PlainNumber(scale) or scale <= 0 then return nil end

    -- Some name styles left-align the text inside a region spanning the full bar.
    if isText and widget.GetStringWidth then
        local textWidth = widget:GetStringWidth()
        if PlainNumber(textWidth) and textWidth > 0 and textWidth < width then
            local alignment = widget.GetJustifyH and widget:GetJustifyH()
            local unused = width - textWidth
            if alignment == "RIGHT" then x = x + unused
            elseif alignment ~= "LEFT" then x = x + unused / 2 end
            width = textWidth
        end
    end
    scale = scale / units
    return { left = x * scale, bottom = y * scale, right = (x + width) * scale, top = (y + height) * scale }
end

local function Intersect(a, b)
    if not a or not b then return a or b end
    return {
        left = math.max(a.left, b.left), bottom = math.max(a.bottom, b.bottom),
        right = math.min(a.right, b.right), top = math.min(a.top, b.top),
    }
end

local function HasDrawnContent(widget, kind)
    local readAlpha = widget.GetEffectiveAlpha or widget.GetAlpha
    local alpha = readAlpha and readAlpha(widget)
    if PlainNumber(alpha) and alpha <= 0 then return false end
    if kind == "Texture" or kind == "Line" or kind == "FontString" then
        if widget.GetDrawLayer and widget.GetParent then
            local parent = widget:GetParent()
            local layer = widget:GetDrawLayer()
            if CanRead(parent) and parent.IsDrawLayerEnabled and not parent:IsDrawLayerEnabled(layer) then return false end
        end
        if widget.GetVertexColor then
            local _, _, _, vertexAlpha = widget:GetVertexColor()
            if PlainNumber(vertexAlpha) and vertexAlpha <= 0 then return false end
        end
    end
    if kind == "FontString" then
        local value = widget:GetText()
        return IsSecret(value) or (value ~= nil and value ~= "")
    elseif kind == "Texture" then
        local texture = widget.GetTexture and widget:GetTexture()
        local atlas = widget.GetAtlas and widget:GetAtlas()
        return IsSecret(texture) or IsSecret(atlas) or (texture and texture ~= "") or (atlas and atlas ~= "")
    end
    return kind == "StatusBar" or kind == "Line" or kind == "Model" or kind == "PlayerModel"
        or (widget.GetBackdrop and widget:GetBackdrop() ~= nil)
end

local function GetVisibleBounds(widget, units)
    if IsVisible(widget) then
        local kind = widget.GetObjectType and widget:GetObjectType()
        if HasDrawnContent(widget, kind) then
            return units and GetBounds(widget, units, kind == "FontString"), true
        end
    end
end

local unitNameKeys = { "name", "Name", "NameText", "UnitName" }

local function FindNameWidget(unitFrame, units)
    local fallback
    for _, key in ipairs(unitNameKeys) do
        local widget = unitFrame[key]
        if CanRead(widget) and widget.GetRect then
            local bounds, drawn = GetVisibleBounds(widget, units)
            if bounds then return widget, bounds end
            if drawn and not fallback then fallback = widget end
        end
    end
    return fallback
end

local function AddObstacle(widget, entry, units, obstacles, clip)
    if widget == entry.border or widget == entry.indicator then return end
    local bounds = GetVisibleBounds(widget, units)
    bounds = bounds and Intersect(bounds, clip)
    if bounds and bounds.left < bounds.right and bounds.bottom < bounds.top then
        obstacles[#obstacles + 1] = bounds
    end
end

local function CollectObstacles(frame, entry, units, obstacles, clip)
    if not IsVisible(frame) then return end

    -- Empty layout containers do not draw, but their child icons and border textures do.
    AddObstacle(frame, entry, units, obstacles, clip)
    if frame.GetRegions then
        for _, region in ipairs({ frame:GetRegions() }) do
            AddObstacle(region, entry, units, obstacles, clip)
        end
    end
    if frame.DoesClipChildren and frame:DoesClipChildren() then
        clip = Intersect(clip, GetBounds(frame, units))
    end
    if frame.GetChildren then
        for _, child in ipairs({ frame:GetChildren() }) do
            CollectObstacles(child, entry, units, obstacles, clip)
        end
    end
end

local function ClearVerticalSpace(x, y, obstacles, padding, direction)
    while true do
        local nextY = y
        for _, bounds in ipairs(obstacles) do
            if x > bounds.left - padding and x < bounds.right + padding
                and y > bounds.bottom - padding and y < bounds.top + padding then
                if direction == 1 then nextY = math.max(nextY, bounds.top + padding)
                else nextY = math.min(nextY, bounds.bottom - padding) end
            end
        end
        if nextY == y then return y end
        y = nextY
    end
end

local function PickPosition(x, y, obstacles, limits)
    local radius = INDICATOR_SIZE / 2
    local padding = radius + GAP
    if not limits then return x, ClearVerticalSpace(x, y, obstacles, padding, 1) end

    local left, right = limits.left + radius, limits.right - radius
    local bottom, top = limits.bottom + radius, limits.top - radius
    if left > right or bottom > top then return nil end
    local preferredX = math.max(left, math.min(right, x))
    local preferredY = math.max(bottom, y)
    local preferredColumnY = ClearVerticalSpace(preferredX, preferredY, obstacles, padding, 1)
    if preferredColumnY <= top then return preferredX, preferredColumnY end

    -- At an edge, find the nearest free space above or below the preferred height.
    local bestX, bestY, bestDistance
    local function Consider(candidateX, candidateY)
        if candidateY < bottom or candidateY > top then return end
        local distance = (candidateX - x) ^ 2 + (candidateY - y) ^ 2
        if not bestDistance or distance < bestDistance or (distance == bestDistance
            and (candidateX < bestX or (candidateX == bestX and candidateY > bestY))) then
            bestX, bestY, bestDistance = candidateX, candidateY, distance
        end
    end
    local startY = math.min(preferredY, top)
    local function TryColumn(candidateX)
        if candidateX < left or candidateX > right then return end
        Consider(candidateX, ClearVerticalSpace(candidateX, startY, obstacles, padding, 1))
        Consider(candidateX, ClearVerticalSpace(candidateX, startY, obstacles, padding, -1))
    end
    TryColumn(preferredX)
    TryColumn(left)
    TryColumn(right)
    for _, bounds in ipairs(obstacles) do
        TryColumn(bounds.left - padding)
        TryColumn(bounds.right + padding)
    end
    return bestX, bestY
end

local function FindDynamicPosition(entry, position)
    local unitFrame = entry.unitFrame
    local units = unitFrame.GetEffectiveScale and unitFrame:GetEffectiveScale() or 1
    if not PlainNumber(units) or units <= 0 then units = nil end
    local nameWidget, name = FindNameWidget(unitFrame, units)
    if not units then return false, nameWidget end
    local health = IsVisible(entry.healthBar) and GetBounds(entry.healthBar, units)
    local anchor, relative = GetBounds(unitFrame, units), unitFrame
    if not anchor and health then anchor, relative = health, entry.healthBar end
    if not anchor and name then anchor, relative = GetBounds(nameWidget, units), nameWidget end
    if not anchor then return false, nameWidget end
    local baseline = name or health or anchor
    local radius = INDICATOR_SIZE / 2
    local x, y = (baseline.left + baseline.right) / 2, baseline.top
    if position == "topLeft" then
        local corner = health or name or anchor
        x, y = corner.left + radius, math.max(y, corner.top)
    end

    local limits = GetBounds(UIParent, units)
    local scanRoot = unitFrame
    local parent = unitFrame
    while CanRead(parent) do
        if parent == entry.plate then scanRoot = parent end
        if parent.DoesClipChildren and parent:DoesClipChildren() then
            limits = Intersect(limits, GetBounds(parent, units))
        end
        parent = parent.GetParent and parent:GetParent()
    end
    local obstacles = {}
    CollectObstacles(scanRoot, entry, units, obstacles, limits)
    local placedX, placedY = PickPosition(x, y + GAP + radius, obstacles, limits)
    if not placedX then return true end
    return true, relative, placedX - anchor.left, placedY - anchor.bottom
end

local function AnchorIndicator(entry, point, relative, relativePoint, x, y)
    if entry.point == point and entry.relative == relative and entry.relativePoint == relativePoint
        and math.abs(entry.x - x) < 0.05 and math.abs(entry.y - y) < 0.05 then return end
    entry.border:ClearAllPoints()
    entry.border:SetPoint(point, relative, relativePoint, x, y)
    entry.point, entry.relative, entry.relativePoint, entry.x, entry.y = point, relative, relativePoint, x, y
end

local function PlaceIndicator(entry, position)
    if position == DEFAULT_POSITION then
        if not CanRead(entry.healthBar) then return false end
        AnchorIndicator(entry, "CENTER", entry.healthBar, "LEFT", -12, 0)
        return true
    end
    local measured, relative, x, y = FindDynamicPosition(entry, position)
    if measured then
        if not x then return false end
        AnchorIndicator(entry, "CENTER", relative, "BOTTOMLEFT", x, y)
    elseif position == "topLeft" then
        relative = CanRead(entry.healthBar) and entry.healthBar or entry.unitFrame
        AnchorIndicator(entry, "BOTTOMLEFT", relative, "TOPLEFT", 0, GAP)
    else
        relative = relative or (CanRead(entry.healthBar) and entry.healthBar or entry.unitFrame)
        AnchorIndicator(entry, "BOTTOM", relative, "TOP", 0, GAP)
    end
    return true
end

local function RefreshIndicator(entry)
    if entry.rangeColor and PlaceIndicator(entry, ST.GetRangeIndicatorPosition()) then
        SetIndicatorColor(entry, entry.rangeColor)
    else
        SetIndicatorColor(entry, nil)
    end
end

local layoutEventFrame
local watchingLayout, layoutQueued = false, false
local layoutEvents = {
    "RAID_TARGET_UPDATE", "CVAR_UPDATE", "DISPLAY_SIZE_CHANGED",
    "UI_SCALE_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
}
local layoutUnitEvents = { "UNIT_AURA", "UNIT_NAME_UPDATE" }

local function RefreshLayoutAfterEvent()
    layoutQueued = false
    if watchingLayout and currentEntry and currentTargetUnit and UnitIsUnit(currentTargetUnit, "target") then
        RefreshIndicator(currentEntry)
    end
end

local function WatchLayout(enabled)
    if enabled == watchingLayout then return end
    watchingLayout = enabled
    if not enabled then
        layoutEventFrame:UnregisterAllEvents()
        return
    end
    if not layoutEventFrame then
        layoutEventFrame = CreateFrame("Frame")
        layoutEventFrame:SetScript("OnEvent", function(_, event, unitOrCVar)
            if (event == "UNIT_AURA" or event == "UNIT_NAME_UPDATE")
                and not (unitOrCVar == currentTargetUnit or unitOrCVar == "target") then return end
            if event == "CVAR_UPDATE"
                and not (type(unitOrCVar) == "string" and unitOrCVar:lower():find("^nameplate")) then return end
            if layoutQueued then return end
            layoutQueued = true
            if C_Timer and C_Timer.After then C_Timer.After(0, RefreshLayoutAfterEvent)
            else RefreshLayoutAfterEvent() end
        end)
    end
    for _, event in ipairs(layoutEvents) do pcall(layoutEventFrame.RegisterEvent, layoutEventFrame, event) end
    for _, event in ipairs(layoutUnitEvents) do
        if not layoutEventFrame.RegisterUnitEvent or not pcall(layoutEventFrame.RegisterUnitEvent, layoutEventFrame, event, "target") then
            pcall(layoutEventFrame.RegisterEvent, layoutEventFrame, event)
        end
    end
end

local function HideCurrentIndicator()
    if currentEntry then
        currentEntry.rangeColor = nil
        SetIndicatorColor(currentEntry, nil)
        currentEntry = nil
    end
end

local function EnsureNameplateIndicator(unit)
    local plate = ST.NamePlateFor(unit)
    if not CanRead(plate) then return nil end
    local unitFrame = plate.UnitFrame or plate.unitFrame
    if not CanRead(unitFrame) or type(unitFrame.CreateTexture) ~= "function" then return nil end
    local healthBarContainer = unitFrame.HealthBarsContainer
    local healthBar = (CanRead(healthBarContainer) and healthBarContainer.healthBar) or unitFrame.healthBar or unitFrame.HealthBar
    if not CanRead(healthBar) and ST.GetRangeIndicatorPosition() == DEFAULT_POSITION then return nil end

    local entry = indicatorsByFrame[unitFrame]
    if not entry then
        local border = unitFrame:CreateTexture(nil, "OVERLAY", nil, 1)
        border:SetTexture("Interface\\Buttons\\WHITE8X8")
        border:SetColorTexture(0, 0, 0, 1)
        border:SetSize(INDICATOR_SIZE, INDICATOR_SIZE)
        local indicator = unitFrame:CreateTexture(nil, "OVERLAY", nil, 2)
        indicator:SetTexture("Interface\\Buttons\\WHITE8X8")
        indicator:SetSize(7, 7)
        if type(unitFrame.CreateMaskTexture) == "function" then
            local mask = unitFrame:CreateMaskTexture(nil, "OVERLAY")
            mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            mask:SetAllPoints(indicator)
            indicator:AddMaskTexture(mask)
            local borderMask = unitFrame:CreateMaskTexture(nil, "OVERLAY")
            borderMask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            borderMask:SetAllPoints(border)
            border:AddMaskTexture(borderMask)
        end
        indicator:SetPoint("CENTER", border, "CENTER", 0, 0)
        entry = { indicator = indicator, border = border, unitFrame = unitFrame }
        indicatorsByFrame[unitFrame] = entry
    end
    entry.plate, entry.healthBar = plate, healthBar
    return entry
end

local function UpdateNameplateIndicator(unit)
    local entry = EnsureNameplateIndicator(unit)
    if currentEntry ~= entry then
        HideCurrentIndicator()
        currentEntry = entry
    end
    if not entry then return end

    -- Auto Shot (spell 75) is the relevant Hunter ranged band in Forever
    -- (8–35 yd). Raptor Strike is unsuitable as a melee probe: its 0–0
    -- next-swing range can read as in range at any distance. Unknown results
    -- stay hidden instead of implying a wrong distance.
    local meleeRange = GetMeleeRange(unit)
    local rangedRange = GetSpellRange(75, unit)
    if meleeRange == true then
        entry.rangeColor = "orange"
    elseif rangedRange == true then
        entry.rangeColor = "green"
    elseif rangedRange == false and meleeRange == false then
        entry.rangeColor = "red"
    else
        entry.rangeColor = nil
    end
    -- The existing range refresh also detects custom layouts that emit no events.
    RefreshIndicator(entry)
end

local function SetNameplateIndicatorEnabled(enabled)
    local targetUnit
    if enabled and IsEnabled("hunterRangeIndicator") and type(UnitClass) == "function" and type(UnitCanAttack) == "function" then
        local _, class = UnitClass("player")
        -- Find the target token without querying range for other visible units.
        if class == "HUNTER" and UnitExists("target") and UnitCanAttack("player", "target") then
            for unit in pairs(activeNameplateUnits) do
                if UnitIsUnit(unit, "target") then
                    targetUnit = unit
                    break
                end
            end
        end
    end

    if currentTargetUnit ~= targetUnit then
        HideCurrentIndicator()
        currentTargetUnit = targetUnit
    end
    if targetUnit and UnitCanAttack("player", targetUnit) then
        UpdateNameplateIndicator(targetUnit)
    else
        HideCurrentIndicator()
    end
    WatchLayout(currentEntry ~= nil and ST.GetRangeIndicatorPosition() ~= DEFAULT_POSITION)
end

ST.SetNameplateIndicatorEnabled = SetNameplateIndicatorEnabled

function ST.ClearRangeIndicator(unit)
    if currentTargetUnit == unit then
        HideCurrentIndicator()
        currentTargetUnit = nil
        WatchLayout(false)
    end
end
