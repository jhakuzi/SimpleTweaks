local ST = SimpleTweaks
local UI = {}
ST.UI = UI

local escapeCloseFrames = {}
local escapeCloseGuards = {}
local escapeCloseOrder = 0
local strataOrder = {
    BACKGROUND = 1,
    LOW = 2,
    MEDIUM = 3,
    HIGH = 4,
    DIALOG = 5,
    FULLSCREEN = 6,
    FULLSCREEN_DIALOG = 7,
    TOOLTIP = 8,
}

local function GetTopEscapeCloseFrame()
    local topFrame
    local topStrata, topLevel, topOrder = -1, -1, -1
    for frame, order in pairs(escapeCloseFrames) do
        if frame:IsShown() then
            local strata = strataOrder[frame:GetFrameStrata()] or 0
            local level = frame:GetFrameLevel()
            if strata > topStrata
                or (strata == topStrata and level > topLevel)
                or (strata == topStrata and level == topLevel and order > topOrder) then
                topFrame, topStrata, topLevel, topOrder = frame, strata, level, order
            end
        end
    end
    return topFrame
end

local function HasKeyboardFocus(frame)
    if type(GetCurrentKeyBoardFocus) ~= "function" then return false end
    local focus = GetCurrentKeyBoardFocus()
    while focus and focus ~= frame do
        focus = focus.GetParent and focus:GetParent()
    end
    return focus == frame
end

local function CanCloseFromEscape(frame)
    local picker = ColorPickerFrame
    if (type(picker) == "table" or type(picker) == "userdata") and picker.IsShown and picker:IsShown() then
        return false
    end
    return GetTopEscapeCloseFrame() == frame and not HasKeyboardFocus(frame)
end

local function IsEscapeKey(key)
    if key == "ESCAPE" then return true end
    return type(GetBindingFromClick) == "function" and GetBindingFromClick(key) == "TOGGLEGAMEMENU"
end

local function CreateEscapeListener(frame)
    -- RegisterGameMenuEscHandler writes Blizzard's secure Escape list. Forever then
    -- blocks SimpleTweaks on the next Escape, so the key is handled on our own frame.
    local listener = CreateFrame("Frame", nil, frame, "InsecureKeyboardInputPropagatorTemplate")
    listener:EnableKeyboard(true)
    listener:EnableMouse(false)
    if listener.EnableMouseWheel then listener:EnableMouseWheel(false) end
    if listener.ClearAllPoints then listener:ClearAllPoints() end
    listener:SetScript("OnKeyDown", function(self, key)
        local close = IsEscapeKey(key) and CanCloseFromEscape(frame)
        if not (InCombatLockdown and InCombatLockdown()) and self.SetPropagateKeyboardInput then
            self:SetPropagateKeyboardInput(not close)
        end
        if not close then return end
        local guard = escapeCloseGuards[frame]
        if not (guard and guard(frame)) then frame:Hide() end
    end)
    return listener
end

function UI.RegisterEscapeClose(frame)
    if not frame or escapeCloseFrames[frame] ~= nil then return end
    escapeCloseFrames[frame] = 0
    local listener = CreateEscapeListener(frame)
    local function Activate(self)
        escapeCloseOrder = escapeCloseOrder + 1
        escapeCloseFrames[self] = escapeCloseOrder
        listener:Show()
    end
    frame:HookScript("OnShow", Activate)
    frame:HookScript("OnHide", function() listener:Hide() end)
    listener:Hide()

    if frame:IsShown() then Activate(frame) end
end

function UI.SetEscapeCloseGuard(frame, guard)
    if not frame or escapeCloseFrames[frame] == nil then return end
    local previous = escapeCloseGuards[frame]
    if not previous then
        escapeCloseGuards[frame] = guard
        return
    end
    escapeCloseGuards[frame] = function(owner)
        if previous(owner) then return true end
        return guard(owner)
    end
end

function UI.CreatePanel(name, parent, alpha)
    local ok, panel = pcall(CreateFrame, "Frame", name, parent, "DefaultPanelTemplate")
    if not ok or not panel then
        panel = CreateFrame("Frame", name, parent, "BackdropTemplate")
        panel:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = false,
            edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        panel:SetBackdropColor(0.06, 0.045, 0.03, alpha or 0.9)
        panel:SetBackdropBorderColor(0.78, 0.58, 0.28, 0.95)
        return panel, false
    end

    local background = panel.Bg
    if (type(background) == "table" or type(background) == "userdata") and background.SetColorTexture then
        background:SetColorTexture(0.06, 0.045, 0.03, alpha or 0.9)
    end
    local topTileStreaks = panel.TopTileStreaks
    if (type(topTileStreaks) == "table" or type(topTileStreaks) == "userdata") and topTileStreaks.Hide then
        topTileStreaks:Hide()
    end
    return panel, true
end

local SURFACE_BACKDROPS = {}

local function GetSurfaceBackdrop(edgeSize, insetPad)
    local key = edgeSize .. ":" .. insetPad
    local backdrop = SURFACE_BACKDROPS[key]
    if not backdrop then
        backdrop = {
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = false,
            edgeSize = edgeSize,
            insets = { left = insetPad, right = insetPad, top = insetPad, bottom = insetPad },
        }
        SURFACE_BACKDROPS[key] = backdrop
    end
    return backdrop
end

function UI.CreateSurface(name, parent, edgeSize, insetPad, bgColor, borderColor)
    local frame = CreateFrame("Frame", name, parent, "BackdropTemplate")
    if frame.SetBackdrop then
        frame:SetBackdrop(GetSurfaceBackdrop(edgeSize or 10, insetPad or 2))
        if bgColor then
            frame:SetBackdropColor(bgColor[1], bgColor[2], bgColor[3], bgColor[4])
        end
        if borderColor then
            frame:SetBackdropBorderColor(borderColor[1], borderColor[2], borderColor[3], borderColor[4])
        end
    end
    return frame
end

local COMPACT_BORDER = { 0.78, 0.58, 0.28, 0.95 }
local INSET_BG = { 0.08, 0.06, 0.045, 0.97 }
local INSET_BORDER = { 0.55, 0.39, 0.2, 0.9 }

function UI.CreateCompactPanel(name, parent, alpha)
    return UI.CreateSurface(name, parent, 12, 3, { 0.06, 0.045, 0.03, alpha or 0.94 }, COMPACT_BORDER)
end

function UI.SetPanelTitle(panel, title, nativeTitle)
    if nativeTitle and panel.SetTitle then
        panel:SetTitle(title)
        local titleContainer = panel.TitleContainer
        local titleText = (type(titleContainer) == "table" or type(titleContainer) == "userdata") and titleContainer.TitleText
        if titleText then
            titleText:SetTextColor(1, 0.82, 0.15)
        end
        return
    end

    local titleText = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    titleText:SetPoint("TOP", 0, -20)
    titleText:SetText(title)
    titleText:SetTextColor(1, 0.82, 0.15)
end

local function GetFrameLevel(frame)
    if frame and frame.GetFrameLevel then
        return frame:GetFrameLevel()
    end
    return 0
end

function UI.AddPanelCloseButton(panel)
    local close = CreateFrame("Button", nil, panel, "UIPanelCloseButtonDefaultAnchors")
    local frameLevel = math.max(
        panel:GetFrameLevel(),
        GetFrameLevel(panel.TitleContainer),
        GetFrameLevel(panel.NineSlice),
        close:GetFrameLevel()
    )
    close:SetFrameLevel(frameLevel + 1)
    close:SetScript("OnClick", function() panel:Hide() end)
    return close
end

local function ApplyPanelResizeBounds(panel, minWidth, minHeight, maxWidth, maxHeight)
    if panel.SetResizeBounds then
        panel:SetResizeBounds(minWidth, minHeight, maxWidth, maxHeight)
    else
        if panel.SetMinResize then panel:SetMinResize(minWidth, minHeight) end
        if panel.SetMaxResize then panel:SetMaxResize(maxWidth, maxHeight) end
    end
end

function UI.AddPanelResizeHandle(panel, onStop)
    local grip = CreateFrame("Button", nil, panel)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", -4, 4)
    grip:SetFrameLevel(math.max(grip:GetFrameLevel(), GetFrameLevel(panel.NineSlice) + 1))
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")

    local sizing = false
    local originalClamped
    local startCursorX, startCursorY, startWidth, startHeight
    local lastCursorX, lastCursorY, lastWidth, lastHeight
    local activeMinWidth, activeMinHeight, activeMaxWidth, activeMaxHeight
    local function StopSizing()
        if not sizing then return end
        sizing = false
        grip:SetScript("OnUpdate", nil)
        panel:StopMovingOrSizing()
        panel._simpleTweaksResizing = false
        panel:RegisterForDrag("LeftButton")
        if panel.SetClampedToScreen then panel:SetClampedToScreen(originalClamped ~= false) end
        if panel._simpleTweaksMinWidth then
            UI.SetPanelResizeBounds(panel, panel._simpleTweaksMinWidth, panel._simpleTweaksMinHeight,
                panel._simpleTweaksMaxWidth, panel._simpleTweaksMaxHeight)
        end
        onStop(panel:GetWidth(), panel:GetHeight())
    end

    local function UpdateSizing()
        if not sizing then return end
        local record = ST.PerfRecord
        local t0 = record and (debugprofilestop and debugprofilestop() or (os and os.clock and os.clock() * 1000) or 0) or nil
        if not IsMouseButtonDown("LeftButton") then
            StopSizing()
            if record and t0 then record("UpdateSizing", (debugprofilestop and debugprofilestop() or (os and os.clock and os.clock() * 1000) or 0) - t0) end
            return
        end
        local cursorX, cursorY = GetCursorPosition()
        if cursorX == lastCursorX and cursorY == lastCursorY then
            if record and t0 then record("UpdateSizing", (debugprofilestop and debugprofilestop() or (os and os.clock and os.clock() * 1000) or 0) - t0) end
            return
        end
        lastCursorX, lastCursorY = cursorX, cursorY
        local scale = panel.GetEffectiveScale and panel:GetEffectiveScale()
            or (UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1
        if not scale or scale <= 0 then scale = 1 end
        local width = math.max(activeMinWidth, math.min(activeMaxWidth, startWidth + (cursorX - startCursorX) / scale))
        local height = math.max(activeMinHeight, math.min(activeMaxHeight, startHeight + (startCursorY - cursorY) / scale))
        if width ~= lastWidth or height ~= lastHeight then
            lastWidth, lastHeight = width, height
            panel:SetSize(width, height)
        end
        if record and t0 then
            record("UpdateSizing", (debugprofilestop and debugprofilestop() or (os and os.clock and os.clock() * 1000) or 0) - t0)
        end
    end

    panel:SetResizable(true)
    grip:SetScript("OnMouseDown", function(_, button)
        if button ~= "LeftButton" or sizing then return end
        local parent = panel:GetParent()
        local left = panel.GetLeft and panel:GetLeft()
        local top = panel.GetTop and panel:GetTop()
        local parentWidth = parent and parent.GetWidth and parent:GetWidth()
        local parentHeight = parent and parent.GetHeight and parent:GetHeight()
        if not left or not top or not parentWidth or not parentHeight then return end

        -- Keep the visible top-left corner fixed. A centered anchor gives native sizing
        -- two moving corners and can make the panel jump as sizing starts.
        panel:StopMovingOrSizing()
        panel:ClearAllPoints()
        panel:SetPoint("TOPLEFT", parent, "BOTTOMLEFT", left, top)
        originalClamped = true
        if panel.IsClampedToScreen then originalClamped = panel:IsClampedToScreen() end
        if panel.SetClampedToScreen then panel:SetClampedToScreen(false) end
        panel:RegisterForDrag()

        local availableWidth = math.max(1, parentWidth - left)
        local availableHeight = math.max(1, top)
        local minWidth = math.min(panel._simpleTweaksMinWidth or 700, availableWidth)
        local minHeight = math.min(panel._simpleTweaksMinHeight or 400, availableHeight)
        local maxWidth = math.min(panel._simpleTweaksMaxWidth or availableWidth, availableWidth)
        local maxHeight = math.min(panel._simpleTweaksMaxHeight or availableHeight, availableHeight)
        ApplyPanelResizeBounds(panel, minWidth, minHeight, maxWidth, maxHeight)
        activeMinWidth, activeMinHeight = minWidth, minHeight
        activeMaxWidth, activeMaxHeight = maxWidth, maxHeight
        startCursorX, startCursorY = GetCursorPosition()
        startWidth, startHeight = panel:GetWidth(), panel:GetHeight()
        lastCursorX, lastCursorY = startCursorX, startCursorY
        lastWidth, lastHeight = startWidth, startHeight

        sizing = true
        panel._simpleTweaksResizing = true
        -- Native StartSizing tracks a corner that moves with this child grip. Keep the
        -- original cursor and size instead, so bounds do not move the drag origin.
        grip:SetScript("OnUpdate", UpdateSizing)
    end)
    grip:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" then StopSizing() end
    end)
    panel:HookScript("OnHide", StopSizing)
    return grip
end

function UI.SetPanelResizeBounds(panel, minWidth, minHeight, maxWidth, maxHeight)
    panel._simpleTweaksMinWidth, panel._simpleTweaksMinHeight = minWidth, minHeight
    panel._simpleTweaksMaxWidth, panel._simpleTweaksMaxHeight = maxWidth, maxHeight
    ApplyPanelResizeBounds(panel, minWidth, minHeight, maxWidth, maxHeight)
end

function UI.IsPanelResizing(panel)
    return panel._simpleTweaksResizing == true
end

local QUIET_BG = { 0.10, 0.085, 0.065, 0.94 }
local QUIET_BG_SELECTED = { 0.20, 0.15, 0.08, 0.98 }
local QUIET_HOVER = { 0.72, 0.56, 0.30, 0.14 }
local QUIET_TEXT_SELECTED = { 1, 0.82, 0.15 }
local QUIET_TEXT_DISABLED = { 0.55, 0.48, 0.38, 0.7 }
local DRAG_GRIP_TEXTURE = "Interface\\AddOns\\" .. ST.addonName .. "\\Media\\drag_grip.tga"
local dragGrips = {}
local dragGripPx, dragGripW, dragGripH, dragGripLastPx

local function ApplyQuietButton(button)
    local background = button.quietSelected and QUIET_BG_SELECTED or QUIET_BG
    local alpha = button.quietEnabled == false and 0.4 or 1
    button.quietBackground:SetColorTexture(background[1], background[2], background[3], background[4] * alpha)
    local label = button.label
    if not label then return end
    if button.quietEnabled == false then
        label:SetTextColor(QUIET_TEXT_DISABLED[1], QUIET_TEXT_DISABLED[2], QUIET_TEXT_DISABLED[3], QUIET_TEXT_DISABLED[4])
    elseif button.quietSelected then
        label:SetTextColor(QUIET_TEXT_SELECTED[1], QUIET_TEXT_SELECTED[2], QUIET_TEXT_SELECTED[3])
    elseif button.quietFont and label.SetFontObject then
        label:SetFontObject(button.quietFont)
    end
end

function UI.CreateQuietButton(parent, fontObject, align)
    local button = CreateFrame("Button", nil, parent)
    button:EnableMouse(true)
    fontObject = fontObject or "GameFontHighlightSmall"
    align = align == "CENTER" and "CENTER" or "LEFT"
    local inset = align == "CENTER" and 6 or 5
    local label = button:CreateFontString(nil, "OVERLAY", fontObject)
    label:SetPoint("LEFT", button, "LEFT", inset, 0)
    label:SetPoint("RIGHT", button, "RIGHT", -inset, 0)
    label:SetJustifyH(align)
    if label.SetWordWrap then label:SetWordWrap(false) end
    button.label = label
    button.quietFont = fontObject
    button:SetFontString(label)
    local background = button:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints(button)
    background:SetColorTexture(QUIET_BG[1], QUIET_BG[2], QUIET_BG[3], QUIET_BG[4])
    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(button)
    highlight:SetColorTexture(QUIET_HOVER[1], QUIET_HOVER[2], QUIET_HOVER[3], QUIET_HOVER[4])
    button:SetHighlightTexture(highlight)
    button.quietBackground = background
    button.quietHighlight = highlight
    button.quietStyle = true

    local setEnabled = button.SetEnabled
    local lockHighlight = button.LockHighlight
    local unlockHighlight = button.UnlockHighlight
    function button:SetEnabled(enabled)
        if setEnabled then setEnabled(self, enabled) end
        self.quietEnabled = enabled ~= false
        ApplyQuietButton(self)
    end
    function button:LockHighlight()
        if lockHighlight then lockHighlight(self) end
        self.quietSelected = true
        ApplyQuietButton(self)
    end
    function button:UnlockHighlight()
        if unlockHighlight then unlockHighlight(self) end
        self.quietSelected = false
        ApplyQuietButton(self)
    end
    return button
end

local function DragGripMetrics(frame)
    local px = 1
    if type(GetPhysicalScreenSize) == "function" then
        local ok, _, screenHeight = pcall(GetPhysicalScreenSize)
        if ok and type(screenHeight) == "number" and screenHeight > 0 then
            local scale = frame and frame.GetEffectiveScale and frame:GetEffectiveScale()
                or (UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale())
                or 1
            if type(scale) ~= "number" or scale <= 0 then scale = 1 end
            px = (768 / screenHeight) / scale
        end
    end
    local dotPx = math.max(2, math.floor(2 / px + 0.5))
    local width = (dotPx * 3) * px
    local height = (dotPx * 5) * px
    return px, width, height
end

local function LayoutDragGrip(grip, px, width, height)
    if not px then
        px, width, height = DragGripMetrics(grip.gripParent)
    end
    local parent = grip.gripParent
    local offset = grip.gripOffset or 5
    local snappedX = math.floor(offset / px + 0.5) * px
    grip:SetSize(width, height)
    grip:ClearAllPoints()
    local parentHeight = parent and parent.GetHeight and parent:GetHeight() or 0
    if parentHeight > 0 then
        local snappedY = -math.floor(((parentHeight - height) / 2) / px + 0.5) * px
        grip:SetPoint("TOPLEFT", parent, "TOPLEFT", snappedX, snappedY)
    else
        grip:SetPoint("LEFT", parent, "LEFT", snappedX, 0)
    end
end

function UI.RefreshDragGrips(reference, force)
    local px, width, height = DragGripMetrics(reference)
    if not force and dragGripLastPx == px then return end
    dragGripLastPx = px
    dragGripPx, dragGripW, dragGripH = px, width, height
    for _, grip in ipairs(dragGrips) do
        LayoutDragGrip(grip, px, width, height)
    end
end

function UI.CreateDragGrip(parent, offset)
    local grip = parent:CreateTexture(nil, "ARTWORK")
    if grip.SetSnapToPixelGrid then grip:SetSnapToPixelGrid(false) end
    if grip.SetTexelSnappingBias then grip:SetTexelSnappingBias(0) end
    grip:SetTexture(DRAG_GRIP_TEXTURE, "CLAMP", "CLAMP", "NEAREST")
    if grip.SetTexCoord then grip:SetTexCoord(0, 6 / 8, 0, 10 / 16) end
    grip:SetVertexColor(0.78, 0.68, 0.48, 0.9)
    grip.gripParent = parent
    grip.gripOffset = offset or 5
    grip.gripStyle = "six-dots"
    dragGrips[#dragGrips + 1] = grip
    if not dragGripPx then
        local px, width, height = DragGripMetrics(parent)
        dragGripPx, dragGripW, dragGripH = px, width, height
        dragGripLastPx = px
    end
    LayoutDragGrip(grip, dragGripPx, dragGripW, dragGripH)
    return grip
end

function UI.CreateMenuButton(parent, text, width, height)
    local button = CreateFrame("Button", nil, parent, "GameMenuButtonTemplate")
    button:SetSize(width, height)
    if button.SetNormalFontObject then
        button:SetNormalFontObject("GameFontNormalSmall")
    end
    if button.Text and button.Text.SetFontObject then
        button.Text:SetFontObject("GameFontNormalSmall")
    end
    button:SetText(text)
    return button
end

function UI.CreateButton(parent, text, width, height)
    local button = UI.CreateQuietButton(parent, "GameFontNormalSmall", "CENTER")
    button:SetSize(width, height)
    button:SetText(text)
    return button
end

function UI.CreateCheckbox(parent, text)
    local check = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    check.Text:SetText(text)
    check.Text:SetTextColor(0.9, 0.79, 0.61)
    return check
end

function UI.CreateInset(parent)
    return UI.CreateSurface(nil, parent, 10, 2, INSET_BG, INSET_BORDER)
end

function UI.CreateSearchBox(parent, name)
    local ok, box = pcall(CreateFrame, "EditBox", name, parent, "SearchBoxTemplate")
    if not ok or not box then
        box = CreateFrame("EditBox", name, parent, "InputBoxTemplate")
    end
    box:SetAutoFocus(false)
    box:SetScript("OnEscapePressed", function(self)
        self:SetText("")
        self:ClearFocus()
    end)
    box:SetScript("OnEnterPressed", box.ClearFocus)
    return box
end

function UI.CreateScrollFrame(parent, name, width, height, step, useNativeBar)
    local template = "UIPanelScrollFrameTemplate"
    if useNativeBar == false then template = nil end
    local frame = CreateFrame("ScrollFrame", name, parent, template)
    frame:SetSize(width, height)
    frame:EnableMouseWheel(true)
    if frame.ScrollBar then frame.ScrollBar.scrollStep = step end

    local content = CreateFrame("Frame", nil, frame)
    content:SetSize(width, height)
    content:SetPoint("TOPLEFT", frame, "TOPLEFT")
    frame:SetScrollChild(content)
    return frame, content
end

-- Slim bronze scrollbar shared by the settings list and the emote collection.
-- The scroll frame owns its content; this control only paints and drives it.
function UI.CreateScrollBar(scroll, owner, name, step, trackOffset)
    if not scroll or not owner then return nil end
    local stock = scroll.ScrollBar
    if stock then stock:Hide() end

    local track = owner:CreateTexture(nil, "ARTWORK")
    track:SetWidth(5)
    trackOffset = trackOffset or 12
    track:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", trackOffset, 0)
    track:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT", trackOffset, 0)
    track:SetColorTexture(0.22, 0.16, 0.09, 0.85)

    local thumb = owner:CreateTexture(nil, "OVERLAY")
    thumb:SetWidth(5)
    thumb:SetColorTexture(0.82, 0.62, 0.28, 1)

    local grip = CreateFrame("Button", name, owner)
    grip:SetWidth(12)
    grip:SetFrameLevel(scroll:GetFrameLevel() + 5)
    grip:EnableMouse(true)
    grip:EnableMouseWheel(true)
    grip:Hide()

    local function ClampScroll(offset)
        local range = scroll:GetVerticalScrollRange()
        if offset < 0 then return 0 end
        if offset > range then return range end
        return offset
    end
    local function Scroll(_, delta)
        local amount = step or scroll:GetHeight() / 4
        scroll:SetVerticalScroll(ClampScroll(scroll:GetVerticalScroll() - delta * amount))
    end
    scroll:SetScript("OnMouseWheel", Scroll)
    grip:SetScript("OnMouseWheel", Scroll)
    local function BindWheel(frame)
        if frame and frame.EnableMouseWheel then
            frame:EnableMouseWheel(true)
            frame:SetScript("OnMouseWheel", Scroll)
        end
    end

    local thumbDrag
    local function StopDrag()
        thumbDrag = nil
        grip:SetScript("OnUpdate", nil)
    end
    local function Metrics()
        local range = scroll:GetVerticalScrollRange()
        local visible = scroll:GetHeight()
        if range <= 0 then return 0, 0, 0 end
        local height = math.min(visible, math.max(24, visible * visible / (visible + range)))
        return range, height, math.max(0, visible - height)
    end
    local function Drag()
        if not thumbDrag or not IsMouseButtonDown("LeftButton") then
            StopDrag()
            return
        end
        local _, cursorY = GetCursorPosition()
        if cursorY == thumbDrag.lastY then return end
        thumbDrag.lastY = cursorY
        local scale = owner:GetEffectiveScale()
        if not scale or scale == 0 then scale = 1 end
        local range, _, travel = Metrics()
        if travel > 0 then
            local delta = thumbDrag.cursorY - cursorY / scale
            local nextOffset = ClampScroll(thumbDrag.offset + delta * range / travel)
            if nextOffset ~= scroll:GetVerticalScroll() then
                scroll:SetVerticalScroll(nextOffset)
            end
        end
    end
    grip:SetScript("OnMouseDown", function(_, button)
        if button ~= "LeftButton" or scroll:GetVerticalScrollRange() <= 0 then return end
        local _, cursorY = GetCursorPosition()
        local scale = owner:GetEffectiveScale()
        if not scale or scale == 0 then scale = 1 end
        thumbDrag = { cursorY = cursorY / scale, lastY = cursorY, offset = scroll:GetVerticalScroll() }
        grip:SetScript("OnUpdate", Drag)
    end)
    grip:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" then StopDrag() end
    end)

    local lastThumbHeight, lastThumbAlong, lastThumbShown
    local function Update()
        local range, height, travel = Metrics()
        if range <= 0 then
            if lastThumbShown ~= false then
                thumb:Hide()
                grip:Hide()
                lastThumbShown = false
                lastThumbHeight = nil
                lastThumbAlong = nil
            end
            StopDrag()
            return
        end
        local along = travel * scroll:GetVerticalScroll() / range
        if height ~= lastThumbHeight then
            thumb:SetHeight(height)
            grip:SetHeight(height)
            lastThumbHeight = height
        end
        if along ~= lastThumbAlong then
            thumb:ClearAllPoints()
            thumb:SetPoint("TOPRIGHT", track, "TOPRIGHT", 0, -along)
            grip:ClearAllPoints()
            grip:SetPoint("TOPRIGHT", track, "TOPRIGHT", 0, -along)
            lastThumbAlong = along
        end
        if not lastThumbShown then
            thumb:Show()
            grip:Show()
            lastThumbShown = true
        end
    end
    scroll:HookScript("OnVerticalScroll", Update)
    owner:HookScript("OnHide", function()
        StopDrag()
        thumb:Hide()
        grip:Hide()
        lastThumbShown = false
        lastThumbHeight = nil
        lastThumbAlong = nil
    end)
    owner:HookScript("OnShow", Update)
    grip:HookScript("OnHide", StopDrag)
    Update()
    local control = { track = track, thumb = thumb, grip = grip, Update = Update, BindWheel = BindWheel }
    scroll._simpleTweaksScrollBar = control
    return control
end

function UI.CreateDropdown(parent, name, width, choices, getValue, setValue)
    local function IsSelected(value)
        return getValue() == value
    end

    local ok, dropdown = pcall(CreateFrame, "DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
    if ok and dropdown and dropdown.SetupMenu and dropdown.SignalUpdate and dropdown.CloseMenu then
        dropdown:SetWidth(width)
        local function PopulateMenu(_, menu)
            for _, choice in ipairs(choices) do
                menu:CreateRadio(choice.label, IsSelected, setValue, choice.value)
            end
        end
        dropdown:SetupMenu(PopulateMenu)
        dropdown:HookScript("OnHide", dropdown.CloseMenu)
        local function Refresh(rebuildMenu)
            if rebuildMenu then
                dropdown:SetupMenu(PopulateMenu)
            else
                dropdown:SignalUpdate()
            end
        end
        return dropdown, Refresh, function(newWidth) dropdown:SetWidth(newWidth) end
    end
    if ok and dropdown then dropdown:Hide() end

    if UIDropDownMenu_Initialize and UIDropDownMenu_CreateInfo and UIDropDownMenu_AddButton
        and UIDropDownMenu_SetWidth and UIDropDownMenu_SetText then
        dropdown = CreateFrame("Frame", name, parent, "UIDropDownMenuTemplate")
        local function SetWidth(newWidth)
            UIDropDownMenu_SetWidth(dropdown, math.max(1, newWidth - 32))
        end
        SetWidth(width)
        UIDropDownMenu_Initialize(dropdown, function(_, level)
            for _, choice in ipairs(choices) do
                local info = UIDropDownMenu_CreateInfo()
                info.text = choice.label
                info.arg1 = choice.value
                info.checked = IsSelected(choice.value)
                info.func = function(_, value) setValue(value) end
                UIDropDownMenu_AddButton(info, level)
            end
        end)
        return dropdown, function()
            for _, choice in ipairs(choices) do
                if IsSelected(choice.value) then
                    UIDropDownMenu_SetText(dropdown, choice.label)
                    return
                end
            end
        end, SetWidth
    end

    -- Forever loads Blizzard_Menu before addons. Keep selection usable if neither dropdown API is available.
    local button = UI.CreateMenuButton(parent, "", width, 24)
    local function FindChoice()
        for index, choice in ipairs(choices) do
            if IsSelected(choice.value) then return index end
        end
        return 1
    end
    button:SetScript("OnClick", function()
        local nextChoice = FindChoice() % #choices + 1
        setValue(choices[nextChoice].value)
    end)
    return button, function()
        button:SetText(choices[FindChoice()].label)
    end, function(newWidth) button:SetWidth(newWidth) end
end
