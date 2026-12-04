-- Emote-Rad: drei feste Räder und eine optionale Favoritenliste. Die gebundene Taste öffnet das Rad am Cursor.
local ST = SimpleTweaks

local SLOT_COUNT = 12
local RADIUS = 61
local SLOT_SIZE = 26
local HUB_SIZE = 46
local WHEEL_SIZE = 226
local HUB_PICK_RADIUS = 28
local OUTER_PICK_RADIUS = 106
local HUB_PICK_RADIUS_SQ = HUB_PICK_RADIUS * HUB_PICK_RADIUS
local OUTER_PICK_RADIUS_SQ = OUTER_PICK_RADIUS * OUTER_PICK_RADIUS
local SLOT_STEP = (2 * math.pi) / SLOT_COUNT
local UNSET = {}
local ARROW_Y = 108
local RING_ATLAS = "UI-HUD-Minimap-Frame-Cycle"
local GOLD_R, GOLD_G, GOLD_B = 0.82, 0.50, 0.22
local LINE_R, LINE_G, LINE_B = 0.55, 0.36, 0.16
local ICON_R, ICON_G, ICON_B = 0.96, 0.90, 0.78

local function WheelMedia(name)
    return "Interface\\AddOns\\" .. ST.addonName .. "\\Media\\Wheel\\" .. name .. ".tga"
end

local LIST_ROW = 22
local LIST_WIDTH = 210
local LIST_EDGE = 10
local LIST_BORDER_EDGE = 12
local LIST_TOP = 18 + LIST_EDGE
local LIST_MIN_BACKDROP_HEIGHT = math.max(LIST_TOP + LIST_EDGE, LIST_BORDER_EDGE * 2 + 2)
local LIST_MIN_PANEL_HEIGHT = 120
local LIST_NINESLICE_MARGIN = 4
local LIST_CAPACITY = 20
local LIST_HEIGHT = LIST_TOP + SLOT_COUNT * LIST_ROW + LIST_EDGE

local trigger
local wheel
local list
local listRows
local slices
local arrows
local hub
local wedge
local page = 1
local holding = false
local L = ST.GetUIString

local function Enabled()
    return SimpleTweaksDB and SimpleTweaksDB.emoteWheel and true or false
end

function ST.StepEmoteWheel(current, delta, count)
    count = tonumber(count)
    if count ~= 1 and count ~= 2 and count ~= 3 and count ~= 4 then
        count = ST.NormalizeEmoteWheelCount(count)
    end
    count = math.floor(count)
    current = math.floor(tonumber(current) or 1)
    if current < 1 or current > count then
        current = 1
    end
    if count == 1 or type(delta) ~= "number" or delta == 0 then
        return current
    end
    -- Positive values match the client mouse wheel: rolling up selects the previous wheel.
    current = current + (delta > 0 and -1 or 1)
    if current < 1 then
        current = count
    elseif current > count then
        current = 1
    end
    return current
end

function ST.PerformEmote(token)
    if type(token) ~= "string" or token == "" or type(DoEmote) ~= "function" then
        return false
    end
    local ok, result = pcall(DoEmote, token)
    return ok and result ~= false
end

function ST.GetEmoteWheelPage()
    return page
end

local function ListRowAtCursor()
    if not list or not list:IsShown() or type(GetCursorPosition) ~= "function" then
        return nil
    end
    local centerX, centerY = list:GetCenter()
    if not centerX then
        return nil
    end
    local scale = list:GetEffectiveScale()
    if not scale or scale == 0 then
        scale = 1
    end
    local cursorX, cursorY = GetCursorPosition()
    local x = cursorX / scale
    local y = cursorY / scale
    local width, height = list:GetWidth(), list:GetHeight()
    local left = centerX - width / 2
    local top = centerY + height / 2
    if x < left or x > left + width then
        return nil
    end
    local fromTop = top - y
    local slots = list.shownSlots
    if fromTop < LIST_TOP or type(slots) ~= "table" then
        return nil
    end
    local index = math.floor((fromTop - LIST_TOP) / LIST_ROW) + 1
    return slots[index]
end

local function WheelSlotAtCursor()
    if not wheel or not wheel:IsShown() or type(GetCursorPosition) ~= "function" then
        return nil
    end
    local centerX, centerY = wheel:GetCenter()
    if not centerX then
        return nil
    end
    local scale = wheel:GetEffectiveScale()
    if not scale or scale == 0 then
        scale = 1
    end
    local cursorX, cursorY = GetCursorPosition()
    local dx = cursorX / scale - centerX
    local dy = cursorY / scale - centerY
    local distanceSq = dx * dx + dy * dy
    if distanceSq < HUB_PICK_RADIUS_SQ or distanceSq > OUTER_PICK_RADIUS_SQ then
        return nil
    end
    local raw = (math.pi / 2 - math.atan2(dy, dx)) / SLOT_STEP
    return math.floor(raw) % SLOT_COUNT + 1
end

function ST.EmoteSlotAtCursor()
    if ST.GetEmoteWheelStyle() == "list" then
        return ListRowAtCursor()
    end
    return WheelSlotAtCursor()
end

local function PageCount()
    local count = ST.GetEmoteWheelCount()
    if ST.EmoteWheelFavoritesEnabled() then
        return count + 1
    end
    return count
end

local function ClampPage()
    local count = PageCount()
    if page < 1 then
        page = 1
    elseif page > count then
        page = count
    end
    return count
end

local function ActiveWheel()
    return ST.EmotePageWheel(page)
end

local function TriggerOffset()
    local defaults = ST.DEFAULTS
    local savedX = SimpleTweaksDB and tonumber(SimpleTweaksDB.emoteWheelX)
    local savedY = SimpleTweaksDB and tonumber(SimpleTweaksDB.emoteWheelY)
    return savedX or defaults.emoteWheelX, savedY or defaults.emoteWheelY
end

local function HideOwnedTooltip(owner)
    if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(owner) then
        GameTooltip:Hide()
    end
end

local function SetRing(texture)
    if texture.SetAtlas then
        texture:SetAtlas(RING_ATLAS)
    else
        texture:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    end
end

local function SetIcon(texture, path)
    if type(path) ~= "string" or path == "" then
        texture:Hide()
        return
    end
    texture:Show()
    if texture:SetTexture(path) == false then
        texture:Hide()
    end
end

local function CurrentEmote(slot)
    local token = ST.EmoteWheelTokens(ActiveWheel())[slot]
    return token and ST.EmoteByToken(token)
end

local function ShowCommand()
    return not (SimpleTweaksDB and SimpleTweaksDB.emoteWheelNamesOnly)
end

local function EmoteCommand(emote)
    return "/" .. emote.token:lower()
end

local function ShowSliceTooltip(button)
    local emote = CurrentEmote(button.slot)
    if not emote then
        return
    end
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:SetText(ST.EmoteListLabel(ActiveWheel(), emote))
    if ShowCommand() then
        GameTooltip:AddLine(EmoteCommand(emote), 1, 0.82, 0)
    end
    GameTooltip:Show()
end

local function ShowTriggerTooltip(button)
    if SimpleTweaksDB and SimpleTweaksDB.emoteWheelHideButtonTooltip then
        HideOwnedTooltip(button)
        return
    end
    GameTooltip:SetOwner(button, "ANCHOR_LEFT")
    GameTooltip:SetText(L("emoteWheel.triggerTitle"))
    GameTooltip:AddLine(L("emoteWheel.open"), 1, 1, 1)
    GameTooltip:AddLine(L("emoteWheel.scroll"), 1, 1, 1)
    GameTooltip:AddLine(L("emoteWheel.drag"), 1, 1, 1)
    GameTooltip:AddLine(L("emoteWheel.current"):format(ST.EmoteWheelName(ActiveWheel())), 0.9, 0.8, 0.5)
    GameTooltip:AddLine(L("emoteWheel.hold"), 0.8, 0.8, 0.8)
    GameTooltip:Show()
end

local RefreshHub

local function OnWheel(_, delta)
    ST.CycleEmoteWheel(delta)
end

local function EnableWheelInput(frame)
    frame:EnableMouseWheel(true)
    frame:SetScript("OnMouseWheel", OnWheel)
end

RefreshHub = function()
    if not hub then
        return
    end
    local count = ClampPage()
    if wheel and wheel.title then
        wheel.title:SetText(ST.EmoteWheelName(ActiveWheel()))
    end
    if hub.numberText then
        hub.numberText:SetText(tostring(page))
    end
    local showArrows = count > 1
    if arrows then
        arrows[1]:SetShown(showArrows)
        arrows[2]:SetShown(showArrows)
    end
end

local highlightedSlot = UNSET

local function PaintSlice(slice, slot, index)
    if not slice.icon then
        return
    end
    if slot == index then
        slice.icon:SetVertexColor(1, 0.82, 0.48)
        slice.icon:SetAlpha(1)
    else
        slice.icon:SetVertexColor(ICON_R, ICON_G, ICON_B)
        slice.icon:SetAlpha(slot and 0.42 or 1)
    end
end

local function ApplyHighlight(slot)
    if not slices or slot == highlightedSlot then
        return
    end
    local previous = highlightedSlot
    highlightedSlot = slot
    if type(previous) == "number" and type(slot) == "number" then
        if slices[previous] then
            PaintSlice(slices[previous], slot, previous)
        end
        if slot ~= previous and slices[slot] then
            PaintSlice(slices[slot], slot, slot)
        end
    else
        for index, slice in ipairs(slices) do
            PaintSlice(slice, slot, index)
        end
    end
    if wedge then
        wedge:SetShown(slot and true or false)
        if slot and wedge.SetRotation then
            wedge:SetRotation(ST.EmoteSlotAngle(slot) - math.pi / 2)
        end
    end
end

local function RefreshWheel()
    if not wheel then
        return
    end
    ClampPage()
    for index, slice in ipairs(slices) do
        local emote = CurrentEmote(index)
        if emote then
            SetIcon(slice.icon, emote.icon)
            slice:Show()
        else
            slice:Hide()
        end
    end
    RefreshHub()
    highlightedSlot = UNSET
    ApplyHighlight(WheelSlotAtCursor())
    if trigger and GameTooltip:IsOwned(trigger) then
        ShowTriggerTooltip(trigger)
    end
end

local function PlaceTrigger()
    if not trigger then
        return
    end
    local x, y = TriggerOffset()
    trigger:ClearAllPoints()
    trigger:SetPoint("CENTER", UIParent, "CENTER", x, y)
end

local function StopTriggerDrag(button)
    button:SetScript("OnUpdate", nil)
end

local function StartTriggerDrag(button)
    local centerX, centerY = button:GetCenter()
    if not centerX or type(GetCursorPosition) ~= "function" then
        return
    end
    HideOwnedTooltip(button)
    local cursorX, cursorY = GetCursorPosition()
    local scale = button:GetEffectiveScale()
    local offsetX = centerX * scale - cursorX
    local offsetY = centerY * scale - cursorY
    local parentScale = UIParent:GetEffectiveScale()
    if not parentScale or parentScale == 0 then
        parentScale = 1
    end
    local originX, originY = UIParent:GetCenter()
    button:SetScript("OnUpdate", function(self)
        local x, y = GetCursorPosition()
        local nextX = (x + offsetX) / parentScale - originX
        local nextY = (y + offsetY) / parentScale - originY
        SimpleTweaksDB.emoteWheelX = nextX
        SimpleTweaksDB.emoteWheelY = nextY
        self:ClearAllPoints()
        self:SetPoint("CENTER", UIParent, "CENTER", nextX, nextY)
    end)
end

local function UseSlot(slot)
    local emote = CurrentEmote(slot)
    if emote then
        ST.PerformEmote(emote.token)
    end
    ST.CloseEmoteWheel()
end

local function CreateSlice(parent, index)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(SLOT_SIZE, SLOT_SIZE)
    button.slot = index
    local angle = ST.EmoteSlotAngle(index)
    button:SetPoint("CENTER", parent, "CENTER", math.cos(angle) * RADIUS, math.sin(angle) * RADIUS)

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints(button)
    button.icon = icon
    button:RegisterForClicks("LeftButtonUp")
    button:SetScript("OnClick", function(self) UseSlot(self.slot) end)
    button:SetScript("OnEnter", ShowSliceTooltip)
    button:SetScript("OnLeave", function(self)
        HideOwnedTooltip(self)
        RefreshHub()
    end)
    EnableWheelInput(button)
    return button
end

local function CreateArrow(parent, delta, x, y)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(18, 18)
    button:SetPoint("CENTER", parent, "CENTER", x, y or 0)
    button.wheelDelta = delta
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints(button)
    icon:SetTexture(WheelMedia("chevron"))
    icon:SetVertexColor(LINE_R, LINE_G, LINE_B)
    if delta > 0 and icon.SetRotation then
        icon:SetRotation(math.pi)
    end
    button:RegisterForClicks("LeftButtonUp")
    button:SetScript("OnClick", function(self) ST.CycleEmoteWheel(self.wheelDelta) end)
    EnableWheelInput(button)
    return button
end

local function CreateHub(parent)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(HUB_SIZE, HUB_SIZE)
    button:SetPoint("CENTER")
    button:RegisterForClicks("LeftButtonUp")
    button:SetScript("OnClick", ST.CloseEmoteWheel)
    EnableWheelInput(button)

    local function HubLayer(name, layer, blend, r, g, b, alpha)
        local texture = button:CreateTexture(nil, layer)
        texture:SetAllPoints(button)
        texture:SetTexture(WheelMedia(name))
        if blend and texture.SetBlendMode then
            texture:SetBlendMode(blend)
        end
        texture:SetVertexColor(r, g, b)
        if alpha then
            texture:SetAlpha(alpha)
        end
    end
    HubLayer("hub_shadow", "BACKGROUND", "BLEND", 0, 0, 0, 0.65)
    HubLayer("hub_inner", "BACKGROUND", "BLEND", 0.05, 0.035, 0.025, 1)
    HubLayer("hub_ring", "BORDER", "BLEND", GOLD_R, GOLD_G, GOLD_B, 1)
    HubLayer("hub_ring_spec", "OVERLAY", "ADD", 0.85, 0.52, 0.22, 0.35)

    local numberText = button:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    numberText:SetPoint("CENTER")
    numberText:SetJustifyH("CENTER")
    button.numberText = numberText
    return button
end

local function CreateWheel()
    local frame = CreateFrame("Frame", "SimpleTweaksEmoteWheel", UIParent)
    frame:SetSize(WHEEL_SIZE, WHEEL_SIZE)
    frame:SetFrameStrata("HIGH")
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    if frame.SetMouseClickEnabled then
        frame:SetMouseClickEnabled(false)
    end
    if frame.SetMouseMotionEnabled then
        frame:SetMouseMotionEnabled(true)
    end
    EnableWheelInput(frame)
    local lastWheelX, lastWheelY
    local function TrackWheelCursor()
        if type(GetCursorPosition) == "function" then
            local x, y = GetCursorPosition()
            if x == lastWheelX and y == lastWheelY then
                return
            end
            lastWheelX, lastWheelY = x, y
        end
        ApplyHighlight(WheelSlotAtCursor())
    end
    frame:SetScript("OnShow", function(self)
        lastWheelX, lastWheelY = nil, nil
        self:SetScript("OnUpdate", TrackWheelCursor)
    end)
    frame:SetScript("OnHide", function(self)
        self:SetScript("OnUpdate", nil)
        lastWheelX, lastWheelY = nil, nil
        highlightedSlot = UNSET
        holding = false
        for _, slice in ipairs(slices) do
            HideOwnedTooltip(slice)
        end
    end)

    local function WheelLayer(name, layer, blend, r, g, b, alpha, pad, yOffset)
        local texture = frame:CreateTexture(nil, layer)
        pad = pad or 0
        yOffset = yOffset or 0
        texture:SetPoint("TOPLEFT", frame, "TOPLEFT", -pad, pad + yOffset)
        texture:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", pad, -pad + yOffset)
        texture:SetTexture(WheelMedia(name))
        if blend and texture.SetBlendMode then
            texture:SetBlendMode(blend)
        end
        texture:SetVertexColor(r, g, b)
        if alpha then
            texture:SetAlpha(alpha)
        end
        return texture
    end
    WheelLayer("wheel_shadow", "BACKGROUND", "BLEND", 0, 0, 0, 0.55, 14, -8)
    WheelLayer("wheel_disc", "BACKGROUND", "BLEND", 0.07, 0.05, 0.035, 1)
    WheelLayer("wheel_shade", "BACKGROUND", "BLEND", 1, 1, 1, 0.9)
    WheelLayer("wheel_lines", "BORDER", "BLEND", LINE_R, LINE_G, LINE_B, 1)
    WheelLayer("wheel_rim", "BORDER", "BLEND", GOLD_R, GOLD_G, GOLD_B, 1)
    WheelLayer("wheel_rim_spec", "ARTWORK", "ADD", 0.75, 0.46, 0.18, 0.28)
    WheelLayer("wheel_sheen", "ARTWORK", "ADD", 0.62, 0.40, 0.18, 0.12)
    WheelLayer("wheel_glow", "ARTWORK", "ADD", GOLD_R, GOLD_G, GOLD_B, 0.08)
    WheelLayer("wheel_flare", "OVERLAY", "ADD", 0.72, 0.42, 0.16, 0.35)
    wedge = WheelLayer("wheel_wedge", "ARTWORK", "ADD", 0.78, 0.46, 0.18, 0.4)
    wedge:Hide()

    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("BOTTOM", frame, "TOP", 0, 8)
    title:SetJustifyH("CENTER")
    title:SetWidth(200)
    if title.SetWordWrap then
        title:SetWordWrap(false)
    end
    frame.title = title

    slices = {}
    for index = 1, SLOT_COUNT do
        local slice = CreateSlice(frame, index)
        slice:SetFrameLevel(frame:GetFrameLevel() + 2)
        slices[index] = slice
    end
    hub = CreateHub(frame)
    hub:SetFrameLevel(frame:GetFrameLevel() + 3)
    arrows = {
        CreateArrow(frame, 1, 0, ARROW_Y),
        CreateArrow(frame, -1, 0, -ARROW_Y),
    }
    arrows[1]:SetFrameLevel(frame:GetFrameLevel() + 4)
    arrows[2]:SetFrameLevel(frame:GetFrameLevel() + 4)
    frame.hub = hub
    frame.slices = slices
    frame:Hide()
    if ST.UI and ST.UI.RegisterEscapeClose then
        ST.UI.RegisterEscapeClose(frame)
    end
    return frame
end

local function CreateTrigger()
    local button = CreateFrame("Button", "SimpleTweaksEmoteWheelButton", UIParent)
    button:SetSize(32, 32)
    button:SetFrameStrata("MEDIUM")
    button:SetClampedToScreen(true)
    button:EnableMouse(true)
    EnableWheelInput(button)
    button:RegisterForClicks("LeftButtonUp")
    button:RegisterForDrag("RightButton")

    local ring = button:CreateTexture(nil, "OVERLAY")
    ring:SetAllPoints(button)
    SetRing(ring)

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER")
    SetIcon(icon, "Interface\\Icons\\INV_Misc_Note_01")
    if button.CreateMaskTexture and icon.AddMaskTexture then
        local mask = button:CreateMaskTexture()
        mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMP", "CLAMP")
        mask:SetAllPoints(icon)
        icon:AddMaskTexture(mask)
    end
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", "ADD")

    button:SetScript("OnClick", function(self)
        StopTriggerDrag(self)
        HideOwnedTooltip(self)
        ST.ToggleEmoteWheel()
    end)
    button:SetScript("OnDragStart", StartTriggerDrag)
    button:SetScript("OnDragStop", StopTriggerDrag)
    button:SetScript("OnHide", function(self)
        StopTriggerDrag(self)
        HideOwnedTooltip(self)
        ST.CloseEmoteWheel()
    end)
    button:SetScript("OnEnter", ShowTriggerTooltip)
    button:SetScript("OnLeave", function(self) HideOwnedTooltip(self) end)
    return button
end

local function EnsureTrigger()
    trigger = trigger or CreateTrigger()
    return trigger
end

local function EnsureWheel()
    wheel = wheel or CreateWheel()
    wheel:ClearAllPoints()
    wheel:SetPoint("CENTER", EnsureTrigger(), "CENTER", 0, 0)
    return wheel
end

local function PlaceAtCursor(frame)
    if not frame or type(GetCursorPosition) ~= "function" then
        return
    end
    local scale = UIParent:GetEffectiveScale()
    if not scale or scale == 0 then
        scale = 1
    end
    local originX, originY = UIParent:GetCenter()
    local cursorX, cursorY = GetCursorPosition()
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", cursorX / scale - originX, cursorY / scale - originY)
end

local outsideClick

local function HideOutsideClick()
    if outsideClick then
        outsideClick:Hide()
    end
end

local function ShowOutsideClick(frame)
    if not outsideClick then
        outsideClick = CreateFrame("Button", "SimpleTweaksEmoteListDismiss", UIParent)
        outsideClick:SetAllPoints(UIParent)
        outsideClick:SetFrameStrata("HIGH")
        outsideClick:EnableMouse(true)
        if outsideClick.RegisterForClicks then
            outsideClick:RegisterForClicks("AnyUp")
        end
        outsideClick:SetScript("OnClick", function()
            ST.CloseEmoteWheel()
        end)
    end
    outsideClick:SetFrameLevel(1)
    outsideClick:Show()
    if frame and frame.SetFrameLevel then
        frame:SetFrameLevel(outsideClick:GetFrameLevel() + 10)
    end
end

local function SetListTitle(text)
    if list.SetTitle then
        ST.UI.SetPanelTitle(list, text, true)
        return
    end
    if not list.title then
        list.title = list:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        list.title:SetPoint("TOP", list, "TOP", 0, -12)
        list.title:SetJustifyH("CENTER")
        list.title:SetWidth(LIST_WIDTH - 36)
        if list.title.SetWordWrap then
            list.title:SetWordWrap(false)
        end
        if list.title.SetTextColor then
            list.title:SetTextColor(1, 0.82, 0.15)
        end
    end
    list.title:SetText(text)
end

local function SafeGetPoint(region, index)
    if not region or not region.GetPoint then
        return nil
    end
    if region.GetNumPoints and region:GetNumPoints() < index then
        return nil
    end
    local ok, point, relativeTo, relativePoint, x, y = pcall(region.GetPoint, region, index)
    if not ok then
        return nil
    end
    return point, relativeTo, relativePoint, x, y
end

local function CornerReach(corner, isTop)
    if not corner or not corner.GetHeight then
        return 0
    end
    local size = corner:GetHeight() or 0
    if size <= 0 then
        return 0
    end
    local yOffset = 0
    local point, _, _, _, y = SafeGetPoint(corner, 1)
    if type(y) == "number" and type(point) == "string" then
        if isTop and point:find("TOP", 1, true) then
            yOffset = y
        elseif not isTop and point:find("BOTTOM", 1, true) then
            yOffset = y
        end
    end
    if isTop then
        return math.max(0, size - yOffset)
    end
    return math.max(0, size + yOffset)
end

local function VerticalAnchorInset(region)
    if not region or not region.GetPoint then
        return 0
    end
    local count = region.GetNumPoints and region:GetNumPoints() or 2
    local topPad, bottomPad = 0, 0
    for index = 1, count do
        local point, _, _, _, y = SafeGetPoint(region, index)
        if not point then
            break
        end
        if type(y) == "number" then
            if point:find("TOP", 1, true) then
                topPad = math.max(topPad, -y)
            elseif point:find("BOTTOM", 1, true) then
                bottomPad = math.max(bottomPad, y)
            end
        end
    end
    return topPad + bottomPad
end

local function NineSliceMinHeight(frame)
    local ns = frame and frame.NineSlice
    if not ns then
        return 0
    end
    local topReach = math.max(
        CornerReach(ns.TopLeftCorner, true),
        CornerReach(ns.TopRightCorner, true)
    )
    local bottomReach = math.max(
        CornerReach(ns.BottomLeftCorner, false),
        CornerReach(ns.BottomRightCorner, false)
    )
    if topReach <= 0 or bottomReach <= 0 then
        return 0
    end
    topReach = math.max(topReach, LIST_TOP)
    local edgeGap = math.max(
        VerticalAnchorInset(ns.LeftEdge),
        VerticalAnchorInset(ns.RightEdge)
    )
    local nsInset = VerticalAnchorInset(ns)
    return math.ceil(topReach + bottomReach + edgeGap + nsInset) + LIST_NINESLICE_MARGIN
end

local function ListMinHeight(frame)
    if frame and frame.nativePanel then
        local cached = frame.minNineSliceHeight
        if not cached then
            local measured = NineSliceMinHeight(frame)
            if measured > 0 then
                frame.minNineSliceHeight = measured
                cached = measured
            end
        end
        return math.max(LIST_TOP + LIST_EDGE, cached or LIST_MIN_PANEL_HEIGHT)
    end
    return LIST_MIN_BACKDROP_HEIGHT
end

local listHover = UNSET

local function ShowListHover(hovered)
    if not listRows or hovered == listHover then
        return
    end
    local previous = listHover
    listHover = hovered
    if type(previous) == "number" and listRows[previous] and listRows[previous].highlight then
        listRows[previous].highlight:Hide()
    end
    if hovered and listRows[hovered] and listRows[hovered].highlight then
        listRows[hovered].highlight:Show()
    end
end

local function ListShowsIcons()
    return not (SimpleTweaksDB and SimpleTweaksDB.emoteWheelHideListIcons)
end

local function PlaceListLabel(row, withIcon)
    local label = row.label
    label:ClearAllPoints()
    label:SetJustifyH("LEFT")
    label:SetPoint("RIGHT", row, "RIGHT", -6, 0)
    if withIcon then
        label:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
    else
        label:SetPoint("LEFT", row, "LEFT", 8, 0)
    end
end

local function RefreshList()
    if not list or not listRows then
        return
    end
    local wheelIndex = ActiveWheel()
    SetListTitle(ST.EmoteWheelName(wheelIndex))
    local tokens = ST.EmoteWheelTokens(wheelIndex)
    local showIcons = ListShowsIcons()
    local shownSlots = {}
    local capacity = ST.EmoteWheelSlotCount(wheelIndex)
    for index = 1, #listRows do
        local row = listRows[index]
        local emote = index <= capacity and tokens[index] and ST.EmoteByToken(tokens[index]) or nil
        if not emote then
            row:Hide()
        else
            local place = #shownSlots + 1
            shownSlots[place] = index
            row:Show()
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", list, "TOPLEFT", 10, -LIST_TOP - (place - 1) * LIST_ROW)
            row:SetPoint("TOPRIGHT", list, "TOPRIGHT", -10, -LIST_TOP - (place - 1) * LIST_ROW)
            if showIcons then
                SetIcon(row.icon, emote.icon)
            elseif row.icon then
                row.icon:Hide()
            end
            PlaceListLabel(row, showIcons)
            row.label:SetText(ST.EmoteListLabel(wheelIndex, emote))
        end
    end
    list.shownSlots = shownSlots
    local rows = #shownSlots
    local height = math.max(ListMinHeight(list), LIST_TOP + rows * LIST_ROW + LIST_EDGE)
    if list:GetHeight() ~= height then
        list:SetHeight(height)
        if list.OnBackdropSizeChanged then
            list:OnBackdropSizeChanged()
        end
    end
    ShowListHover(ListRowAtCursor())
end

local function CreateList()
    local frame, nativePanel = ST.UI.CreatePanel("SimpleTweaksEmoteList", UIParent)
    frame.nativePanel = nativePanel
    frame:SetSize(LIST_WIDTH, LIST_HEIGHT)
    frame:SetFrameStrata("HIGH")
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    EnableWheelInput(frame)
    local lastListX, lastListY
    local function TrackListCursor()
        if type(GetCursorPosition) == "function" then
            local x, y = GetCursorPosition()
            if x == lastListX and y == lastListY then
                return
            end
            lastListX, lastListY = x, y
        end
        ShowListHover(ListRowAtCursor())
    end
    frame:SetScript("OnShow", function(self)
        lastListX, lastListY = nil, nil
        self:SetScript("OnUpdate", TrackListCursor)
    end)
    frame:SetScript("OnHide", function(self)
        HideOutsideClick()
        self:SetScript("OnUpdate", nil)
        lastListX, lastListY = nil, nil
        listHover = UNSET
        holding = false
        for _, row in ipairs(listRows or {}) do
            HideOwnedTooltip(row)
            if row.highlight then
                row.highlight:Hide()
            end
        end
    end)
    if ST.UI.RegisterEscapeClose then
        ST.UI.RegisterEscapeClose(frame)
    end

    listRows = {}
    for index = 1, LIST_CAPACITY do
        local row = CreateFrame("Button", nil, frame)
        row:SetHeight(LIST_ROW)
        row.slot = index
        row:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -LIST_TOP - (index - 1) * LIST_ROW)
        row:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, -LIST_TOP - (index - 1) * LIST_ROW)
        local highlight = row:CreateTexture(nil, "BACKGROUND")
        highlight:SetAllPoints(row)
        if highlight.SetColorTexture then
            highlight:SetColorTexture(1, 0.82, 0.15, 0.28)
        else
            highlight:SetTexture("Interface\\Buttons\\WHITE8X8")
            highlight:SetVertexColor(1, 0.82, 0.15, 0.28)
        end
        highlight:Hide()
        row.highlight = highlight
        local icon = row:CreateTexture(nil, "ARTWORK")
        icon:SetSize(16, 16)
        icon:SetPoint("LEFT", row, "LEFT", 4, 0)
        row.icon = icon
        local label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        if label.SetWordWrap then
            label:SetWordWrap(false)
        end
        row.label = label
        PlaceListLabel(row, true)
        row:RegisterForClicks("LeftButtonUp")
        row:SetScript("OnClick", function(self)
            UseSlot(self.slot)
        end)
        row:SetScript("OnEnter", function(self)
            local emote = CurrentEmote(self.slot)
            if not emote or not GameTooltip then
                return
            end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(ST.EmoteListLabel(ActiveWheel(), emote))
            if ShowCommand() then
                GameTooltip:AddLine(EmoteCommand(emote), 1, 0.82, 0)
            end
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function(self)
            HideOwnedTooltip(self)
        end)
        EnableWheelInput(row)
        listRows[index] = row
    end
    frame:Hide()
    return frame
end

local function EnsureList()
    list = list or CreateList()
    return list
end

function ST.EmoteWheelKey(state)
    if not Enabled() then
        return
    end
    if type(state) ~= "string" then
        state = type(keystate) == "string" and keystate or "down"
    end
    if state == "up" then
        if not holding then
            return
        end
        holding = false
        local slot = ST.EmoteSlotAtCursor()
        if slot then
            UseSlot(slot)
        else
            ST.CloseEmoteWheel()
        end
        return
    end
    ClampPage()
    HideOutsideClick()
    local listMode = ST.GetEmoteWheelStyle() == "list"
    if listMode and wheel then
        wheel:Hide()
    elseif list then
        list:Hide()
    end
    local frame = listMode and EnsureList() or EnsureWheel()
    PlaceAtCursor(frame)
    holding = true
    frame:Show()
    if listMode then
        RefreshList()
    else
        RefreshWheel()
    end
end

function ST.CloseEmoteWheel()
    if wheel then
        wheel:Hide()
    end
    if list then
        list:Hide()
    end
end

function ST.OpenEmoteWheel()
    if not Enabled() then
        return
    end
    ClampPage()
    local listMode = ST.GetEmoteWheelStyle() == "list"
    if listMode then
        if wheel then
            wheel:Hide()
        end
        local frame = EnsureList()
        frame:ClearAllPoints()
        frame:SetPoint("CENTER", EnsureTrigger(), "CENTER", 0, 0)
        frame:Show()
        RefreshList()
        ShowOutsideClick(frame)
        return
    end
    if list then
        list:Hide()
    end
    local frame = EnsureWheel()
    RefreshWheel()
    frame:Show()
end

function ST.ToggleEmoteWheel()
    if not Enabled() then
        return
    end
    if (wheel and wheel:IsShown()) or (list and list:IsShown()) then
        ST.CloseEmoteWheel()
    else
        ST.OpenEmoteWheel()
    end
end

function ST.CycleEmoteWheel(delta)
    page = ST.StepEmoteWheel(page, delta, PageCount())
    if list and list:IsShown() then
        RefreshList()
    elseif wheel and wheel:IsShown() then
        RefreshWheel()
    elseif trigger and GameTooltip:IsOwned(trigger) then
        ShowTriggerTooltip(trigger)
    end
end

function ST.SetEmoteWheelCount(count)
    count = ST.NormalizeEmoteWheelCount(count)
    if SimpleTweaksDB then
        SimpleTweaksDB.emoteWheelCount = count
    end
    ClampPage()
    if wheel and wheel:IsShown() then
        RefreshWheel()
    end
    if list and list:IsShown() then
        RefreshList()
    end
end

function ST.SetEmoteWheelFavorites(enabled)
    enabled = enabled and true or false
    local was = ST.EmoteWheelFavoritesEnabled()
    if SimpleTweaksDB then
        SimpleTweaksDB.emoteWheelFavorites = enabled
    end
    if enabled ~= was then
        page = enabled and page + 1 or page - 1
        ClampPage()
    end
    if wheel and wheel:IsShown() then
        RefreshWheel()
    elseif list and list:IsShown() then
        RefreshList()
    end
end

function ST.ResetEmoteWheelPosition()
    if SimpleTweaksDB then
        SimpleTweaksDB.emoteWheelX = ST.DEFAULTS.emoteWheelX
        SimpleTweaksDB.emoteWheelY = ST.DEFAULTS.emoteWheelY
    end
    PlaceTrigger()
end

function ST.UpdateEmoteWheelButton()
    if not Enabled() or (SimpleTweaksDB and SimpleTweaksDB.emoteWheelShowButton == false) then
        if trigger then
            trigger:Hide()
        end
        return
    end
    EnsureTrigger()
    PlaceTrigger()
    trigger:Show()
end

function ST.SetEmoteWheelEnabled(enabled)
    if not enabled then
        ST.CloseEmoteWheel()
    end
    ST.UpdateEmoteWheelButton()
end

local rememberStyle = ST.SetEmoteWheelStyle
function ST.SetEmoteWheelStyle(style)
    style = rememberStyle(style)
    if style == "list" then
        if wheel then
            wheel:Hide()
        end
    elseif list then
        list:Hide()
    end
    return style
end

function ST.RefreshEmoteWheel()
    if wheel and wheel:IsShown() then
        RefreshWheel()
        if slices then
            for _, slice in ipairs(slices) do
                if GameTooltip:IsOwned(slice) then
                    ShowSliceTooltip(slice)
                end
            end
        end
    end
    if list and list:IsShown() then
        RefreshList()
    end
end

function ST.RefreshEmoteWheelLocale()
    ST.RefreshEmoteWheel()
    if (not wheel or not wheel:IsShown()) and (not list or not list:IsShown()) and trigger and GameTooltip:IsOwned(trigger) then
        ShowTriggerTooltip(trigger)
    end
end
