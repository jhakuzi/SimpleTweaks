-- Emote-Rad: drei feste Räder. Die gebundene Taste öffnet das Rad am Cursor.
local ST = SimpleTweaks

local SLOT_COUNT = 12
local RADIUS = 116
local SLOT_SIZE = 44
local HUB_SIZE = 62
local WHEEL_SIZE = RADIUS * 2 + SLOT_SIZE + 28
local HUB_PICK_RADIUS = 46
local OUTER_PICK_RADIUS = 148
local FALLBACK_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local RING_ATLAS = "UI-HUD-Minimap-Frame-Cycle"
local GOLD_R, GOLD_G, GOLD_B = 0.95, 0.74, 0.32

local function WheelMedia(name)
    return "Interface\\AddOns\\" .. ST.addonName .. "\\Media\\Wheel\\" .. name .. ".tga"
end

local function Emote(token, icon)
    return {
        token = token,
        icon = "Interface\\AddOns\\" .. ST.addonName .. "\\Media\\Emotes\\" .. icon .. ".tga",
    }
end

ST.EMOTE_WHEELS = {
    {
        name = "emoteWheel.name.1",
        emotes = {
            Emote("WAVE", "wave"),
            Emote("BOW", "bow"),
            Emote("SALUTE", "salute"),
            Emote("CHEER", "cheer"),
            Emote("THANK", "commend"),
            Emote("WELCOME", "greet"),
            Emote("HELLO", "hello"),
            Emote("BYE", "bye"),
            Emote("FLIRT", "flirt"),
            Emote("KISS", "kiss"),
            Emote("HUG", "hug"),
            Emote("DANCE", "dance"),
        },
    },
    {
        name = "emoteWheel.name.2",
        emotes = {
            Emote("LAUGH", "laugh"),
            Emote("ROFL", "guffaw"),
            Emote("CRY", "cry"),
            Emote("RUDE", "insult"),
            Emote("ROAR", "angry"),
            Emote("THREATEN", "threaten"),
            Emote("FLEX", "flex"),
            Emote("VICTORY", "victory"),
            Emote("POINT", "pointup"),
            Emote("SHRUG", "shrug"),
            Emote("NOD", "agree"),
            Emote("NO", "disagree"),
        },
    },
    {
        name = "emoteWheel.name.3",
        emotes = {
            Emote("SIT", "sit"),
            Emote("KNEEL", "kneel"),
            Emote("SLEEP", "sleep"),
            Emote("DRINK", "drink"),
            Emote("EAT", "eat"),
            Emote("YAWN", "sleepy"),
            Emote("PRAY", "pray"),
            Emote("TRAIN", "ding"),
            Emote("CHARGE", "charge"),
            Emote("APPLAUD", "applaud"),
            Emote("SURRENDER", "surrender"),
            Emote("WHISTLE", "breath"),
        },
    },
}

local trigger
local wheel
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
    count = ST.NormalizeEmoteWheelCount(count)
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

function ST.EmoteSlotAtCursor()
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
    local distance = math.sqrt(dx * dx + dy * dy)
    if distance < HUB_PICK_RADIUS or distance > OUTER_PICK_RADIUS then
        return nil
    end
    local step = 2 * math.pi / SLOT_COUNT
    local raw = (math.pi / 2 - math.atan2(dy, dx)) / step
    return math.floor(raw + 0.5) % SLOT_COUNT + 1
end

local function WheelCount()
    return ST.GetEmoteWheelCount()
end

local function ClampPage()
    local count = WheelCount()
    if page < 1 or page > count then
        page = 1
    end
    return count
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
    if texture:SetTexture(path) == false then
        texture:SetTexture(FALLBACK_ICON)
    end
end

local function CurrentEmote(slot)
    local wheelData = ST.EMOTE_WHEELS[page]
    return wheelData and wheelData.emotes[slot]
end

local function ShowSliceTooltip(button)
    local emote = CurrentEmote(button.slot)
    if not emote then
        return
    end
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:SetText(L("emote." .. emote.token))
    GameTooltip:AddLine("/" .. emote.token:lower(), 1, 0.82, 0)
    GameTooltip:Show()
    if hub then
        hub.nameText:SetText(L("emote." .. emote.token))
        hub.pageText:SetText("/" .. emote.token:lower())
    end
end

local function ShowTriggerTooltip(button)
    local wheelData = ST.EMOTE_WHEELS[page]
    GameTooltip:SetOwner(button, "ANCHOR_LEFT")
    GameTooltip:SetText(L("emoteWheel.triggerTitle"))
    GameTooltip:AddLine(L("emoteWheel.open"), 1, 1, 1)
    GameTooltip:AddLine(L("emoteWheel.scroll"), 1, 1, 1)
    GameTooltip:AddLine(L("emoteWheel.drag"), 1, 1, 1)
    if wheelData then
        GameTooltip:AddLine(L("emoteWheel.current"):format(L(wheelData.name)), 0.9, 0.8, 0.5)
    end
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
    local wheelData = ST.EMOTE_WHEELS[page]
    hub.nameText:SetText(wheelData and L(wheelData.name) or "")
    hub.pageText:SetText(L("emoteWheel.pageCount"):format(page, count))
    local showArrows = count > 1
    if arrows then
        arrows[1]:SetShown(showArrows)
        arrows[2]:SetShown(showArrows)
    end
end

local function ApplyHighlight(slot)
    if not slices then
        return
    end
    for index, slice in ipairs(slices) do
        if slice.icon then
            if slot == index then
                slice.icon:SetVertexColor(1, 0.92, 0.62)
                slice.icon:SetAlpha(1)
            else
                slice.icon:SetVertexColor(1, 1, 1)
                slice.icon:SetAlpha(slot and 0.42 or 1)
            end
        end
    end
    if wedge then
        wedge:SetShown(slot and true or false)
        if slot and wedge.SetRotation then
            wedge:SetRotation(-(slot - 1) * (2 * math.pi / SLOT_COUNT))
        end
    end
    if not hub then
        return
    end
    local emote = slot and CurrentEmote(slot)
    if emote then
        hub.nameText:SetText(L("emote." .. emote.token))
        hub.pageText:SetText("/" .. emote.token:lower())
    else
        RefreshHub()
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
    ApplyHighlight(ST.EmoteSlotAtCursor())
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
    button:SetScript("OnUpdate", function(self)
        local x, y = GetCursorPosition()
        local parentScale = UIParent:GetEffectiveScale()
        local originX, originY = UIParent:GetCenter()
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
    local angle = math.pi / 2 - (index - 1) * (2 * math.pi / SLOT_COUNT)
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
    button:SetSize(26, 26)
    button:SetPoint("CENTER", parent, "CENTER", x, y or 0)
    button.wheelDelta = delta
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints(button)
    icon:SetTexture(WheelMedia("chevron"))
    icon:SetVertexColor(GOLD_R, GOLD_G, GOLD_B)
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
    HubLayer("hub_ring_spec", "OVERLAY", "ADD", 1, 0.92, 0.7, 0.7)

    local nameText = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    nameText:SetPoint("CENTER", button, "CENTER", 0, 6)
    nameText:SetJustifyH("CENTER")
    nameText:SetWidth(HUB_SIZE - 8)
    local pageText = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    pageText:SetPoint("TOP", nameText, "BOTTOM", 0, -1)
    pageText:SetJustifyH("CENTER")
    button.nameText = nameText
    button.pageText = pageText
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
    frame:SetScript("OnUpdate", function()
        ApplyHighlight(ST.EmoteSlotAtCursor())
    end)
    frame:SetScript("OnHide", function()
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
    WheelLayer("wheel_lines", "BORDER", "BLEND", GOLD_R, GOLD_G, GOLD_B, 1)
    WheelLayer("wheel_rim", "BORDER", "BLEND", GOLD_R, GOLD_G, GOLD_B, 1)
    WheelLayer("wheel_rim_spec", "ARTWORK", "ADD", 1, 0.9, 0.65, 0.7)
    WheelLayer("wheel_sheen", "ARTWORK", "ADD", 1, 0.95, 0.8, 0.28)
    WheelLayer("wheel_glow", "ARTWORK", "ADD", GOLD_R, GOLD_G, GOLD_B, 0.18)
    WheelLayer("wheel_flare", "OVERLAY", "ADD", 1, 0.92, 0.62, 0.85)
    wedge = WheelLayer("wheel_wedge", "ARTWORK", "ADD", 1, 0.82, 0.4, 0.55)
    wedge:Hide()

    slices = {}
    for index = 1, SLOT_COUNT do
        local slice = CreateSlice(frame, index)
        slice:SetFrameLevel(frame:GetFrameLevel() + 2)
        slices[index] = slice
    end
    hub = CreateHub(frame)
    hub:SetFrameLevel(frame:GetFrameLevel() + 3)
    arrows = {
        CreateArrow(frame, 1, 0, 150),
        CreateArrow(frame, -1, 0, -150),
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

local function PlaceWheelAtCursor()
    if not wheel or type(GetCursorPosition) ~= "function" then
        return
    end
    local scale = UIParent:GetEffectiveScale()
    if not scale or scale == 0 then
        scale = 1
    end
    local originX, originY = UIParent:GetCenter()
    local cursorX, cursorY = GetCursorPosition()
    wheel:ClearAllPoints()
    wheel:SetPoint("CENTER", UIParent, "CENTER", cursorX / scale - originX, cursorY / scale - originY)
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
    local frame = EnsureWheel()
    PlaceWheelAtCursor()
    holding = true
    frame:Show()
    RefreshWheel()
end

function ST.CloseEmoteWheel()
    if wheel then
        wheel:Hide()
    end
end

function ST.OpenEmoteWheel()
    if not Enabled() then
        return
    end
    ClampPage()
    local frame = EnsureWheel()
    RefreshWheel()
    frame:Show()
end

function ST.ToggleEmoteWheel()
    if not Enabled() then
        return
    end
    if wheel and wheel:IsShown() then
        ST.CloseEmoteWheel()
    else
        ST.OpenEmoteWheel()
    end
end

function ST.CycleEmoteWheel(delta)
    page = ST.StepEmoteWheel(page, delta, WheelCount())
    if wheel and wheel:IsShown() then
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
    if page > count then
        page = count
    end
    if wheel and wheel:IsShown() then
        RefreshWheel()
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
    if not Enabled() then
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
    if not enabled and wheel then
        wheel:Hide()
    end
    ST.UpdateEmoteWheelButton()
end

function ST.RefreshEmoteWheelLocale()
    if wheel and wheel:IsShown() then
        RefreshWheel()
    elseif trigger and GameTooltip:IsOwned(trigger) then
        ShowTriggerTooltip(trigger)
    end
end
