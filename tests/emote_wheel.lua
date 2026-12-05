local Widget = {}
local frames = {}

local function NewWidget(parent)
    local widget = setmetatable({
        shown = true, width = 0, height = 0, strata = "MEDIUM", level = 1,
        mouseClick = true, mouseMotion = true, mouseWheel = false,
        children = {}, points = {}, scripts = {}, hooks = {}, fontStrings = {},
        scale = 1,
    }, { __index = Widget })
    if parent then
        parent.children[#parent.children + 1] = widget
        widget.owner = parent
    end
    frames[#frames + 1] = widget
    return widget
end

function Widget:SetScript(key, script) self.scripts[key] = script end
function Widget:HookScript(key, script)
    self.hooks[key] = self.hooks[key] or {}
    self.hooks[key][#self.hooks[key] + 1] = script
end
function Widget:Fire(key, ...)
    if self.scripts[key] then self.scripts[key](self, ...) end
    local hooks = self.hooks[key]
    if hooks then
        for _, hook in ipairs(hooks) do hook(self, ...) end
    end
end
function Widget:Show()
    if self.shown then return end
    self.shown = true
    self:Fire("OnShow")
end
function Widget:Hide()
    if not self.shown then return end
    self.shown = false
    self:Fire("OnHide")
end
function Widget:IsShown() return self.shown end
function Widget:SetShown(shown) if shown then self:Show() else self:Hide() end end
function Widget:SetSize(width, height) self.width, self.height = width, height end
function Widget:SetWidth(width) self.width = width end
function Widget:SetHeight(height) self.height = height end
function Widget:GetSize() return self.width, self.height end
function Widget:GetWidth() return self.width end
function Widget:GetHeight() return self.height end
function Widget:SetPoint(...) self.points = { { ... } } end
function Widget:GetPoint(index) return unpack(self.points[index or 1]) end
function Widget:GetNumPoints() return #self.points end
function Widget:ClearAllPoints() self.points = {} end
function Widget:SetAllPoints(relative) self:SetPoint("ALL", relative) end
function Widget:SetFrameStrata(strata) self.strata = strata end
function Widget:GetFrameStrata() return self.strata end
function Widget:SetFrameLevel(level) self.level = level end
function Widget:GetFrameLevel() return self.level end
function Widget:SetClampedToScreen(on) self.clamped = on end
function Widget:EnableMouse(on) self.mouseClick, self.mouseMotion = on, on end
function Widget:EnableMouseWheel(on) self.mouseWheel = on end
function Widget:SetMouseClickEnabled(on) self.mouseClick = on end
function Widget:SetMouseMotionEnabled(on) self.mouseMotion = on end
function Widget:EnableKeyboard(on) self.keyboard = on end
function Widget:SetPropagateKeyboardInput(on) self.propagate = on end
function Widget:RegisterForClicks(...) self.clicks = { ... } end
function Widget:RegisterForDrag(...) self.drags = { ... } end
function Widget:SetHighlightTexture(path) self.highlight = path end
function Widget:SetPushedTexture(path) self.pushed = path end
function Widget:SetNormalTexture(path) self.normal = path end
function Widget:SetDisabledTexture(path) self.disabled = path end
function Widget:SetText(value) self.text = value end
function Widget:GetText() return self.text end
function Widget:SetJustifyH(value) self.justifyH = value end
function Widget:GetEffectiveScale() return self.scale end
function Widget:GetCenter()
    local point = self.points[1]
    if point and point[2] and point[2].GetCenter and point[1] == "CENTER" then
        local x, y = point[2]:GetCenter()
        return x + (point[4] or 0), y + (point[5] or 0)
    end
    return 0, 0
end
function Widget:CreateTexture()
    local texture = NewWidget(self)
    self.lastTexture = texture
    return texture
end
function Widget:CreateFontString(_, _, font)
    local fontString = NewWidget(self)
    fontString.font = font
    self.fontStrings[#self.fontStrings + 1] = fontString
    return fontString
end
function Widget:CreateMaskTexture() return NewWidget(self) end
function Widget:AddMaskTexture(mask) self.mask = mask end
function Widget:SetAtlas(atlas) self.atlas = atlas end
function Widget:SetTexture(path)
    self.texture = path
    if path == "Interface\\Icons\\Ability_Rogue_Sprint" then return false end
    return true
end
function Widget:SetVertexColor(...) self.vertexColor = { ... } end
function Widget:SetColorTexture(...) self.colorTexture = { ... } end
function Widget:SetTextColor(...) self.textColor = { ... } end
function Widget:SetAlpha() end
function Widget:SetIgnoreParentAlpha() end
function Widget:SetBackdrop(backdrop) self.backdrop = backdrop end
function Widget:SetBackdropColor(...) self.backdropColor = { ... } end
function Widget:SetBackdropBorderColor(...) self.backdropBorderColor = { ... } end
function Widget:OnBackdropSizeChanged() self.backdropResizes = (self.backdropResizes or 0) + 1 end

function CreateFrame(kind, name, parent, template)
    assert(kind == "Frame" or kind == "Button", kind)
    local frame = NewWidget(parent)
    frame.kind = kind
    frame.name = name
    frame.template = template
    if template == "DefaultPanelTemplate" then
        frame.Bg = frame:CreateTexture()
        frame.TopTileStreaks = frame:CreateTexture()
        local titleContainer = NewWidget(frame)
        titleContainer.TitleText = titleContainer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        frame.TitleContainer = titleContainer
        function frame:SetTitle(text)
            self.titleText = text
            self.TitleContainer.TitleText:SetText(text)
        end
        local nineSlice = NewWidget(frame)
        nineSlice.TopLeftCorner = nineSlice:CreateTexture()
        nineSlice.TopLeftCorner:SetSize(48, 54)
        nineSlice.TopLeftCorner:SetPoint("TOPLEFT", nineSlice, "TOPLEFT", -6, 6)
        nineSlice.TopRightCorner = nineSlice:CreateTexture()
        nineSlice.TopRightCorner:SetSize(48, 54)
        nineSlice.TopRightCorner:SetPoint("TOPRIGHT", nineSlice, "TOPRIGHT", 6, 6)
        nineSlice.BottomLeftCorner = nineSlice:CreateTexture()
        nineSlice.BottomLeftCorner:SetSize(48, 50)
        nineSlice.BottomLeftCorner:SetPoint("BOTTOMLEFT", nineSlice, "BOTTOMLEFT", -6, -6)
        nineSlice.BottomRightCorner = nineSlice:CreateTexture()
        nineSlice.BottomRightCorner:SetSize(48, 50)
        nineSlice.BottomRightCorner:SetPoint("BOTTOMRIGHT", nineSlice, "BOTTOMRIGHT", 6, -6)
        nineSlice.LeftEdge = nineSlice:CreateTexture()
        nineSlice.RightEdge = nineSlice:CreateTexture()
        frame.NineSlice = nineSlice
    end
    if name then _G[name] = frame end
    return frame
end

UIParent = NewWidget()
UIParent.scale = 1
function UIParent:GetCenter() return 500, 300 end

local tooltip = { lines = {} }
function tooltip:SetOwner(owner) self.owner = owner end
function tooltip:IsOwned(owner) return self.owner == owner end
function tooltip:SetText(text) self.lines = { text } end
function tooltip:AddLine(text) self.lines[#self.lines + 1] = text end
function tooltip:Show() self.shown = true end
function tooltip:Hide() self.shown, self.owner, self.lines = false, nil, {} end
GameTooltip = tooltip

local emotes = {}
function DoEmote(token)
    if token == "CRY" then error("blocked") end
    if token == "RUDE" then return false end
    emotes[#emotes + 1] = token
    return true
end

local cursorX, cursorY = 0, 0
function GetCursorPosition() return cursorX, cursorY end

assert(loadfile("SimpleTweaks.lua"))("SimpleTweaks")
assert(loadfile("SimpleTweaksEmoteCatalog.lua"))()
assert(loadfile("SimpleTweaksLocalization.lua"))()
assert(loadfile("SimpleTweaksUI.lua"))()
assert(loadfile("SimpleTweaksEmoteWheel.lua"))()

local ST = SimpleTweaks
SimpleTweaksDB = {}
for key, value in pairs(ST.DEFAULTS) do
    SimpleTweaksDB[key] = value
end

local seen = {}
assert(#ST.EMOTE_WHEELS == 3)
for _, wheelData in ipairs(ST.EMOTE_WHEELS) do
    assert(#wheelData.emotes == 12)
    assert(ST.GetUIString(wheelData.name) ~= wheelData.name)
    for _, emote in ipairs(wheelData.emotes) do
        assert(not seen[emote.token], emote.token)
        seen[emote.token] = true
        local label = ST.GetUIString("emote." .. emote.token)
        assert(label ~= "emote." .. emote.token and label ~= "")
    end
end

assert(ST.NormalizeEmoteWheelCount(nil) == 3)
assert(ST.NormalizeEmoteWheelCount(0) == 3 and ST.NormalizeEmoteWheelCount(4) == 3)
assert(ST.NormalizeEmoteWheelCount("2") == 2 and ST.GetEmoteWheelCount() == 3)
assert(ST.StepEmoteWheel(1, -1, 3) == 2)
assert(ST.StepEmoteWheel(2, 1, 3) == 1)
assert(ST.StepEmoteWheel(1, 1, 3) == 3)
assert(ST.StepEmoteWheel(1, -1, 1) == 1)
assert(ST.StepEmoteWheel(5, 0, 2) == 1)
assert(ST.StepEmoteWheel(1, -1, 4) == 2 and ST.StepEmoteWheel(1, 1, 4) == 4)
assert(ST.EmoteWheelSlotCount(1) == 20 and ST.EmoteWheelSlotCount(4) == 20)
for slot = 13, 20 do
    assert(ST.EmoteWheelTokens(1)[slot] == nil, "regular list extensions start empty")
end
ST.SetEmoteWheelSlot(1, 20, "BOW")
assert(ST.EmoteWheelTokens(1)[20] == "BOW", "regular lists store the twentieth item")
ST.ResetEmoteWheelLayout(1)
do
    local originalLayout = SimpleTweaksDB.emoteWheelLayout
    local sourceLayout = {}
    for wheelIndex, slots in pairs(originalLayout or {}) do
        sourceLayout[wheelIndex] = {}
        for slot, token in pairs(slots) do sourceLayout[wheelIndex][slot] = token end
    end
    for wheelIndex = 1, 3 do
        for slot = 1, 20 do ST.ClearEmoteWheelSlot(wheelIndex, slot) end
    end
    ST.SetEmoteWheelSlot(1, 1, "AGREE")
    ST.SetEmoteWheelSlot(1, 2, "HELLO")
    ST.SetEmoteWheelSlot(1, 3, "BYE")
    assert(ST.InsertEmoteWheelSlot(1, 2, "SAD"))
    local inserted = ST.EmoteWheelTokens(1)
    assert(inserted[1] == "AGREE" and inserted[2] == "SAD" and inserted[3] == "HELLO"
        and inserted[4] == "BYE", "catalog insertion shifts occupied rows toward a free slot after")
    assert(ST.InsertEmoteWheelSlot(1, 2, "DANCE"))
    inserted = ST.EmoteWheelTokens(1)
    assert(inserted[2] == "DANCE" and inserted[3] == "SAD" and inserted[4] == "HELLO"
        and inserted[5] == "BYE", "repeated insertion preserves stable order")

    ST.SetEmoteWheelSlot(2, 2, "AGREE")
    ST.SetEmoteWheelSlot(2, 3, "HELLO")
    ST.SetEmoteWheelSlot(2, 4, "BYE")
    for slot = 5, 20 do ST.SetEmoteWheelSlot(2, slot, "AGREE") end
    assert(ST.InsertEmoteWheelSlot(2, 4, "SAD"))
    inserted = ST.EmoteWheelTokens(2)
    assert(inserted[1] == "AGREE" and inserted[2] == "HELLO" and inserted[3] == "BYE"
        and inserted[4] == "SAD", "insertion with free space before shifts entries toward the gap")

    local filled = {}
    for index = 1, 20 do
        local emote = ST.EMOTE_CATALOG[index]
        filled[emote.id] = true
        ST.SetEmoteWheelSlot(3, index, emote.id)
    end
    local candidate
    for _, emote in ipairs(ST.EMOTE_CATALOG) do
        if not filled[emote.id] then candidate = emote.id; break end
    end
    local added, duplicateReason = ST.InsertEmoteWheelSlot(3, 10, ST.EMOTE_CATALOG[1].id)
    assert(not added and duplicateReason == "duplicate", "catalog insertion rejects duplicate IDs")
    local wasAdded, fullReason = ST.InsertEmoteWheelSlot(3, 10, candidate)
    assert(not wasAdded and fullReason == "full", "catalog insertion rejects a full list without replacement")
    SimpleTweaksDB.emoteWheelLayout = next(sourceLayout) and sourceLayout or nil
end
assert(not ST.EmoteWheelFavoritesEnabled() and ST.EmotePageWheel(1) == 1)
assert(ST.PerformEmote("WAVE") and emotes[#emotes] == "WAVE")
assert(not ST.PerformEmote("RUDE") and not ST.PerformEmote("CRY") and not ST.PerformEmote(""))

ST.UpdateEmoteWheelButton()
assert(SimpleTweaksEmoteWheelButton == nil and SimpleTweaksEmoteWheel == nil)
ST.ToggleEmoteWheel()
assert(SimpleTweaksEmoteWheel == nil, "a disabled wheel stays closed")

SimpleTweaksDB.emoteWheel = true
ST.SetEmoteWheelEnabled(true)
local button = assert(SimpleTweaksEmoteWheelButton)
assert(button:IsShown() and button.points[1][4] == 340 and button.points[1][5] == 40)
assert(button.normal == nil and button.children[1].atlas == "UI-HUD-Minimap-Frame-Cycle")
assert(SimpleTweaksEmoteWheel == nil)

ST.ToggleEmoteWheel()
local wheel = assert(SimpleTweaksEmoteWheel)
assert(wheel:IsShown() and wheel.strata == "HIGH" and wheel.mouseClick == false and wheel.mouseWheel)
assert(#wheel.slices == 12)
local first = wheel.slices[1]
assert(math.abs(first.points[1][4]) > 8, "the first emote sits in the gap beside the top spoke")
assert(first.points[1][5] > 55 and first.points[1][5] < 90)
assert(first.icon.texture:find("Emotes\\wave.tga", 1, true), first.icon.texture)
local waveFile = assert(io.open("Media/Emotes/wave.tga", "rb"))
waveFile:close()
local rimFile = assert(io.open("Media/Wheel/wheel_rim.tga", "rb"))
rimFile:close()
local function HasWheelTexture(name)
    for _, child in ipairs(wheel.children) do
        if type(child.texture) == "string" and child.texture:find(name, 1, true) then
            return true
        end
    end
end
assert(HasWheelTexture("wheel_disc.tga") and HasWheelTexture("wheel_rim.tga") and HasWheelTexture("wheel_lines.tga"))
assert(wheel.slices[2].points[1][4] > 0)
assert(wheel.title.text == "Sozial" and wheel.hub.numberText.text == "1")
assert(wheel.title.points[1][1] == "BOTTOM" and wheel.title.points[1][3] == "TOP" and wheel.title.points[1][5] > 0)
assert(wheel.hub:IsShown())
local arrows = {}
for _, child in ipairs(wheel.children) do
    if child.wheelDelta then arrows[#arrows + 1] = child end
end
assert(#arrows == 2 and arrows[1]:IsShown() and arrows[2]:IsShown())
assert(arrows[1].points[1][4] == 0 and arrows[1].points[1][5] == 108)
assert(arrows[2].points[1][4] == 0 and arrows[2].points[1][5] == -108)
assert(arrows[1].children[1].texture:find("chevron.tga", 1, true))

first:Fire("OnEnter")
assert(tooltip.owner == first and tooltip.lines[1] == "Winken" and tooltip.lines[2] == "/wave")
assert(wheel.title.text == "Sozial" and wheel.hub.numberText.text == "1")
SimpleTweaksDB.emoteWheelNamesOnly = true
first:Fire("OnEnter")
assert(tooltip.lines[1] == "Winken" and tooltip.lines[2] == nil)
assert(wheel.hub.numberText.text == "1")
SimpleTweaksDB.emoteWheelNamesOnly = false
first:Fire("OnEnter")
assert(tooltip.lines[2] == "/wave")
first:Fire("OnLeave")
assert(not tooltip.shown and wheel.title.text == "Sozial")

wheel:Fire("OnMouseWheel", -1)
assert(ST.GetEmoteWheelPage() == 2 and wheel.title.text == "Ausdruck" and wheel.hub.numberText.text == "2")
wheel.slices[1]:Fire("OnClick")
assert(emotes[#emotes] == "LAUGH" and not wheel:IsShown())

ST.OpenEmoteWheel()
arrows[1]:Fire("OnClick")
assert(ST.GetEmoteWheelPage() == 1 and wheel:IsShown() and wheel.title.text == "Sozial")
wheel.hub:Fire("OnClick")
assert(not wheel:IsShown())

ST.SetEmoteWheelCount(1)
ST.OpenEmoteWheel()
assert(not arrows[1]:IsShown() and not arrows[2]:IsShown())
ST.CycleEmoteWheel(-1)
assert(ST.GetEmoteWheelPage() == 1 and wheel.hub.numberText.text == "1")
ST.SetEmoteWheelCount(2)
assert(ST.GetEmoteWheelPage() == 1 and arrows[1]:IsShown() and wheel.hub.numberText.text == "1")
ST.CycleEmoteWheel(-1)
ST.CycleEmoteWheel(-1)
assert(ST.GetEmoteWheelPage() == 1, "two wheels wrap around")
ST.SetEmoteWheelCount(3)
ST.CycleEmoteWheel(1)
assert(ST.GetEmoteWheelPage() == 3)
ST.SetEmoteWheelCount(1)
assert(ST.GetEmoteWheelPage() == 1 and wheel.hub.numberText.text == "1")
ST.SetEmoteWheelCount(3)
assert(ST.GetEmoteWheelPage() == 1 and wheel.title.text == "Sozial")

button:Fire("OnEnter")
assert(tooltip.lines[1] == "Emote-Rad" and tooltip.lines[5] == "Aktuelles Rad: Sozial")
assert(tooltip.lines[6] == "Taste halten: Rad am Cursor, loslassen benutzt das Emote")
SimpleTweaksDB.emoteWheelHideButtonTooltip = true
ST.RefreshEmoteWheelLocale()
assert(not tooltip.shown)
button:Fire("OnEnter")
assert(not tooltip.shown, "the button tooltip stays hidden")
SimpleTweaksDB.emoteWheelHideButtonTooltip = false
button:Fire("OnEnter")
assert(tooltip.lines[1] == "Emote-Rad")
ST.SetUILocale("enUS")
assert(wheel.title.text == "Social" and tooltip.lines[1] == "Emote wheel")
assert(tooltip.lines[5] == "Current wheel: Social")
assert(tooltip.lines[6] == "Hold the key: wheel at the cursor, release uses the emote")
assert(BINDING_NAME_SIMPLETWEAKS_TOGGLE_EMOTE_WHEEL == "Hold emote wheel")
ST.SetUILocale("deDE")
assert(wheel.title.text == "Sozial")
assert(BINDING_NAME_SIMPLETWEAKS_TOGGLE_EMOTE_WHEEL == "Emote-Rad halten")
ST.SetEmoteWheelName(1, " Freunde ")
assert(wheel.title.text == "Freunde" and ST.EmoteWheelName(1) == "Freunde")
ST.SetUILocale("enUS")
assert(wheel.title.text == "Freunde")
ST.SetEmoteWheelName(1, "")
assert(wheel.title.text == "Social")
ST.SetUILocale("deDE")
assert(wheel.title.text == "Sozial")

local centerX, centerY = button:GetCenter()
cursorX, cursorY = centerX, centerY
button:Fire("OnDragStart")
cursorX, cursorY = centerX + 25, centerY - 10
button:Fire("OnUpdate")
assert(SimpleTweaksDB.emoteWheelX == 365 and SimpleTweaksDB.emoteWheelY == 30)
assert(button.points[1][4] == 365 and button.points[1][5] == 30)
assert(wheel.points[1][2] == button, "the open wheel stays on the trigger")
button:Fire("OnDragStop")
assert(button.scripts.OnUpdate == nil)
ST.ResetEmoteWheelPosition()
assert(SimpleTweaksDB.emoteWheelX == 340 and SimpleTweaksDB.emoteWheelY == 40)
assert(button.points[1][4] == 340 and button.points[1][5] == 40)

local listener
for _, frame in ipairs(frames) do
    if frame.owner == wheel and frame.template == "InsecureKeyboardInputPropagatorTemplate" and frame.scripts.OnKeyDown then
        listener = frame
    end
end
assert(listener and listener:IsShown())
listener:Fire("OnKeyDown", "ESCAPE")
assert(not wheel:IsShown() and not listener:IsShown())

SimpleTweaksDB.emoteWheel = false
ST.SetEmoteWheelEnabled(false)
assert(not button:IsShown() and not wheel:IsShown())
ST.ToggleEmoteWheel()
ST.EmoteWheelKey("down")
assert(not wheel:IsShown())
SimpleTweaksDB.emoteWheel = true
ST.SetEmoteWheelEnabled(true)
assert(button:IsShown() and not wheel:IsShown())

local before = #emotes
cursorX, cursorY = 900, 480
ST.EmoteWheelKey("down")
assert(wheel:IsShown() and wheel.points[1][2] == UIParent)
assert(wheel.points[1][4] == 400 and wheel.points[1][5] == 180)
assert(ST.EmoteSlotAtCursor() == nil, "the cursor starts on the hub")
ST.EmoteWheelKey("up")
assert(not wheel:IsShown() and #emotes == before, "release on the hub cancels")

cursorX, cursorY = 700, 420
ST.EmoteWheelKey("down")
assert(wheel.points[1][4] == 200 and wheel.points[1][5] == 120)
local wheelX, wheelY = wheel:GetCenter()
local slotX, slotY = wheel.slices[1]:GetCenter()
cursorX, cursorY = slotX, slotY
assert(ST.EmoteSlotAtCursor() == 1)
ST.EmoteWheelKey("up")
assert(not wheel:IsShown() and emotes[#emotes] == "WAVE")

ST.OpenEmoteWheel()
assert(wheel.points[1][2] == button, "a click still opens the wheel on the trigger")
ST.CloseEmoteWheel()
local quiet = #emotes
ST.EmoteWheelKey("up")
assert(not wheel:IsShown() and #emotes == quiet, "key up after close does not cast")

cursorX, cursorY = 800, 500
ST.EmoteWheelKey("down")
wheelX, wheelY = wheel:GetCenter()
slotX, slotY = wheel.slices[4]:GetCenter()
cursorX, cursorY = slotX, slotY
assert(ST.EmoteSlotAtCursor() == 4)
ST.EmoteWheelKey("up")
assert(emotes[#emotes] == "CHEER")

cursorX, cursorY = 640, 360
ST.EmoteWheelKey("down")
wheelX, wheelY = wheel:GetCenter()
cursorX, cursorY = wheelX, wheelY + 200
assert(ST.EmoteSlotAtCursor() == nil)
local outside = #emotes
ST.EmoteWheelKey("up")
assert(not wheel:IsShown() and #emotes == outside, "release outside the disc cancels")

ST.OpenEmoteWheel()
ST.SwapEmoteWheelSlots(1, 1, 4)
assert(wheel.slices[1].icon.texture:find("cheer.tga", 1, true), wheel.slices[1].icon.texture)
wheel.slices[1]:Fire("OnClick")
assert(emotes[#emotes] == "CHEER" and not wheel:IsShown())
ST.ResetEmoteWheelLayout(1)
assert(ST.EmoteWheelTokens(1)[1] == "WAVE" and ST.EmoteWheelTokens(1)[4] == "CHEER")

SimpleTweaksDB.emoteWheelShowButton = false
ST.UpdateEmoteWheelButton()
assert(not button:IsShown(), "the click button can be hidden")
ST.EmoteWheelKey("down")
assert(wheel:IsShown(), "the key still opens the wheel without the button")
ST.EmoteWheelKey("up")
assert(not wheel:IsShown() and not button:IsShown())
SimpleTweaksDB.emoteWheelShowButton = true
ST.UpdateEmoteWheelButton()
assert(button:IsShown())

ST.SetEmoteWheelStyle("list")
assert(ST.GetEmoteWheelStyle() == "list")
cursorX, cursorY = 900, 480
ST.EmoteWheelKey("down")
local list = assert(SimpleTweaksEmoteList)
assert(list:IsShown() and not wheel:IsShown())
assert(list.template == "DefaultPanelTemplate" and list.nativePanel,
    "the in-game emote list uses the classic DefaultPanelTemplate WoW frame")
assert(list.Bg and list.Bg.colorTexture
    and list.Bg.colorTexture[1] == 0.06 and list.Bg.colorTexture[2] == 0.045
    and list.Bg.colorTexture[3] == 0.03 and list.Bg.colorTexture[4] == 0.9,
    "the in-game emote list restores the original panel background color and alpha")
assert(list.TopTileStreaks and not list.TopTileStreaks:IsShown(),
    "DefaultPanelTemplate top tile streaks stay hidden")
assert(list.titleText == "Sozial" and list.TitleContainer.TitleText.text == "Sozial"
    and list.TitleContainer.TitleText.textColor[1] == 1
    and list.TitleContainer.TitleText.textColor[2] == 0.82
    and list.TitleContainer.TitleText.textColor[3] == 0.15
    and list.divider == nil,
    "the in-game emote list uses the separate native title bar instead of an inline divider")
assert(list:GetHeight() == 28 + 12 * 22 + 10)
local function PointAtListRow(index)
    local centerX, centerY = list:GetCenter()
    local top = centerY + list:GetHeight() / 2
    local scale = list:GetEffectiveScale()
    cursorX = centerX * scale
    cursorY = (top - 28 - (index - 0.5) * 22) * scale
end
PointAtListRow(1)
assert(ST.EmoteSlotAtCursor() == 1)
ST.SetEmoteWheelSlot(1, 20, "BOW")
ST.RefreshEmoteWheel()
assert(list:GetHeight() == 28 + 13 * 22 + 10, "the list expands to show a twentieth-slot emote")
PointAtListRow(13)
assert(ST.EmoteSlotAtCursor() == 20, "the final indexed list item remains selectable")
ST.EmoteWheelKey("up")
assert(not list:IsShown() and emotes[#emotes] == "BOW", "holding the final list row performs its emote")
ST.ClearEmoteWheelSlot(1, 20)
ST.EmoteWheelKey("down")
PointAtListRow(1)
local textRow
for _, child in ipairs(list.children) do
    if child.slot == 1 then
        textRow = child
    end
end
assert(textRow and textRow.icon:IsShown())
assert(textRow.highlight and textRow.highlight.colorTexture
    and textRow.highlight.colorTexture[1] == 1
    and textRow.highlight.colorTexture[2] == 0.82
    and textRow.highlight.colorTexture[3] == 0.15
    and textRow.highlight.colorTexture[4] == 0.28,
    "the row hover highlight keeps the original warm gold wash")
list:Fire("OnUpdate")
assert(textRow.highlight:IsShown(), "hovering row 1 shows its highlight")
assert(select(2, textRow.label:GetPoint()) == textRow.icon)
SimpleTweaksDB.emoteWheelHideListIcons = true
ST.RefreshEmoteWheel()
assert(not textRow.icon:IsShown() and select(2, textRow.label:GetPoint()) == textRow)
SimpleTweaksDB.emoteWheelHideListIcons = false
ST.RefreshEmoteWheel()
assert(textRow.icon:IsShown())
ST.SetEmoteListLabel(1, "WAVE", "Winke")
ST.RefreshEmoteWheel()
assert(textRow.label.text == "Winke", "custom list labels remain supported on the classic list")
textRow:Fire("OnEnter")
assert(tooltip.lines[1] == "Winke" and tooltip.lines[2] == "/wave")
SimpleTweaksDB.emoteWheelNamesOnly = true
textRow:Fire("OnEnter")
assert(tooltip.lines[1] == "Winke" and tooltip.lines[2] == nil)
SimpleTweaksDB.emoteWheelNamesOnly = false
textRow:Fire("OnLeave")
ST.SetEmoteListLabel(1, "WAVE", "")
ST.RefreshEmoteWheel()
assert(textRow.label.text == "Winken")
ST.EmoteWheelKey("up")
assert(not list:IsShown() and emotes[#emotes] == "WAVE")
cursorX, cursorY = 900, 480
ST.EmoteWheelKey("down")
cursorX, cursorY = 0, 0
ST.EmoteWheelKey("up")
assert(not list:IsShown() and emotes[#emotes] == "WAVE", "release outside the list cancels")
local untouched = #emotes
ST.OpenEmoteWheel()
local dismiss = assert(SimpleTweaksEmoteListDismiss)
assert(list:IsShown() and dismiss:IsShown() and dismiss:GetFrameLevel() < list:GetFrameLevel())
ST.ToggleEmoteWheel()
assert(not list:IsShown() and not dismiss:IsShown(), "toggling in list mode closes the open list")
ST.OpenEmoteWheel()
assert(list:IsShown() and dismiss:IsShown())
dismiss:Fire("OnClick")
assert(not list:IsShown() and not dismiss:IsShown() and #emotes == untouched, "a click outside the list closes it")
ST.OpenEmoteWheel()
textRow:Fire("OnClick")
assert(not list:IsShown() and not dismiss:IsShown() and emotes[#emotes] == "WAVE")
ST.SetEmoteWheelStyle("wheel")
cursorX, cursorY = 900, 480
ST.EmoteWheelKey("down")
assert(wheel:IsShown() and not list:IsShown())
cursorX, cursorY = 0, 0
ST.EmoteWheelKey("up")

ST.SetEmoteWheelFavorites(true)
assert(ST.EmoteWheelFavoritesEnabled() and ST.GetEmoteWheelPage() == 2 and ST.EmotePageWheel(1) == 4)
ST.CycleEmoteWheel(1)
assert(ST.GetEmoteWheelPage() == 1 and ST.EmoteWheelName(4) == "Favoriten")
ST.SetEmoteWheelSlot(4, 1, "DANCE")
ST.SetEmoteWheelSlot(4, 13, "BOW")
ST.SetEmoteWheelStyle("list")
cursorX, cursorY = 900, 480
local beforeFavorites = #emotes
ST.EmoteWheelKey("down")
-- Mock NineSlice corners: top reach (54 - 6 = 48) + bottom reach (50 - 6 = 44) + margin (4) = 96.
assert(list:IsShown() and list:GetHeight() == 96,
    "short two-emote lists keep enough height for DefaultPanelTemplate NineSlice corners")
PointAtListRow(1)
assert(ST.EmoteSlotAtCursor() == 1)
PointAtListRow(2)
assert(ST.EmoteSlotAtCursor() == 13)
PointAtListRow(3)
assert(ST.EmoteSlotAtCursor() == nil, "empty padding below short lists does not trigger a slot")
cursorX, cursorY = 0, 0
ST.EmoteWheelKey("up")
assert(not list:IsShown() and #emotes == beforeFavorites, "release outside the favorites list cancels")

ST.ClearEmoteWheelSlot(4, 13)
cursorX, cursorY = 900, 480
ST.EmoteWheelKey("down")
assert(list:IsShown() and list:GetHeight() == 96,
    "a single-emote list stays tall enough for its NineSlice borders so corners never protrude")
PointAtListRow(1)
assert(ST.EmoteSlotAtCursor() == 1, "the single emote row is selectable")
PointAtListRow(2)
assert(ST.EmoteSlotAtCursor() == nil, "padding under the single emote row stays non-interactive")
PointAtListRow(1)
ST.EmoteWheelKey("up")
assert(not list:IsShown() and emotes[#emotes] == "DANCE", "releasing on the single emote performs it")

-- Verify fallback floor when NineSlice corner metrics are unavailable on a native panel.
local savedNineSlice = list.NineSlice
list.NineSlice = nil
list.minNineSliceHeight = nil
cursorX, cursorY = 900, 480
ST.EmoteWheelKey("down")
assert(list:IsShown() and list:GetHeight() == 120,
    "without inspectable NineSlice corners a native single-emote list falls back to 120px")
cursorX, cursorY = 0, 0
ST.EmoteWheelKey("up")
list.NineSlice = savedNineSlice
list.minNineSliceHeight = nil

ST.ResetEmoteWheelLayout(4)
cursorX, cursorY = 900, 480
ST.EmoteWheelKey("down")
assert(list:IsShown() and list:GetHeight() == 96,
    "an empty list also keeps enough height for its DefaultPanelTemplate frame")
cursorX, cursorY = 0, 0
ST.EmoteWheelKey("up")
ST.SetEmoteWheelSlot(4, 1, "DANCE")
ST.SetEmoteWheelSlot(4, 13, "BOW")
ST.SetEmoteWheelStyle("wheel")
ST.OpenEmoteWheel()
assert(wheel:IsShown() and wheel.title.text == "Favoriten" and wheel.hub.numberText.text == "1")
assert(wheel.slices[1]:IsShown() and not wheel.slices[2]:IsShown(), "the wheel keeps the first twelve favorites")
ST.CloseEmoteWheel()
ST.SetEmoteWheelFavorites(false)
assert(not ST.EmoteWheelFavoritesEnabled() and ST.GetEmoteWheelPage() == 1 and ST.EmotePageWheel(1) == 1)
ST.ResetEmoteWheelLayout(4)

assert(#ST.EMOTE_CATALOG == 287)
local seenCatalog = {}
ST.SetUILocale("deDE")
for _, emote in ipairs(ST.EMOTE_CATALOG) do
    assert(not seenCatalog[emote.id], emote.id)
    seenCatalog[emote.id] = true
    local resolved = ST.EmoteByToken(emote.id)
    assert(resolved and resolved.id == emote.id and resolved.token == emote.token, emote.id)
    local label = ST.GetUIString("emote." .. emote.id)
    assert(label ~= "emote." .. emote.id and label ~= "", emote.id)
end
ST.SetUILocale("enUS")
for _, emote in ipairs(ST.EMOTE_CATALOG) do
    local label = ST.GetUIString("emote." .. emote.id)
    assert(label ~= "emote." .. emote.id and label ~= "", emote.id)
end
ST.SetUILocale("deDE")
assert(ST.GetUIString("emote.ABSENT") == "Abwesend")
assert(ST.EmoteByToken("AGREE").icon:find("agree.tga", 1, true))
assert(ST.EmoteByToken("JEALOUS").icon == nil)
assert(ST.EmoteByToken("BLOOD").token == "BLEED" and ST.EmoteByToken("BLEED").id == "BLEED")
assert(ST.EmoteByToken("FORTHEALLIANCE") == nil and ST.EmoteByToken("HUZZAH") == nil)
assert(ST.EmoteByToken("YAWN").icon:find("sleepy.tga", 1, true), "the built-in yawn icon stays")
ST.SetUILocale("enUS")
assert(ST.GetUIString("emote.ABSENT") == "Absent")
ST.SetUILocale("deDE")
ST.SetEmoteWheelSlot(1, 1, "WAVE")
ST.SetEmoteListLabel(1, "WAVE", " Nur Anzeige ")
assert(ST.EmoteListLabel(1, "WAVE") == "Nur Anzeige" and ST.EmoteWheelTokens(1)[1] == "WAVE"
    and ST.EmoteLabel(ST.EmoteByToken("WAVE")) == "Winken",
    "a list label replaces only the displayed name")
ST.SetEmoteListLabel(2, "WAVE", "Andere Liste")
assert(ST.EmoteListLabel(2, "WAVE") == "Andere Liste" and ST.EmoteListLabel(1, "WAVE") == "Nur Anzeige",
    "each list keeps its own display name")
ST.ClearEmoteWheelSlot(1, 1)
assert(ST.EmoteListLabel(1, "WAVE") == "Winken", "removing the entry drops its list label")
ST.ResetEmoteWheelLayout(1)
assert(ST.EmoteListLabel(2, "WAVE") == "Andere Liste", "resetting one list leaves the other label")
ST.ResetEmoteWheelLayout(2)
assert(ST.EmoteListLabel(2, "WAVE") == "Winken")
ST.ResetEmoteWheelLayout(1)
ST.ClearEmoteWheelSlot(1, 1)
assert(ST.EmoteWheelTokens(1)[1] == nil and ST.EmoteWheelTokens(1)[2] == "BOW")
ST.SetEmoteWheelSlot(1, 3, "WAVE")
assert(ST.EmoteWheelTokens(1)[1] == nil and ST.EmoteWheelTokens(1)[3] == "WAVE", "a cleared slot stays empty")
ST.ResetEmoteWheelLayout(1)
assert(ST.EmoteWheelTokens(1)[1] == "WAVE")
ST.SetEmoteWheelSlot(1, 12, "BLOOD")
assert(ST.EmoteWheelTokens(1)[12] == "BLOOD")
ST.OpenEmoteWheel()
assert(not wheel.slices[12].icon:IsShown())
wheel.slices[12]:Fire("OnClick")
assert(emotes[#emotes] == "BLEED" and not wheel:IsShown())
ST.ResetEmoteWheelLayout(1)
assert(ST.EmoteWheelTokens(1)[12] == "DANCE")

print("emote wheel count, paging, activation, drag, locale, escape, and hold passed")
