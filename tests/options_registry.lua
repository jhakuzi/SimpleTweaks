local frames = {}
local fallbackPanel = false
local fallbackSearch = false
local fallbackDropdown = false
local Widget = {}
local function noOp() end
for _, method in ipairs({
    "SetMovable", "EnableMouse", "StartMoving", "StopMovingOrSizing",
    "SetFontObject", "SetNormalFontObject",
    "SetAllPoints", "SetBackdropColor", "SetBackdropBorderColor", "SetTexture",
    "SetTextInsets",
}) do
    Widget[method] = noOp
end
function Widget:SetTextColor(...) self.textColor = { ... } end
function Widget:SetColorTexture(...) self.color = { ... } end
function Widget:SetTexture(path) self.texture = path end

local function NewWidget(owner, template)
    return setmetatable({
        owner = owner, template = template, scripts = {}, hooks = {}, events = {}, shown = true, points = {},
        fontStrings = {}, width = 0, height = 0,
    }, { __index = Widget })
end

function Widget:SetScript(event, handler) self.scripts[event] = handler end
function Widget:HookScript(event, handler)
    if not self.hooks[event] then self.hooks[event] = {} end
    table.insert(self.hooks[event], handler)
end
function Widget:Fire(event, ...)
    if self.scripts[event] then self.scripts[event](self, ...) end
    for _, hook in ipairs(self.hooks[event] or {}) do hook(self, ...) end
end
function Widget:RegisterEvent(event) self.events[event] = true end
function Widget:UnregisterEvent(event) self.events[event] = nil end
function Widget:SetPoint(...)
    self.point = { ... }
    self.points[self.point[1]] = self.point
end
function Widget:ClearAllPoints() self.point = nil; self.points = {} end
function Widget:GetParent() return self.owner end
function Widget:GetName() return self.name end
function Widget:GetLeft()
    if self.testBounds then return self.testBounds.left end
    local point = self.point
    if point and point[1] == "TOPLEFT" and point[3] == "BOTTOMLEFT" then return point[4] end
    if point and point[1] == "CENTER" then return (UIParent.width - self.width) / 2 end
end
function Widget:GetRight()
    if self.testBounds then return self.testBounds.right end
end
function Widget:GetTop()
    if self.testBounds then return self.testBounds.top end
    local point = self.point
    if point and point[1] == "TOPLEFT" and point[3] == "BOTTOMLEFT" then return point[5] end
    if point and point[1] == "CENTER" then return (UIParent.height + self.height) / 2 end
end
function Widget:GetBottom()
    if self.testBounds then return self.testBounds.bottom end
    if self.bottom ~= nil then return self.bottom end
end
function Widget:SetClampedToScreen(value) self.clamped = value end
function Widget:IsClampedToScreen() return self.clamped end
function Widget:RegisterForDrag(...)
    self.registeredDrag = { ... }
end
function Widget:SetHitRectInsets(...) self.hitInsets = { ... } end
function Widget:SetJustifyH(value) self.justifyH = value end
function Widget:RegisterForClicks(...) self.registeredClicks = { ... } end
function Widget:AddLine(value) self.lines = self.lines or {}; self.lines[#self.lines + 1] = value end
function Widget:SetText(value)
    self.text = value
    if self.Text then self.Text:SetText(value) end
    self:Fire("OnTextChanged")
end
function Widget:GetText() return self.text or "" end
function Widget:SetAutoFocus(on) self.autoFocus = on end
function Widget:SetMaxLetters(value) self.maxLetters = value end
function Widget:ClearFocus() self.focused = false end
function Widget:SetFocus() self.focused = true end
function Widget:HighlightText() self.highlighted = true end
function Widget:SetTitle(value) self.title = value end
function Widget:SetBackdrop(value) self.backdrop = value end
function Widget:SetChecked(value) self.checked = value end
function Widget:GetChecked() return self.checked end
function Widget:GetFrameLevel() return self.frameLevel or 1 end
function Widget:SetFrameLevel(level) self.frameLevel = level end
function Widget:SetFrameStrata(strata) self.strata = strata end
function Widget:GetFrameStrata() return self.strata or "MEDIUM" end
function Widget:SetSize(width, height)
    if self.width == width and self.height == height then return end
    self.width, self.height = width, height
    self:Fire("OnSizeChanged", width, height)
end
function Widget:StartMoving() self.moving = true end
function Widget:SetWidth(width) self:SetSize(width, self.height) end
function Widget:SetHeight(height) self:SetSize(self.width, height) end
function Widget:GetSize() return self.width, self.height end
function Widget:GetWidth() return self.width end
function Widget:GetHeight() return self.height end
function Widget:GetEffectiveScale() return self.scale or 1 end
function Widget:GetFontString() return self.Text end
function Widget:SetFontString(fontString) self.Text = fontString end
function Widget:SetHighlightTexture(texture) self.highlightTexture = texture end
function Widget:SetWordWrap(wrap) self.wordWrap = wrap end
function Widget:GetStringHeight()
    local text = self:GetText():gsub("[\128-\191]", "")
    local small = self.font == "GameFontHighlightSmall" or self.font == "GameFontNormalSmall"
    local glyphWidth, lineHeight = small and 6 or 7, small and 11 or 13
    local columns = self.wordWrap and math.max(1, math.floor(self.width / glyphWidth)) or math.huge
    local length, lines = 0, 1
    for word in text:gmatch("%S+") do
        if length > 0 and length + 1 + #word > columns then length, lines = 0, lines + 1 end
        length = length == 0 and #word or length + 1 + #word
    end
    return lines * lineHeight
end
function Widget:SetNormalTexture(texture) self.normalTexture = texture end
function Widget:SetPushedTexture(texture) self.pushedTexture = texture end
function Widget:SetResizable(resizable) self.resizable = resizable end
function Widget:SetResizeBounds(minWidth, minHeight, maxWidth, maxHeight)
    self:SetMinResize(minWidth, minHeight)
    self:SetMaxResize(maxWidth, maxHeight)
end
function Widget:SetMinResize(width, height) self.minWidth, self.minHeight = width, height end
function Widget:SetMaxResize(width, height) self.maxWidth, self.maxHeight = width, height end
function Widget:StartSizing(point, alwaysStartFromMouse)
    assert(self.resizable)
    assert(self.clamped == false and #self.registeredDrag == 0)
    assert(self.point and self.point[1] == "TOPLEFT" and self.point[2] == UIParent and self.point[3] == "BOTTOMLEFT")
    self.sizing, self.alwaysStartFromMouse = point, alwaysStartFromMouse
end
function Widget:StopMovingOrSizing() self.sizing = nil end
function Widget:ResizeTo(width, height)
    assert(self.sizing == "BOTTOMRIGHT")
    self:SetSize(math.max(self.minWidth, math.min(self.maxWidth, width)),
        math.max(self.minHeight, math.min(self.maxHeight, height)))
end
function Widget:SetVertexColor(...) self.vertexColor = { ... } end
function Widget:SetEnabled(on) self.enabled = on end
function Widget:EnableKeyboard(on) self.keyboard = on end
function Widget:SetPropagateKeyboardInput(on)
    assert(not InCombatLockdown(), "SetPropagateKeyboardInput is protected in combat")
    self.propagate = on
    self.propagateCalls = (self.propagateCalls or 0) + 1
end
function Widget:Raise() self.raised = true end
function Widget:IsShown() return self.shown end
function Widget:SetShown(shown)
    if shown then self:Show() else self:Hide() end
end
function Widget:LockHighlight() self.selected = true end
function Widget:UnlockHighlight() self.selected = false end
function Widget:EnableMouseWheel(on) self.mouseWheel = on end
function Widget:SetScrollChild(child) self.scrollChild = child end
function Widget:UpdateScrollChildRect()
    self.scrollRange = math.max(0, self.scrollChild.height - self.height)
    self:SetVerticalScroll(self.offset or 0)
end
function Widget:SetVerticalScroll(offset)
    self.offset = math.min(offset, self.scrollRange)
    self:Fire("OnVerticalScroll", self.offset)
end
function Widget:GetVerticalScroll()
    return self.offset or 0
end
function Widget:GetVerticalScrollRange()
    return self.scrollRange or 0
end
function Widget:SetupMenu(generator)
    local choices = {}
    generator(self, { CreateRadio = function(_, label, isSelected, select, value)
        choices[#choices + 1] = { label = label, isSelected = isSelected, select = select, value = value }
    end })
    self.choices = choices
    self:SignalUpdate()
end
function Widget:SignalUpdate()
    for _, choice in ipairs(self.choices) do
        if choice.isSelected(choice.value) then self:SetText(choice.label) end
    end
end
function Widget:CloseMenu() self.menuOpen = false end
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
function Widget:CreateFontString(_, _, font)
    local fontString = NewWidget(self)
    fontString.font = font
    table.insert(self.fontStrings, fontString)
    return fontString
end
function Widget:CreateTexture()
    local texture = NewWidget(self)
    self.lastTexture = texture
    return texture
end
function Widget:Click(button)
    assert(self.enabled ~= false, "clicking a disabled widget")
    if self.template == "UICheckButtonTemplate" then self:SetChecked(not self:GetChecked()) end
    self.scripts.OnClick(self, button)
end

function CreateFrame(_, name, owner, template)
    if fallbackPanel and template == "DefaultPanelTemplate" then error("template unavailable") end
    if fallbackSearch and template == "SearchBoxTemplate" then error("template unavailable") end
    if fallbackDropdown and template == "WowStyle1DropdownTemplate" then error("template unavailable") end
    local frame = NewWidget(owner, template)
    frame.name = name
    if template == "GameMenuButtonTemplate" or template == "UICheckButtonTemplate" then
        frame.Text = NewWidget(frame)
        frame.Text.font = "GameFontNormalSmall"
        if template == "UICheckButtonTemplate" then frame:SetSize(28, 28) end
    end
    if template == "SearchBoxTemplate" then
        frame.Instructions = NewWidget(frame)
        frame.clearButton = NewWidget(frame)
        frame.clearButton:SetScript("OnClick", function() frame:SetText(""); frame:ClearFocus() end)
        frame:SetScript("OnTextChanged", function(self) self.Instructions:SetShown(self:GetText() == "") end)
    elseif template == "UIPanelScrollFrameTemplate" then
        frame.ScrollBar = NewWidget(frame)
    end
    if name then _G[name] = frame end
    frames[#frames + 1] = frame
    return frame
end

GameTooltip = NewWidget()
function GameTooltip:SetOwner(owner) self.target = owner end
function GameTooltip:IsOwned(owner) return self:IsShown() and self.target == owner end
GameTooltip:Hide()

local function NewPicker(modern)
    local picker = NewWidget()
    picker:Hide()
    picker:SetFrameStrata("DIALOG")
    function picker:SetSampleColor(r, g, b) self.r, self.g, self.b = r, g, b end
    function picker:GetColorRGB() return self.r, self.g, self.b end
    function picker:SetSampleAlpha(a) self.slider = modern and a or 1 - a end
    picker:SetScript("OnShow", function(self)
        self.slider = self.opacity
        self.opacityFunc()
    end)
    if modern then
        function picker:GetColorAlpha() return self.slider end
        function picker:SetupColorPickerAndShow(info)
            self.swatchFunc, self.opacityFunc, self.cancelFunc = info.swatchFunc, info.opacityFunc, info.cancelFunc
            self.hasOpacity, self.opacity = info.hasOpacity, info.opacity
            self.previousValues = { r = info.r, g = info.g, b = info.b, a = info.opacity }
            self:SetSampleColor(info.r, info.g, info.b)
            self.swatchFunc()
            self:Show()
        end
    else
        function picker:SetColorRGB(r, g, b)
            self:SetSampleColor(r, g, b)
            self.func()
        end
    end
    return picker
end

local action = "SIMPLETWEAKS_CLEAN_SCREENSHOT"
local emoteAction = "SIMPLETWEAKS_TOGGLE_EMOTE_WHEEL"
local context = {}
local keys = { "F1", "F2" }
local emoteKeys = { "F8" }
local savedBindings = 0
local failSaveCount, failSetKey = 0, nil
local inCombat = false
local function BindingBucket(binding)
    if binding == emoteAction then return emoteKeys end
    if binding == action then return keys end
end
C_KeyBindings = { GetBindingContextForAction = function(binding)
    assert(binding == action or binding == emoteAction, binding)
    return context
end }
function GetBindingKey(binding, _, requestedContext)
    assert(requestedContext == context)
    local bucket = BindingBucket(binding)
    assert(bucket, binding)
    return unpack(bucket)
end
function GetBindingText(key) return key end
function GetBindingAction(key) return key == "F3" and "OTHER_ACTION" or "" end
function GetCurrentBindingSet() return 1 end
function SaveBindings(set)
    assert(set == 1)
    savedBindings = savedBindings + 1
    if failSaveCount > 0 then
        failSaveCount = failSaveCount - 1
        return false
    end
end
function SetBinding(key, binding, requestedContext)
    assert(requestedContext == context)
    if binding then
        local bucket = BindingBucket(binding)
        assert(bucket, binding)
        if key == failSetKey then return false end
        bucket[#bucket + 1] = key
    else
        for _, bucket in ipairs({ keys, emoteKeys }) do
            for index, current in ipairs(bucket) do
                if current == key then
                    table.remove(bucket, index)
                    break
                end
            end
        end
    end
    return true
end
function InCombatLockdown() return inCombat end
function GetConvertedKeyOrButton(key) return key end
function CreateKeyChordStringUsingMetaKeyState(key) return key end
function IsKeyPressIgnoredForBinding() return false end

local cursorX, cursorY, leftMouseDown = 300, 300, false
function GetCursorPosition() return cursorX, cursorY end
function IsMouseButtonDown(button) return button == "LeftButton" and leftMouseDown end
UIParent = NewWidget()
UIParent:SetSize(1200, 800)
SlashCmdList = {}
local messages = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, message) messages[#messages + 1] = message end }
assert(loadfile("SimpleTweaks.lua"))("SimpleTweaks")

local ST = SimpleTweaks
SimpleTweaksDB = { unrelatedSavedSetting = 42 }

local calls = {}
local function Track(key)
    return function(...) calls[#calls + 1] = { key, ... } end
end
local callbacks = {
    disableMapFade = "UpdateMapFade",
    hideMacroNames = "RefreshMacroNames",
    hunterRangeIndicator = "SetNameplateIndicatorEnabled",
    hideStanceBar = "UpdateStanceBar",
    npcNameOnly = "RefreshNpcNameOnly",
    showFps = "UpdateFpsCounter",
    comboPoints = "RefreshComboPoints",
    farmHud = "UpdateFarmHudButton",
    instantLoot = "SetInstantLootEnabled",
    questTrackerOutline = "SetQuestTrackerOutline",
}
for key, callback in pairs(callbacks) do ST[callback] = Track(key) end
ST.SetLootReceiptEnabled = Track("lootReceiptEnabled")
ST.UpdateFarmHud = Track("farmHudOptions")
ST.CreateVistaHistoryPanel = function(parent, onSelect)
    local panel = CreateFrame("Frame", nil, parent)
    panel:SetHeight(344)
    function panel:SelectCapture()
        onSelect()
    end
    ST.testVistaHistoryPanel = panel
    return panel
end
ST.OptimizeScreenshotQuality = Track("optimize")
ST.RevertScreenshotQuality = Track("revert")
SimpleTweaksSwing = { SetEnabled = Track("swingTimer"), SetPreview = Track("swingPreview") }
SimpleTweaksFiveSec = { SetEnabled = Track("fiveSec"), SetPreview = Track("fiveSecPreview") }
for method, field in pairs({
    SetCircleSize = "CircleSize", SetBorderThickness = "BorderThickness", SetPie = "Pie",
    SetSpark = "Spark", SetLineAlpha = "LineA", SetLineThickness = "LineThickness",
    SetPlayerFrameAnchor = "AnchorPlayer",
}) do
    SimpleTweaksSwing[method] = function(value)
        SimpleTweaksDB["swingTimer" .. field] = value
        Track(method)(value)
    end
end
for prefix, timer in pairs({ swingTimer = SimpleTweaksSwing, fiveSec = SimpleTweaksFiveSec }) do
    for method, field in pairs({ SetCircleColor = "Circle", SetBorderColor = "Border", SetBackColor = "Back" }) do
        timer[method] = function(r, g, b, a)
            local key = prefix .. field
            SimpleTweaksDB[key .. "R"], SimpleTweaksDB[key .. "G"] = r, g
            SimpleTweaksDB[key .. "B"], SimpleTweaksDB[key .. "A"] = b, a
            Track(method)(r, g, b, a)
        end
    end
end

local toc = assert(io.open("SimpleTweaks.toc"))
local settingsFiles = {
    ["SimpleTweaksEmoteCatalog.lua"] = true,
    ["SimpleTweaksLocalization.lua"] = true,
    ["SimpleTweaksUI.lua"] = true,
    ["SimpleTweaksEmoteCollection.lua"] = true,
    ["SimpleTweaksRegistry.lua"] = true,
    ["SimpleTweaksOptions.lua"] = true,
    ["SimpleTweaksEvents.lua"] = true,
}
for path in toc:lines() do
    if settingsFiles[path] then
        assert(loadfile(path))("SimpleTweaks")
        settingsFiles[path] = nil
    end
end
toc:close()
assert(next(settingsFiles) == nil, "settings files loaded from TOC")

local playedCollectionEmote
ST.PerformEmote = function(token) playedCollectionEmote = token end
ST.OpenEmoteCollection()
local collection = assert(SimpleTweaksEmoteCollection)
assert(collection:IsShown() and collection.width == 1160 and collection.height == 650
    and collection.minWidth == 700 and collection.minHeight == 420,
    "the collection opens at the available UI size and keeps a minimum")
assert(collection.sidebar.points.TOPLEFT[4] == 14
    and collection.sidebar.points.TOPLEFT[5] == -42
    and collection.collectionInset.points.TOPLEFT[5] == -42
    and collection.listInset.points.TOPLEFT[5] == -42
    and collection.width - (collection.listInset.points.TOPLEFT[4] + collection.listInset.width) == 14
    and collection.height - 42 - collection.sidebar.height == 14,
    "all three collection panes share symmetric outer margins")
assert(SimpleTweaksEmoteCollectionSearch.owner == collection.collectionInset
    and SimpleTweaksEmoteCollectionSearch.points.TOPLEFT[2] == collection.collectionInset
    and SimpleTweaksEmoteCollectionSearch.points.TOPRIGHT[2] == collection.collectionInset
    and SimpleTweaksEmoteCollectionSearch.points.TOPLEFT[4] - 5 == collection.collectionScroll.points.TOPLEFT[4]
    and SimpleTweaksEmoteCollectionSearch.points.TOPRIGHT[4]
        <= collection.collectionScroll.points.TOPLEFT[4] + collection.collectionScroll.width
    and SimpleTweaksEmoteCollectionSearch.points.TOPLEFT[5] == -10,
    "the search bar aligns horizontally to the emote content area below it and never exceeds its width")
assert(not collection.listStatus:IsShown() and collection.listStatus:GetText() == "",
    "the list column does not show the idle drag hint")
assert(collection.sidebarScroll.points.TOPLEFT[4] == 10
    and collection.sidebar.width - 10 - collection.sidebarScroll.width == 25
    and collection.collectionScroll.points.TOPLEFT[4] == 10
    and collection.collectionInset.width - 10 - collection.collectionScroll.width == 25
    and collection.listScroll.points.TOPLEFT[4] == 10
    and collection.listInset.width - 10 - collection.listScroll.width == 25,
    "all three panes keep equal inner padding beside their scrollbars")
local occupiedListRow, emptyListRow
for _, frame in ipairs(frames) do
    if frame.listSlot and frame.owner == collection.listContent then
        if frame.listEmote and not occupiedListRow then occupiedListRow = frame end
        if frame.listSlot == 20 then emptyListRow = frame end
    end
end
local gripFile = assert(io.open("Media/drag_grip.tga", "rb"))
local gripBytes = gripFile:read("*a")
gripFile:close()
assert(#gripBytes == 18 + 8 * 16 * 4, "Media/drag_grip.tga is an 8x16 32-bit TGA asset")
assert(occupiedListRow and occupiedListRow.quietStyle
    and occupiedListRow.dragGrip.owner == occupiedListRow
    and occupiedListRow.dragGrip.dots == nil
    and occupiedListRow.dragGrip.gripStyle == "six-dots"
    and occupiedListRow.dragGrip.texture:find("drag_grip.tga", 1, true)
    and occupiedListRow.dragGrip:IsShown(),
    "occupied list rows render the six-dot grip directly as a single texture")
assert(emptyListRow and not emptyListRow.dragGrip:IsShown(), "empty destination rows stay quiet without a grip")
assert(collection.dragPreview.dragGrip
    and collection.dragPreview.dragGrip.owner == collection.dragPreview
    and collection.dragPreview.dragGrip.gripStyle == "six-dots"
    and collection.dragPreview.dragGrip.texture:find("drag_grip.tga", 1, true),
    "the drag preview shares the unified single-texture six-dot grip")
local collectionEmotes = assert(collection.catalogEmotes, "the collection exposes its emote catalog index")
for _, emote in ipairs(ST.EMOTE_CATALOG) do
    assert(collectionEmotes[emote.id], "the collection includes catalog emote " .. emote.id)
end
for _, wheel in ipairs(ST.EMOTE_WHEELS) do
    for _, emote in ipairs(wheel.emotes) do
        assert(collectionEmotes[emote.id], "the collection includes wheel emote " .. emote.id)
    end
end
assert(collection.tilePool and #collection.tilePool > 0 and #collection.tilePool < 150,
    "viewport virtualization pools only visible and buffered emote tiles")
local collectionScroll = collection.collectionScroll
local greetingsButton
for _, frame in ipairs(frames) do
    if frame.text and frame.text:match("^Grüße")
        and frame.owner and frame.owner.owner == collection.sidebarScroll then
        greetingsButton = frame
    end
end
assert(collectionScroll and greetingsButton, "the collection has a grouped scroll view and category navigation")
local allCategory
for _, frame in ipairs(frames) do
    if frame.categoryId == "all" and frame.owner and frame.owner.owner == collection.sidebarScroll then
        allCategory = frame
    end
end
assert(allCategory and allCategory:IsShown() and allCategory:GetText():match("^Alle")
    and allCategory.quietStyle and allCategory.template == nil and allCategory.categoryActive
    and allCategory.activeBar:IsShown(),
    "Alle sits at the top of the quiet category list and starts selected")
assert(greetingsButton.quietStyle and greetingsButton.template == nil and not greetingsButton.categoryActive,
    "category navigation uses the same quiet rows as the emote entries")
for _, scrollBar in ipairs({ collection.sidebarBar, collection.collectionBar, collection.listBar }) do
    assert(scrollBar and scrollBar.track:GetWidth() == 5 and scrollBar.grip:GetWidth() == 12,
        "each collection pane uses the shared bronze track and wide drag target")
    assert(scrollBar.track.color[1] == 0.22 and scrollBar.thumb.color[1] == 0.82,
        "collection scrollbars retain the emote picker bronze palette")
end
assert(not collectionScroll.template and not collection.listScroll.template and not collection.sidebarScroll.template,
    "collection panes use custom scrollbars without stock arrow buttons")
greetingsButton:Click()
assert(collectionScroll.offset > 0,
    "category navigation jumps to its section " .. tostring(collectionScroll.offset) .. "/"
        .. tostring(collectionScroll.scrollRange) .. " target " .. tostring(greetingsButton.categoryTop))
assert(greetingsButton.categoryActive and greetingsButton.activeBar:IsShown() and not allCategory.categoryActive,
    "the active category is marked quietly")
collectionScroll:SetVerticalScroll(0)
collectionScroll:Fire("OnMouseWheel", -1)
assert(collectionScroll.offset == 29,
    "the collection's shared scrollbar helper handles wheel scrolling")
collectionScroll:Fire("OnMouseWheel", 1)
local search = assert(SimpleTweaksEmoteCollectionSearch)
search:SetText("hello")
assert(collectionScroll.offset == 0, "search returns the collection to its first result")
local helloButton
for _, frame in ipairs(frames) do
    if frame.emote and frame.emote.id == "HELLO" and frame.collectionRole == "tile" and frame:IsShown() then
        helloButton = frame
    end
end
assert(helloButton and helloButton:GetText() == "Hallo", "search finds the localized catalog label")
assert(helloButton.quietStyle and helloButton.template == nil
    and helloButton.dragGrip.owner == helloButton
    and helloButton.dragGrip.dots == nil
    and helloButton.dragGrip.gripStyle == "six-dots"
    and helloButton.dragGrip.texture == occupiedListRow.dragGrip.texture
    and helloButton.dragGrip:GetWidth() == occupiedListRow.dragGrip:GetWidth()
    and helloButton.dragGrip:GetHeight() == occupiedListRow.dragGrip:GetHeight(),
    "catalog entries and list rows share the exact same single-texture six-dot drag grip")
do
    local function AssertPixelGripGeometry(grip)
        local w, h = grip:GetSize()
        assert(w > 0 and h > 0 and math.abs(w * 5 - h * 3) < 0.001,
            "single-texture drag grip preserves exact 3:5 six-dot geometry")
    end
    AssertPixelGripGeometry(helloButton.dragGrip)
    AssertPixelGripGeometry(occupiedListRow.dragGrip)
    AssertPixelGripGeometry(collection.dragPreview.dragGrip)
    local previousPhysical = GetPhysicalScreenSize
    GetPhysicalScreenSize = function() return 1920, 1080 end
    UIParent.scale = 0.64
    collection:Fire("OnEvent", "UI_SCALE_CHANGED")
    AssertPixelGripGeometry(helloButton.dragGrip)
    AssertPixelGripGeometry(occupiedListRow.dragGrip)
    assert(helloButton.dragGrip:GetWidth() == occupiedListRow.dragGrip:GetWidth()
        and helloButton.dragGrip:GetHeight() == occupiedListRow.dragGrip:GetHeight(),
        "scaled UI keeps catalog and list drag grips identical")
    UIParent.scale = nil
    GetPhysicalScreenSize = previousPhysical
    collection:Fire("OnEvent", "UI_SCALE_CHANGED")

    search:SetText("")
    local thumbGrip = collection.collectionBar.grip
    assert(thumbGrip and thumbGrip:GetWidth() == 12 and thumbGrip:IsShown())
    thumbGrip:Fire("OnMouseDown", "RightButton")
    assert(not thumbGrip.scripts.OnUpdate)
    collectionScroll:SetVerticalScroll(0)
    cursorX, cursorY, leftMouseDown = 400, 500, true
    thumbGrip:Fire("OnMouseDown", "LeftButton")
    assert(thumbGrip.scripts.OnUpdate)
    local travel = collectionScroll:GetHeight() - thumbGrip:GetHeight()
    cursorY = 500 - travel / 2
    thumbGrip:Fire("OnUpdate")
    assert(math.abs(collectionScroll:GetVerticalScroll() - collectionScroll:GetVerticalScrollRange() / 2) < 1)
    cursorY = 500 - travel - 40
    thumbGrip:Fire("OnUpdate")
    assert(math.abs(collectionScroll:GetVerticalScroll() - collectionScroll:GetVerticalScrollRange()) < 1)
    leftMouseDown = false
    thumbGrip:Fire("OnUpdate")
    assert(not thumbGrip.scripts.OnUpdate, "releasing the mouse ends the collection scrollbar drag")
    collectionScroll:SetVerticalScroll(0)
    search:SetText("hello")
end
helloButton = nil
for _, frame in ipairs(frames) do
    if frame.emote and frame.emote.id == "HELLO" and frame.collectionRole == "tile" and frame:IsShown() then
        helloButton = frame
    end
end
assert(helloButton and helloButton:GetText() == "Hallo")
helloButton:Click("LeftButton")
assert(not playedCollectionEmote, "left-clicking the emote tile does not play it")
local helloPlayButton
for _, frame in ipairs(frames) do
    if frame.emote and frame.emote.id == "HELLO" and frame.collectionRole == "play" and frame:IsShown() then
        helloPlayButton = frame
    end
end
assert(helloPlayButton and helloPlayButton:GetText() == "", "each tile has a dedicated play button")
assert(helloPlayButton.quietStyle and helloPlayButton.template == nil
    and helloPlayButton.owner == helloButton and helloPlayButton.points.RIGHT
    and not helloPlayButton.quietBackground and not helloPlayButton.label
    and helloPlayButton.playIcon.texture:find("play_triangle.tga", 1, true)
    and helloPlayButton.playIcon.vertexColor[4] < 1,
    "the play control uses a quiet triangle texture without redundant background or label")
local playFile = assert(io.open("Media/play_triangle.tga", "rb"))
playFile:close()
helloPlayButton:Fire("OnEnter")
assert(helloPlayButton.playIcon.vertexColor[4] == 1, "hover brightens the play triangle")
helloPlayButton:Fire("OnLeave")
assert(helloPlayButton.playIcon.vertexColor[4] < 1, "the play triangle rests quietly again")
helloPlayButton:Click("LeftButton")
assert(playedCollectionEmote == "HELLO", "the dedicated play control performs the emote")
search:SetText("   /APOLOGIZE   ")
local apologyButton
for _, frame in ipairs(frames) do
    if frame.emote and frame.emote.id == "APOLOGY" and frame:IsShown() then apologyButton = frame end
end
assert(apologyButton, "search accepts slash commands")

local originalFavoriteSetting = SimpleTweaksDB.emoteWheelFavorites
local originalScreenWidth, originalScreenHeight = UIParent:GetSize()
local originalWheelLayout = {}
for wheelIndex, slots in pairs(SimpleTweaksDB.emoteWheelLayout or {}) do
    originalWheelLayout[wheelIndex] = {}
    for slot, token in pairs(slots) do originalWheelLayout[wheelIndex][slot] = token end
end
local originalSetFavorites = ST.SetEmoteWheelFavorites
local favoriteChanges = 0
ST.SetEmoteWheelFavorites = function(enabled)
    SimpleTweaksDB.emoteWheelFavorites = enabled
    favoriteChanges = favoriteChanges + 1
end
local collectionChanges = 0
ST.OpenEmoteCollection(function() collectionChanges = collectionChanges + 1 end)

local function FindCollectionEmote(id, role)
    for _, frame in ipairs(frames) do
        if frame.emote and frame.emote.id == id and frame.collectionRole == role and frame:IsShown() then
            return frame
        end
    end
end
local function FindContextFrame(field, value)
    for _, frame in ipairs(frames) do
        if frame[field] == value and frame:IsShown() then return frame end
    end
end

local function ListRowFor(id)
    for _, frame in ipairs(frames) do
        if frame.listSlot and frame.owner == collection.listContent and frame.listEmote
            and frame.listEmote.id == id then
            return frame
        end
    end
end
search:SetText("hello")
helloButton = assert(FindCollectionEmote("HELLO", "tile"))
helloButton:Click("RightButton")
local renameButton = FindContextFrame("contextAction", "rename")
assert(renameButton and renameButton:GetText() == ST.GetUIString("emoteCollection.rename"),
    "the context menu can rename a list entry")
renameButton:Click()
assert(collection.renameBox:IsShown() and collection.renameBox:GetText() == "Hallo"
    and collection.renameCommand:GetText():find("/hello", 1, true),
    "rename edits the list label and keeps the slash command visible")
collection.renameBox:SetText("  Hallöchen  ")
collection.renameSave:Click()
local renamedRow = assert(ListRowFor("HELLO"))
assert(not collection.contextMenu:IsShown()
    and renamedRow:GetText():find("Hallöchen", 1, true)
    and ST.EmoteWheelTokens(1)[renamedRow.listSlot] == "HELLO"
    and helloButton:GetText() == "Hallo"
    and ST.EmoteListLabel(2, "HELLO") == "Hallo",
    "rename changes only the selected list entry and leaves the command and catalog name")
renamedRow:Click("RightButton")
assert(collection.contextMenu:IsShown(), "right-clicking a list row opens the same menu")
FindContextFrame("contextAction", "rename"):Click()
collection.renameBox:SetText("")
collection.renameSave:Click()
assert(not renamedRow:GetText():find("Hallöchen", 1, true)
    and renamedRow:GetText():find("Hallo", 1, true)
    and ST.EmoteListLabel(1, "HELLO") == "Hallo",
    "an empty name restores the original list label")
search:SetText("AMAZE")
local amazeForRename = assert(FindCollectionEmote("AMAZE", "tile"))
amazeForRename:Click("RightButton")
assert(not FindContextFrame("contextAction", "remove"),
    "remove from list is hidden for an emote not in the active list")
assert(collection.contextMenu:GetWidth() <= 230 and collection.contextMenu:GetHeight() <= 110,
    "the right-click context menu uses compact dimensions")
FindContextFrame("contextAction", "rename"):Click()
assert(not collection.renameBox:IsShown()
    and collection.contextMessage:GetText()
        == ST.GetUIString("emoteCollection.renameMissing"):format(ST.EmoteWheelName(1)),
    "rename refuses an emote that is not in the selected list")
collection.contextOutside:Click("LeftButton")
search:SetText("hello")

do
    local rowToRemove = assert(ListRowFor("HELLO"))
    local removeSlot = rowToRemove.listSlot
    local keptSlot = removeSlot == 1 and 2 or 1
    local keptToken = ST.EmoteWheelTokens(1)[keptSlot]
    local keptOtherWheel = ST.EmoteWheelTokens(2)[1]
    local changesBeforeRemove = collectionChanges
    rowToRemove:Click("RightButton")
    local removeButton = FindContextFrame("contextAction", "remove")
    assert(removeButton and removeButton:GetText() == "Aus Liste entfernen"
        and collection.contextMenu:GetWidth() <= 230 and collection.contextMenu:GetHeight() <= 130,
        "right-clicking an active list entry shows a compact menu with Aus Liste entfernen")
    removeButton:Click()
    assert(not collection.contextMenu:IsShown()
        and ST.EmoteWheelTokens(1)[removeSlot] == nil
        and ST.EmoteWheelTokens(1)[keptSlot] == keptToken
        and ST.EmoteWheelTokens(2)[1] == keptOtherWheel
        and not rowToRemove.dragGrip:IsShown()
        and collectionChanges == changesBeforeRemove + 1,
        "Aus Liste entfernen removes only the clicked emote without clearing the list")
    ST.SetEmoteWheelSlot(1, removeSlot, "HELLO")
    ST.RefreshEmoteCollection()
    local waveTile = assert(FindCollectionEmote("WAVE", "tile") or (function()
        search:SetText("wave")
        return FindCollectionEmote("WAVE", "tile")
    end)())
    waveTile:Click("RightButton")
    assert(FindContextFrame("contextAction", "remove"),
        "a catalog emote already in the active list also offers Aus Liste entfernen")
    FindContextFrame("contextAction", "remove"):Click()
    assert(ST.EmoteWheelTokens(1)[1] == nil and ST.EmoteWheelTokens(1)[removeSlot] == "HELLO",
        "removing from the catalog entry clears only that emote from the active list")
    ST.SetEmoteWheelSlot(1, 1, "WAVE")
    ST.RefreshEmoteCollection()
    ST.SetUILocale("enUS")
    waveTile = assert(FindCollectionEmote("WAVE", "tile"))
    waveTile:Click("RightButton")
    assert(FindContextFrame("contextAction", "remove"):GetText() == "Remove from list",
        "remove from list follows the active locale")
    collection.contextOutside:Click("LeftButton")
    ST.SetUILocale("deDE")
    search:SetText("hello")
    collectionChanges = changesBeforeRemove
end

local tokensBeforeDuplicate = ST.EmoteWheelTokens(1)
playedCollectionEmote = nil
search:SetText("hello")
helloButton = assert(FindCollectionEmote("HELLO", "tile"))
helloButton:Click("RightButton")
local contextList = FindContextFrame("contextAction", "list")
local contextFavorites = FindContextFrame("contextAction", "favorites")
local contextMessage = collection.contextMessage
assert(collection.contextMenu:IsShown() and collection.contextMenu:IsClampedToScreen()
    and collection.contextMenu:GetFrameStrata() == "TOOLTIP"
    and collection.menuCommand:GetText() == "/hello"
    and contextList and contextList.quietStyle and contextList.template == nil,
    "right-click opens a quiet menu in front, with the name and command together")
assert(not playedCollectionEmote and contextList and contextFavorites,
    "right-click opens actions without playing the emote")
collection.contextOutside:Click("LeftButton")
helloPlayButton = assert(FindCollectionEmote("HELLO", "play"))
helloPlayButton:Click("RightButton")
assert(collection.contextMenu:IsShown() and not playedCollectionEmote,
    "right-clicking the play area opens the menu without playing")
collection.contextOutside:Click("LeftButton")
search:SetText("hello")
helloButton = assert(FindCollectionEmote("HELLO", "tile"))
helloButton:Click("RightButton")
contextList = FindContextFrame("contextAction", "list")
contextList:Click()
local firstWheelButton = FindContextFrame("contextWheel", 1)
local secondWheelButton = FindContextFrame("contextWheel", 2)
local thirdWheelButton = FindContextFrame("contextWheel", 3)
assert(firstWheelButton and secondWheelButton and thirdWheelButton,
    "the list submenu offers all three configured wheels")
assert(firstWheelButton:GetText() == ST.EmoteWheelName(1)
    and secondWheelButton:GetText() == ST.EmoteWheelName(2)
    and thirdWheelButton:GetText() == ST.EmoteWheelName(3),
    "the submenu uses each configured wheel name")
firstWheelButton:Click()
assert(ST.EmoteWheelTokens(1)[7] == tokensBeforeDuplicate[7]
    and contextMessage:GetText():find(ST.EmoteWheelName(1), 1, true),
    "an exact duplicate shows its destination and does not change the wheel")
collection.contextOutside:Click("LeftButton")
assert(not collection.contextMenu:IsShown(), "clicking outside the context menu dismisses it")

ST.ClearEmoteWheelSlot(2, 12)
search:SetText("AMAZE")
local amazeTile = assert(FindCollectionEmote("AMAZE", "tile"))
amazeTile:Click("RightButton")
FindContextFrame("contextAction", "list"):Click()
FindContextFrame("contextWheel", 2):Click()
assert(ST.EmoteWheelTokens(2)[12] == "AMAZE" and collectionChanges == 1,
    "the first free slot receives the selected emote and reports the change")

for slot = 1, 20 do ST.SetEmoteWheelSlot(1, slot, "AGREE") end
amazeTile = assert(FindCollectionEmote("AMAZE", "tile"))
amazeTile:Click("RightButton")
FindContextFrame("contextAction", "list"):Click()
FindContextFrame("contextWheel", 1):Click()
assert(ST.EmoteWheelTokens(1)[1] == "AGREE", "a full list is unchanged until a replacement slot is selected")
local replacementSlots = 0
for _, frame in ipairs(frames) do
    if frame.contextSlot and frame:IsShown() then replacementSlots = replacementSlots + 1 end
end
assert(replacementSlots == 20 and contextMessage:GetText():find(ST.EmoteWheelName(1), 1, true),
    "a full list prompts with all twenty slot labels")
FindContextFrame("contextAction", "back"):Click()
assert(FindContextFrame("contextWheel", 3), "Back from replacement choices returns to the list submenu")
FindContextFrame("contextWheel", 2):Click()
assert(contextMessage.points.BOTTOMLEFT and not contextMessage.points.TOPLEFT,
    "duplicate feedback appears below the list choices after returning from slot selection")
FindContextFrame("contextWheel", 1):Click()
FindContextFrame("contextSlot", 1):Click()
assert(ST.EmoteWheelTokens(1)[1] == "AMAZE" and collectionChanges == 2,
    "replacement occurs only after selecting the requested slot")

for slot = 1, 20 do ST.SetEmoteWheelSlot(4, slot, "AGREE") end
amazeTile = assert(FindCollectionEmote("AMAZE", "tile"))
amazeTile:Click("RightButton")
FindContextFrame("contextAction", "favorites"):Click()
assert(not ST.EmoteWheelFavoritesEnabled(), "opening a full favorites replacement prompt does not enable favorites")
FindContextFrame("contextAction", "back"):Click()
collection.contextOutside:Click("LeftButton")
assert(not ST.EmoteWheelFavoritesEnabled(), "canceling a favorites replacement does not enable favorites")

ST.ClearEmoteWheelSlot(4, 20)
amazeTile:Click("RightButton")
FindContextFrame("contextAction", "favorites"):Click()
assert(ST.EmoteWheelTokens(4)[20] == "AMAZE" and ST.EmoteWheelFavoritesEnabled()
    and favoriteChanges == 1 and collectionChanges == 3,
    "adding to disabled favorites activates it and refreshes the caller")
amazeTile = assert(FindCollectionEmote("AMAZE", "tile"))
amazeTile:Click("RightButton")
FindContextFrame("contextAction", "favorites"):Click()
assert(ST.EmoteWheelTokens(4)[20] == "AMAZE" and favoriteChanges == 1
    and contextMessage:GetText():find(ST.EmoteWheelName(4), 1, true),
    "adding an exact favorite duplicate leaves the list and enable state alone")

for slot = 1, 20 do ST.SetEmoteWheelSlot(4, slot, "AGREE") end
ST.CloseEmoteCollection()
UIParent:SetSize(580, 380)
ST.OpenEmoteCollection(function() collectionChanges = collectionChanges + 1 end)
assert(collection.width == 700 and collection.height == 420,
    "a smaller viewport keeps the collection at its minimum size")
do
    ST.OpenEmoteCollection(function() collectionChanges = collectionChanges + 1 end, 3)
    assert(collection.GetSelectedWheel() == 3 and collection.listInset.width >= 112,
        "the compact layout includes a usable right-side list pane")
    collection.listScroll:SetVerticalScroll(180)
    ST.OpenEmoteCollection(function() collectionChanges = collectionChanges + 1 end, 3)
    assert(collection.listScroll:GetVerticalScroll() == 180,
        "refreshing the collection preserves the editable list scroll position")
    collection.listDropdown.choices[4].select(4)
    assert(collection.GetSelectedWheel() == 4 and collection.listScroll:GetVerticalScroll() == 0,
        "switching lists resets its independent scroll position")
    collection.listDropdown.choices[1].select(1)
    collection.listDropdown.choices[2].select(2)
    collection.listDropdown.choices[3].select(3)
    assert(collection.GetSelectedWheel() == 3, "the list selector switches among all four lists")
    for wheel = 1, 4 do
        assert(collection.listChoices[wheel].value == wheel
            and collection.listChoices[wheel].label == ST.EmoteWheelName(wheel),
            "the editable list selector includes each configured destination")
    end
    local editableRows = 0
    for _, frame in ipairs(frames) do
        if frame.listSlot and frame.owner == collection.listContent then editableRows = editableRows + 1 end
    end
    assert(editableRows == 20 and collection.listScroll:GetVerticalScrollRange() > 0,
        "the editable list has twenty scrollable indexed rows at compact size")

    collection.listScroll:SetVerticalScroll(180)
    search:SetText("")
    assert(collection.listScroll:GetVerticalScroll() == 180,
        "filtering the catalog leaves the independent list scroll position intact")
    local xPositions = {}
    for _, frame in ipairs(frames) do
        if frame.emote and frame.emote.category == "greetings" and frame.collectionRole == "tile"
            and frame:IsShown() then
            xPositions[frame.point[4]] = true
        end
    end
    local columns = 0
    for _ in pairs(xPositions) do columns = columns + 1 end
    assert(columns >= 3, "the compact catalog retains three grid columns")
end
search:SetText("AMAZE")
amazeTile = assert(FindCollectionEmote("AMAZE", "tile"))
amazeTile:Click("RightButton")
FindContextFrame("contextAction", "favorites"):Click()
replacementSlots = 0
for _, frame in ipairs(frames) do
    if frame.contextSlot and frame:IsShown() then replacementSlots = replacementSlots + 1 end
end
assert(replacementSlots == 20 and collection.contextMenu.height <= collection.height - 20,
    "all twenty replacement choices fit the short viewport")
FindContextFrame("contextAction", "back"):Click()
assert(FindContextFrame("contextAction", "list"), "favorites replacement Back returns to the root menu")
FindContextFrame("contextAction", "favorites"):Click()
FindContextFrame("contextSlot", 20):Click()
assert(ST.EmoteWheelTokens(4)[20] == "AMAZE",
    "the favorites replacement menu writes the explicitly selected slot")

do
    for slot = 1, 20 do ST.ClearEmoteWheelSlot(3, slot) end
    ST.SetEmoteWheelSlot(3, 1, "AGREE")
    ST.SetEmoteWheelSlot(3, 2, "HELLO")
    ST.SetEmoteWheelSlot(3, 3, "BYE")
    ST.OpenEmoteCollection(function() collectionChanges = collectionChanges + 1 end, 3)
    assert(collection.listScroll:GetVerticalScrollRange() > 0,
        "reopening at compact size keeps the editable list scrollable")
    local function CollectionRow(slot)
        for _, frame in ipairs(frames) do
            if frame.listSlot == slot and frame.owner == collection.listContent then return frame end
        end
    end
    local function DropCatalog(id, slot, scrollOffset, expectHighlight)
        search:SetText(id)
        collection.listScroll:SetVerticalScroll(scrollOffset or 0)
        local row = assert(CollectionRow(slot))
        for index = 1, 20 do
            local other = CollectionRow(index)
            if other then other.testBounds = nil end
        end
        collection.listScroll.testBounds = { left = 250, right = 550, top = 130, bottom = 40 }
        row.testBounds = { left = 260, right = 540, top = 110, bottom = 86 }
        cursorX, cursorY = 320, 98
        local tile = assert(FindCollectionEmote(id, "tile"))
        tile:Fire("OnDragStart")
        collection:Fire("OnUpdate")
        local previewPoint = collection.dragPreview.points.LEFT
        assert(collection.dragPreview:IsShown()
            and collection.dragPreviewText:GetText() == tile.emote.label
            and previewPoint and previewPoint[2] == UIParent and previewPoint[3] == "BOTTOMLEFT"
            and previewPoint[4] == cursorX + 14 and previewPoint[5] == cursorY,
            "dragging shows the emote entry beside the cursor")
        if expectHighlight == false then
            assert(not row.dropIndicator:IsShown() and row.dropState == nil,
                "invalid catalog drops do not mark a destination")
        else
            assert(row.dropIndicator:IsShown() and row.dropState == "target",
                "catalog drag highlights the indexed destination")
            local other = CollectionRow(slot == 1 and 2 or 1)
            assert(other.dropIndicator:IsShown() and other.dropState == "valid",
                "other valid rows stay marked while the cursor row is stronger")
        end
        tile:Fire("OnDragStop")
        assert(not collection.dragPreview:IsShown() and not row.dropIndicator:IsShown() and row.dropState == nil,
            "ending the drag clears the preview and the destination mark")
        return row
    end
    DropCatalog("APOLOGY", 20, 280)
    assert(ST.EmoteWheelTokens(3)[20] == "APOLOGY",
        "catalog drop reaches the twentieth empty slot after scrolling")

    DropCatalog("CHEER", 2, 0)
    local tokens = ST.EmoteWheelTokens(3)
    assert(tokens[1] == "AGREE" and tokens[2] == "CHEER" and tokens[3] == "HELLO"
        and tokens[4] == "BYE" and tokens[20] == "APOLOGY",
        "dropping on an occupied row inserts in order and preserves entries")

    local source = assert(CollectionRow(4))
    local target = assert(CollectionRow(2))
    collection.listScroll:SetVerticalScroll(0)
    collection.listScroll.testBounds = { left = 250, right = 550, top = 130, bottom = 40 }
    source.testBounds = { left = 260, right = 540, top = 110, bottom = 86 }
    target.testBounds = { left = 260, right = 540, top = 110, bottom = 86 }
    cursorX, cursorY = 320, 98
    source:Fire("OnDragStart")
    collection:Fire("OnUpdate")
    assert(target.dropIndicator:IsShown() and target.dropState == "target"
        and not source.dropIndicator:IsShown() and source.dropState == nil
        and collection.dragPreview:IsShown()
        and collection.dragPreviewText:GetText() == source:GetText(),
        "reordering previews the list entry and marks the other rows")
    source:Fire("OnDragStop")
    assert(not collection.dragPreview:IsShown() and not target.dropIndicator:IsShown() and target.dropState == nil)
    tokens = ST.EmoteWheelTokens(3)
    assert(tokens[1] == "AGREE" and tokens[2] == "BYE" and tokens[3] == "CHEER"
        and tokens[4] == "HELLO", "right-column drag reorders the current list")

    DropCatalog("AGREE", 5, 0, false)
    local duplicateLabel = ST.GetUIString("emote.AGREE")
    assert(collection.listStatus:GetText()
        == ST.GetUIString("emoteCollection.dropDuplicate"):format(duplicateLabel),
        "catalog drops report exact-ID duplicates")

    for slot = 1, 20 do ST.SetEmoteWheelSlot(3, slot, "AGREE") end
    ST.OpenEmoteCollection(function() collectionChanges = collectionChanges + 1 end, 3)
    DropCatalog("AMAZE", 10, 100, false)
    assert(ST.GetUIString("emoteCollection.dropFull") == collection.listStatus:GetText(),
        "a full list rejects catalog drops without replacing an item")

    search:SetText("APOLOGY")
    local filteredTile = assert(FindCollectionEmote("APOLOGY", "tile"))
    filteredTile:Fire("OnDragStart")
    assert(collection.scripts.OnUpdate)
    search:SetText("AMAZE")
    filteredTile:Fire("OnDragStop")
    assert(collection.scripts.OnUpdate == nil,
        "filtering cancels collection drags and clears transient tracking")

    local keptFirst = ST.EmoteWheelTokens(1)[1]
    local keptSecond = ST.EmoteWheelTokens(2)[1]
    assert(collection.GetSelectedWheel() == 3)
    assert(collection.clearListButton and collection.clearListButton.quietStyle
        and collection.clearListButton.template == nil
        and collection.clearListButton:GetText() == ST.GetUIString("emoteCollection.clearList"))
    collection.clearListButton:Click()
    assert(collection.clearConfirm:IsShown()
        and collection.clearConfirmYes.quietStyle and collection.clearConfirmYes.template == nil
        and collection.clearConfirmNo.quietStyle
        and collection.clearConfirmYes.quietBackground.color[1] < 0.5
        and collection.clearConfirm.points.BOTTOMLEFT[2] == collection.clearListButton
        and collection.clearConfirm.points.BOTTOMRIGHT[2] == collection.clearListButton
        and collection.clearConfirmNo.point[1] == "BOTTOM"
        and collection.clearConfirmYes.point[1] == "RIGHT",
        "clearing a list asks in a dialog aligned to the list, with centered quiet controls")
    collection.listDropdown.choices[1].select(1)
    assert(not collection.clearConfirm:IsShown() and ST.EmoteWheelTokens(3)[1] == "AGREE",
        "switching lists dismisses the confirmation without clearing")
    collection.listDropdown.choices[3].select(3)
    collection.clearListButton:Click()
    collection.clearConfirmNo:Click()
    assert(not collection.clearConfirm:IsShown() and ST.EmoteWheelTokens(3)[1] == "AGREE",
        "cancel leaves the selected list intact")
    collection.clearListButton:Click()
    collection.clearConfirmYes:Click()
    assert(ST.EmoteWheelTokens(3)[1] == nil and ST.EmoteWheelTokens(3)[20] == nil
        and ST.EmoteWheelTokens(1)[1] == keptFirst and ST.EmoteWheelTokens(2)[1] == keptSecond
        and not collection.clearConfirm:IsShown(),
        "confirming clears only the selected list")
end

SimpleTweaksDB.emoteWheelLayout = next(originalWheelLayout) and originalWheelLayout or nil
SimpleTweaksDB.emoteWheelFavorites = originalFavoriteSetting
ST.SetEmoteWheelFavorites = originalSetFavorites
search:SetText("")
greetingsButton:Click()
local helloTile = assert(FindCollectionEmote("HELLO", "tile"))
helloTile:Click("RightButton")
assert(collection.contextMenu:IsShown())
ST.SetUILocale("enUS")
assert(collection.title == "Emote collection", "the collection title follows the selected locale")
assert(not collection.contextMenu:IsShown(), "changing locale dismisses the active context menu")
ST.SetUILocale("deDE")
do
    UIParent:SetSize(originalScreenWidth, originalScreenHeight)
    ST.OpenEmoteCollection()
    local grip = assert(collection.resizeGrip, "emote collection has a bottom-right resize grip")
    assert(collection.resizable and grip.point[1] == "BOTTOMRIGHT"
        and grip:GetFrameLevel() > collection.listInset:GetFrameLevel(),
        "resize grip sits above the list inset so its corner is always draggable")
    assert(collection.registeredDrag and collection.registeredDrag[1] == "LeftButton",
        "emote collection registers left-button moving")

    greetingsButton:Click()
    helloTile = assert(FindCollectionEmote("HELLO", "tile"))
    helloTile:Click("RightButton")
    assert(collection.contextMenu:IsShown())
    collection:Fire("OnDragStart")
    assert(collection.moving and not collection.contextMenu:IsShown(),
        "moving the collection starts drag and dismisses open popups")
    collection:Fire("OnDragStop")
    collection.moving = nil

    local function AssertCollectionNoClipping()
        local w, h = collection:GetSize()
        assert(collection.sidebar.points.TOPLEFT[4] == 14
            and collection.sidebar.points.TOPLEFT[5] == -42
            and collection.collectionInset.points.TOPLEFT[5] == -42
            and collection.listInset.points.TOPLEFT[5] == -42
            and math.abs((collection.listInset.points.TOPLEFT[4] + collection.listInset.width) - (w - 14)) < 0.01
            and math.abs((42 + collection.sidebar.height) - (h - 14)) < 0.01,
            "outer margins stay symmetric after resizing")
        assert(collection.collectionScroll.points.TOPLEFT[4] == 10
            and collection.collectionInset.width - 10 - collection.collectionScroll.width == 25
            and collection.listScroll.points.TOPLEFT[4] == 10
            and collection.listInset.width - 10 - collection.listScroll.width == 25,
            "inner margins stay intact without clipping scrollbars after resizing")
        assert(SimpleTweaksEmoteCollectionSearch.points.TOPLEFT[4] - 5 == 10
            and SimpleTweaksEmoteCollectionSearch.points.TOPRIGHT[4]
                <= 10 + collection.collectionScroll.width,
            "search bar stays aligned within the emote content area after resizing")
        assert(collection.collectionScroll:GetVerticalScroll() <= collection.collectionScroll:GetVerticalScrollRange()
            and collection.listScroll:GetVerticalScroll() <= collection.listScroll:GetVerticalScrollRange(),
            "scroll offsets stay clamped after resizing")
    end

    collection:ClearAllPoints()
    collection:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 20, 760)
    collection:SetSize(900, 540)
    collection.collectionScroll:SetVerticalScroll(collection.collectionScroll:GetVerticalScrollRange())
    collection.listScroll:SetVerticalScroll(collection.listScroll:GetVerticalScrollRange())
    cursorX, cursorY, leftMouseDown = 400, 400, true
    grip:Fire("OnMouseDown", "LeftButton")
    assert(ST.UI.IsPanelResizing(collection) and grip.scripts.OnUpdate)
    collection:Fire("OnDragStart")
    assert(not collection.moving, "window cannot start moving while resizing")

    cursorX, cursorY = 400 - 300, 400 + 250
    grip:Fire("OnUpdate")
    assert(collection.width == 700 and collection.height == 420,
        "resizing smaller clamps cleanly at 700 x 420")
    AssertCollectionNoClipping()

    cursorX, cursorY = 400 + 200, 400 - 160
    grip:Fire("OnUpdate")
    assert(collection.width == 1100 and collection.height == 700,
        "resizing larger expands layout cleanly")
    AssertCollectionNoClipping()

    leftMouseDown = false
    grip:Fire("OnMouseUp", "LeftButton")
    assert(not ST.UI.IsPanelResizing(collection) and not grip.scripts.OnUpdate
        and SimpleTweaksDB.emoteCollectionWidth == 1100
        and SimpleTweaksDB.emoteCollectionHeight == 700,
        "finishing a resize persists preferred collection dimensions")

    ST.CloseEmoteCollection()
    ST.OpenEmoteCollection()
    assert(collection.width == 1100 and collection.height == 700,
        "reopening restores the saved collection dimensions")
    UIParent:SetSize(580, 380)
    assert(collection.width == 700 and collection.height == 420,
        "shrinking the viewport clamps the open collection to its minimum")
    UIParent:SetSize(originalScreenWidth, originalScreenHeight)
    assert(collection.width == 1100 and collection.height == 700,
        "restoring the viewport restores the saved collection dimensions")
    SimpleTweaksDB.emoteCollectionWidth = nil
    SimpleTweaksDB.emoteCollectionHeight = nil

    -- Verify viewport virtualization pooling across full scroll range
    collection:SetSize(900, 540)
    collection.collectionScroll:SetVerticalScroll(0)
    local topVisibleId
    for _, slot in ipairs(collection.tilePool) do
        if slot.tile:IsShown() and slot.emote then
            topVisibleId = slot.emote.id
            break
        end
    end
    assert(topVisibleId, "top viewport renders visible emote tiles")
    collection.collectionScroll:SetVerticalScroll(collection.collectionScroll:GetVerticalScrollRange())
    local topStillVisible, bottomVisibleCount = false, 0
    for _, slot in ipairs(collection.tilePool) do
        if slot.tile:IsShown() and slot.emote then
            bottomVisibleCount = bottomVisibleCount + 1
            if slot.emote.id == topVisibleId then topStillVisible = true end
        end
    end
    assert(bottomVisibleCount > 0 and not topStillVisible and #collection.tilePool < 150,
        "scrolling recycles pooled tiles instead of keeping every catalog emote active")

    -- Verify symmetric coalesced resize throttling and perf instrumentation
    local prevGetTime = GetTime
    local prevPrint = print
    local fakeNow = 10
    GetTime = function() return fakeNow end
    print = function() end
    ST.EmotePerf("start")
    assert(ST.PerfRecord ~= nil, "EmotePerf hooks resize profiling when started")
    collection:ClearAllPoints()
    collection:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 20, 760)
    collection:SetSize(1100, 620)
    cursorX, cursorY, leftMouseDown = 500, 500, true
    grip:Fire("OnMouseDown", "LeftButton")
    for step = 1, 24 do
        fakeNow = fakeNow + (1 / 120)
        cursorX = 500 - step * 15
        cursorY = 500 + step * 8
        grip:Fire("OnUpdate")
        if collection.collectionInset.scripts.OnUpdate then
            collection.collectionInset:Fire("OnUpdate")
        end
    end
    assert(SimpleTweaksEmoteCollectionSearch.points.TOPRIGHT[4]
        <= 10 + collection.collectionScroll.width,
        "search bar stays clamped inside the viewport even on skipped shrink frames")
    leftMouseDown = false
    grip:Fire("OnMouseUp", "LeftButton")
    local perfReport = ST.EmotePerf("stop")
    print = prevPrint
    GetTime = prevGetTime
    assert(ST.PerfRecord == nil, "EmotePerf removes its hook when stopped")
    assert(collection.collectionInset.scripts.OnUpdate == nil,
        "stopping resize detaches the layout coalescer OnUpdate")
    assert(perfReport.stats.OnSizeChanged and perfReport.stats.OnSizeChanged.calls >= 24
        and perfReport.stats.FlushCollectionLayout
        and perfReport.stats.FlushCollectionLayout.calls < 10,
        "shrinking coalesces expensive layout flushes instead of running every frame")
    AssertCollectionNoClipping()

    -- Verify no-op searchBox OnTextChanged and same-column horizontal resize skip UpdateScrollChildRect
    print = function() end
    collection:SetSize(960, 560)
    ST.EmotePerf("start")
    search:Fire("OnTextChanged")
    collection:SetSize(980, 560)
    local horizReport = ST.EmotePerf("stop")
    print = prevPrint
    assert(horizReport.stats.FlushCollectionLayout and horizReport.stats.FlushCollectionLayout.calls == 1,
        "no-op search OnTextChanged does not trigger a redundant layout flush")
    assert(not horizReport.stats.UpdateScrollChildRect,
        "same-column horizontal resize skips UpdateScrollChildRect across all panes")

    SimpleTweaksDB.emoteCollectionWidth = nil
    SimpleTweaksDB.emoteCollectionHeight = nil
    ST.CloseEmoteCollection()
    local physicalCalls = 0
    local prevPhysical = GetPhysicalScreenSize
    GetPhysicalScreenSize = function()
        physicalCalls = physicalCalls + 1
        return 1920, 1080
    end
    collection:Fire("OnEvent", "UI_SCALE_CHANGED")
    assert(physicalCalls == 0, "hidden emote collection performs no background grip work on scale events")
    GetPhysicalScreenSize = prevPhysical
end
ST.CloseEmoteCollection()
assert(not collection:IsShown(), "settings can close the collection")
UIParent:SetSize(580, 380)
ST.OpenEmoteCollection()
assert(collection.width == 700 and collection.height == 420,
    "a smaller viewport keeps the collection at its minimum size")
ST.CloseEmoteCollection()
UIParent:SetSize(originalScreenWidth, originalScreenHeight)

local function LoadSavedVariables(frame)
    frame:Fire("OnEvent", "ADDON_LOADED", "SimpleTweaks")
end
LoadSavedVariables(frames[#frames])

function RegisterGameMenuEscHandler()
    error("RegisterGameMenuEscHandler taints Blizzard Escape handling")
end
local function EscapeListener(frame)
    local listener
    for _, widget in ipairs(frames) do
        if widget.owner == frame and widget.template == "InsecureKeyboardInputPropagatorTemplate" then
            listener = widget
        end
    end
    return listener
end
local function PressEscape(frame)
    local listener = assert(EscapeListener(frame), "missing escape listener")
    assert(listener:IsShown() and listener.keyboard)
    listener:Fire("OnKeyDown", "ESCAPE")
    return listener.propagate == false
end
do
    local first = NewWidget()
    local second = NewWidget()
    first:Hide()
    second:Hide()
    first:SetFrameStrata("FULLSCREEN")
    second:SetFrameStrata("DIALOG")
    ST.UI.RegisterEscapeClose(first)
    ST.UI.RegisterEscapeClose(second)

    first:Show()
    second:Show()
    assert(PressEscape(second) == false and first:IsShown() and second:IsShown())
    assert(PressEscape(first))
    assert(not first:IsShown() and second:IsShown() and not EscapeListener(first):IsShown())
    assert(PressEscape(second))
    assert(not second:IsShown() and not EscapeListener(second):IsShown())

    local low = NewWidget()
    local high = NewWidget()
    low:Hide()
    high:Hide()
    low:SetFrameStrata("DIALOG")
    high:SetFrameStrata("DIALOG")
    low:SetFrameLevel(1)
    high:SetFrameLevel(4)
    ST.UI.RegisterEscapeClose(low)
    ST.UI.RegisterEscapeClose(high)
    ST.UI.RegisterEscapeClose(high)
    assert(#high.hooks.OnShow == 1)
    low:Show()
    high:Show()
    assert(PressEscape(high))
    assert(not high:IsShown() and low:IsShown())

    local older = NewWidget()
    local newer = NewWidget()
    older:Hide()
    newer:Hide()
    older:SetFrameStrata("DIALOG")
    newer:SetFrameStrata("DIALOG")
    older:SetFrameLevel(2)
    newer:SetFrameLevel(2)
    ST.UI.RegisterEscapeClose(older)
    ST.UI.RegisterEscapeClose(newer)
    older:Show()
    newer:Show()
    older:Hide()
    older:Show()
    assert(PressEscape(older))
    assert(not older:IsShown() and newer:IsShown())
    newer:Hide()

    local panel = NewWidget()
    local edit = NewWidget(panel)
    panel:Hide()
    panel:SetFrameStrata("FULLSCREEN")
    ST.UI.RegisterEscapeClose(panel)
    panel:Show()
    function GetCurrentKeyBoardFocus() return edit end
    assert(PressEscape(panel) == false)
    assert(panel:IsShown() and low:IsShown())
    GetCurrentKeyBoardFocus = nil
    assert(PressEscape(panel))
    assert(not panel:IsShown() and low:IsShown())
    assert(PressEscape(low))
    assert(not low:IsShown())

    local combatFrame = NewWidget()
    combatFrame:Hide()
    combatFrame:SetFrameStrata("DIALOG")
    ST.UI.RegisterEscapeClose(combatFrame)
    combatFrame:Show()
    inCombat = true
    local combatListener = assert(EscapeListener(combatFrame))
    combatListener:Fire("OnKeyDown", "ESCAPE")
    assert(not combatFrame:IsShown() and not combatListener.propagateCalls)
    inCombat = false
end
assert(SimpleTweaksDB.uiLanguage == "deDE" and SimpleTweaksDB.unrelatedSavedSetting == 42)
assert(ST.GetUILocale() == "deDE" and ST.GetUIString("settings") == "Einstellungen")
assert(ST.SetUILocale("enUS") == "enUS" and ST.GetUIString("settings") == "Settings")
assert(SimpleTweaksDB.uiLanguage == "enUS")
assert(ST.GetUIString("unknown", "fallback") == "fallback" and ST.GetUIString("unknown") == "unknown")
SimpleTweaksDB.uiLanguage = "unsupported"
assert(loadfile("SimpleTweaksEvents.lua"))()
LoadSavedVariables(frames[#frames])
assert(ST.GetUILocale() == "deDE" and SimpleTweaksDB.uiLanguage == "deDE")
assert(SimpleTweaksDB.farmHudShowMinimapButton == true and ST.GetRangeIndicatorPosition() == "leftOfHealthBar")

fallbackPanel = true
local fallback, nativeTitle = ST.UI.CreatePanel(nil, UIParent)
assert(not nativeTitle and fallback.backdrop.edgeFile == "Interface\\Tooltips\\UI-Tooltip-Border")
ST.UI.SetPanelTitle(fallback, "Fallback title", nativeTitle)
fallbackPanel = false

fallbackSearch = true
local fallbackBox = ST.UI.CreateSearchBox(UIParent, "FallbackSearch")
assert(fallbackBox.template == "InputBoxTemplate" and not fallbackBox.autoFocus)
fallbackBox:SetText("query")
fallbackBox.focused = true
fallbackBox:Fire("OnEscapePressed")
assert(fallbackBox:GetText() == "" and not fallbackBox.focused)
fallbackSearch = false

fallbackDropdown = true
function UIDropDownMenu_Initialize(frame, initialize) frame.initialize = initialize end
function UIDropDownMenu_CreateInfo() return {} end
function UIDropDownMenu_AddButton(info, level) table.insert(level, info) end
function UIDropDownMenu_SetWidth(frame, width) frame:SetWidth(width) end
function UIDropDownMenu_SetText(frame, text) frame:SetText(text) end
local languages = { { label = "Deutsch", value = "deDE" }, { label = "English", value = "enUS" } }
local legacyDropdown, refreshLegacy, sizeLegacy = ST.UI.CreateDropdown(UIParent, "LegacyDropdown", 120, languages,
    ST.GetUILocale, function(value) ST.SetUILocale(value) end)
assert(legacyDropdown.template == "UIDropDownMenuTemplate" and legacyDropdown.width == 88)
sizeLegacy(95)
assert(legacyDropdown.width == 63)
refreshLegacy()
assert(legacyDropdown:GetText() == "Deutsch")
local choices = {}
legacyDropdown:initialize(choices)
assert(choices[1].checked and not choices[2].checked)
choices[2].func(nil, choices[2].arg1)
refreshLegacy()
assert(legacyDropdown:GetText() == "English" and SimpleTweaksDB.uiLanguage == "enUS")
UIDropDownMenu_Initialize = nil
local fallbackButton, refreshFallback, sizeFallback = ST.UI.CreateDropdown(UIParent, "MissingDropdown", 120, languages,
    ST.GetUILocale, function(value) ST.SetUILocale(value) end)
refreshFallback()
assert(fallbackButton.template == "GameMenuButtonTemplate" and fallbackButton:GetText() == "English")
sizeFallback(95)
assert(fallbackButton.width == 95)
fallbackButton:Click()
refreshFallback()
assert(fallbackButton:GetText() == "Deutsch" and SimpleTweaksDB.uiLanguage == "deDE")
fallbackDropdown = false

assert(SLASH_SIMPLETWEAKS1 == "/tweaks")
SlashCmdList.SIMPLETWEAKS("")
local window = assert(SimpleTweaksOptionsWindow)
assert(window:IsShown() and window.template == "DefaultPanelTemplate" and window.strata == "DIALOG")
assert(window.title == "SimpleTweaks" and window.width == 780 and window.height == 540)

local search = assert(SimpleTweaksOptionsSearch)
local scroll = assert(SimpleTweaksOptionsScroll)
local pane, list = search.owner, scroll.scrollChild
local sidebar = pane.points.TOPLEFT[2]
assert(sidebar.owner == window and pane.owner == window and sidebar.width == 170)
assert(search.template == "SearchBoxTemplate" and search.Instructions.text == "Alle Tweaks durchsuchen")
assert(not scroll.template and scroll.owner == pane and scroll.mouseWheel)
local optionsBar = scroll._simpleTweaksScrollBar
assert(optionsBar and optionsBar.track:GetWidth() == 5 and optionsBar.grip:GetWidth() == 12
    and optionsBar.track.color[1] == 0.22 and optionsBar.track.color[2] == 0.16 and optionsBar.track.color[3] == 0.09
    and optionsBar.thumb.color[1] == 0.82 and optionsBar.thumb.color[2] == 0.62 and optionsBar.thumb.color[3] == 0.28
    and optionsBar.thumb:IsShown()
    and optionsBar.track.points.TOPRIGHT[2] == scroll and optionsBar.track.points.TOPRIGHT[4] == 15,
    "the settings list uses the shared bronze scrollbar")
scroll:SetVerticalScroll(0)
scroll:Fire("OnMouseWheel", -1)
assert(scroll:GetVerticalScroll() == 51, "the settings scrollbar moves one row per wheel notch")
scroll:SetVerticalScroll(0)
assert(list.owner == scroll and list.width == scroll.width and list.height > scroll.height and scroll.scrollRange > 0)

local function Control(parent, label)
    for _, frame in ipairs(frames) do
        if frame.owner == parent and frame.template ~= "InsecureKeyboardInputPropagatorTemplate"
            and (frame.text == label or frame.Text and frame.Text.text == label) then
            return frame
        end
    end
    error(label)
end

local function Region(parent, label)
    for _, region in ipairs(parent.fontStrings) do
        if region.text == label then return region end
    end
    error(label)
end

local navLabels = { "Alle Tweaks", "Oberfläche", "Kampf", "Welt & Komfort", "Screenshots" }
local nav = {}
for index, label in ipairs(navLabels) do
    nav[index] = Control(sidebar, label)
    assert(nav[index].template == "GameMenuButtonTemplate" and nav[index].selected == (index == 1))
    if index > 1 then assert(Region(list, label):IsShown()) end
end
assert(Region(pane, "Alle Tweaks"):IsShown())
assert(Region(sidebar, "Sprache"):IsShown())
local dropdown = Control(sidebar, "Deutsch")
assert(dropdown.template == "WowStyle1DropdownTemplate" and #dropdown.choices == 2)
assert(dropdown.point[1] == "BOTTOMLEFT")
assert(dropdown.choices[1].isSelected("deDE") and not dropdown.choices[2].isSelected("enUS"))

local expectedKeys = {
    "disableMapFade", "hideMacroNames", "hunterRangeIndicator", "hideStanceBar",
    "npcNameOnly", "showFps", "comboPoints", "swingTimer", "fiveSec", "farmHud",
    "instantLoot", "emoteWheel", "hideInterfaceScreenshot", "suppressAddonToasts", "questTrackerOutline",
}
local pageTitles = {
    swing = "Schwungtimer", fiveSec = "5-Sekunden-Regel", farmHud = "FarmHUD",
    hunterRange = "Jäger Reichweitenindikator",
    loot = "Sofort plündern", screenshot = "Screenshots und Forever Vistas",
    emoteWheel = "Emote-Rad",
}
local categories = {}
for _, category in ipairs(ST.TweakRegistry.categories) do
    assert(not categories[category.id] and ST.GetUIString(category.label) ~= category.label)
    categories[category.id] = true
end
local entries = ST.TweakRegistry.entries
assert(#entries == #expectedKeys)
local seen = {}
for index, key in ipairs(expectedKeys) do
    local entry = entries[index]
    assert(entry.key == key and not seen[key] and categories[entry.category])
    seen[key] = true
    local check = assert(ST.optionChecks[key])
    local row = check.owner
    assert(check.template == "UICheckButtonTemplate" and row.owner == list and row:IsShown())
    assert(row.points.TOPLEFT[2] == list and row.points.TOPRIGHT[2] == list)
    assert(check.Text.text == ST.GetUIString(entry.label) and check.Text.text ~= entry.label)
    assert(#row.fontStrings == 1 and row.fontStrings[1].text == ST.GetUIString(entry.description))
    assert(row.fontStrings[1].text ~= entry.description)
    assert(check:GetChecked() == ST.DEFAULTS[key])
    local before = #calls
    check:Click()
    assert(SimpleTweaksDB[key] == not ST.DEFAULTS[key])
    if callbacks[key] or key == "swingTimer" or key == "fiveSec" then
        assert(#calls == before + 1 and calls[#calls][1] == key, key)
    else
        assert(#calls == before, key)
    end
end

local cursor
for _, category in ipairs(ST.TweakRegistry.categories) do
    local groupHeading = Region(list, ST.GetUIString(category.label))
    assert(not cursor or groupHeading.point[3] < cursor)
    cursor = groupHeading.point[3]
    for _, entry in ipairs(entries) do
        if entry.category == category.id then
            local row = ST.optionChecks[entry.key].owner
            assert(row.points.TOPLEFT[5] < cursor)
            cursor = row.points.TOPLEFT[5]
        end
    end
end

local function AssertVisible(expected)
    local keys = {}
    for _, key in ipairs(expected) do keys[key] = true end
    for _, key in ipairs(expectedKeys) do
        assert(ST.optionChecks[key].owner:IsShown() == (keys[key] == true), key)
    end
end

nav[2]:Click()
assert(nav[2].selected and not nav[1].selected and Region(pane, "Oberfläche"):IsShown())
assert(not Region(list, "Oberfläche"):IsShown() and list.height == scroll.height and scroll.offset == 0)
AssertVisible({ "hideMacroNames", "hideStanceBar", "npcNameOnly", "showFps", "suppressAddonToasts", "questTrackerOutline" })
search:SetText("  SCHWUNGTIMER  ")
assert(Region(pane, "Suchergebnisse"):IsShown() and nav[2].selected)
assert(Region(list, "Kampf"):IsShown() and not Region(list, "Oberfläche"):IsShown())
AssertVisible({ "swingTimer" })
search:SetText("SCHUSSREICHWEITE")
AssertVisible({ "hunterRangeIndicator" })
search:SetText("JÄGER")
AssertVisible({ "hunterRangeIndicator" })
search:SetText("[no results]")
AssertVisible({})
assert(Region(list, ST.GetUIString("searchEmpty")):IsShown() and list.height == scroll.height)
search.clearButton:Click()
assert(not Region(list, ST.GetUIString("categoryEmpty")):IsShown() and nav[2].selected)
AssertVisible({ "hideMacroNames", "hideStanceBar", "npcNameOnly", "showFps", "suppressAddonToasts", "questTrackerOutline" })
nav[3]:Click()
AssertVisible({ "hunterRangeIndicator", "comboPoints", "swingTimer", "fiveSec" })
search:SetText("mana")
nav[4]:Click()
assert(search:GetText() == "" and nav[4].selected and Region(pane, "Welt & Komfort"):IsShown())
AssertVisible({ "disableMapFade", "farmHud", "instantLoot", "emoteWheel" })
nav[5]:Click()
AssertVisible({ "hideInterfaceScreenshot" })
nav[1]:Click()
AssertVisible(expectedKeys)
scroll:SetVerticalScroll(130)
search:SetText("Weltkarte")
AssertVisible({ "disableMapFade" })
assert(scroll.offset == 0 and not search.Instructions:IsShown())
search:Fire("OnEscapePressed")
AssertVisible(expectedKeys)
assert(scroll.offset == 130 and search.Instructions:IsShown())

local function SortPageRows(page)
    local rows = {}
    local bottom = 0
    for _, frame in ipairs(frames) do
        if frame.owner == page and frame.points.TOPLEFT and frame.height > 0 then
            local top = -frame.points.TOPLEFT[3]
            assert(top > bottom)
            bottom = top + frame.height
            assert(bottom < page.height)
            rows[#rows + 1] = frame
        end
    end
    return rows
end

local function PageRow(page, label)
    for _, row in ipairs(SortPageRows(page)) do
        for _, region in ipairs(row.fontStrings) do
            if region.text == label then return row end
        end
    end
    error(label)
end

local function PageControl(page, label)
    for _, frame in ipairs(frames) do
        if frame.owner and frame.owner.owner == page
            and (frame.text == label or frame.Text and frame.Text.text == label) then
            return frame
        end
    end
    error(label)
end

local function AssertPageCheckbox(check)
    local point = check.Text.point
    assert(point and point[1] == "LEFT" and point[2] == check and point[3] == "RIGHT" and point[4] == 5)
    assert(check.Text.justifyH == "LEFT" and check.Text.wordWrap and check.Text.width > 0)
    assert(check.hitInsets and check.hitInsets[2] == -check.Text.width - 5)
    local overflow = math.max(0, (check.Text:GetStringHeight() - check:GetHeight()) / 2)
    assert(check.hitInsets[3] == -overflow and check.hitInsets[4] == -overflow)
end

local pageButtons = {}
local close = Control(window, nil)
assert(close.template == "UIPanelCloseButtonDefaultAnchors" and close:GetFrameLevel() > window:GetFrameLevel())
for _, frame in ipairs(frames) do
    if frame.owner and frame.owner.owner == list and frame.text == "Einstellungen" then
        assert(frame.width == 108 and frame.height == 22)
        assert(frame.point[1] == "TOPRIGHT" and frame.point[2] == -8 and frame.point[3] == -6)
        assert(frame.quietStyle and not frame.template and not frame.dragGrip and frame.label.justifyH == "CENTER",
            "settings actions use the quiet button without a drag grip")
        pageButtons[frame.owner] = frame
    end
end
local back = Control(pane, "Zurück")
assert(back.quietStyle and not back.template and not back.dragGrip and not back:IsShown()
    and back.label.justifyH == "CENTER" and back.label.font == "GameFontNormalSmall"
    and back.quietBackground.color[1] == 0.10 and back.quietBackground.color[2] == 0.085
    and back.quietBackground.color[3] == 0.065
    and back.quietHighlight.color[1] == 0.72 and back.quietHighlight.color[2] == 0.56
    and back.quietHighlight.color[3] == 0.30,
    "Zurück uses the quiet brown action button")

local pages = {}
local function EnterPage(key, title)
    local button = assert(pageButtons[ST.optionChecks[key].owner])
    assert(button.owner:IsShown())
    button:Click()
    assert(back:IsShown() and not search:IsShown() and Region(pane, title):IsShown())
    AssertVisible({})
    local page
    for _, frame in ipairs(frames) do
        assert(frame.owner ~= UIParent or not frame.title or frame == window or frame == collection,
            "separate configuration window")
        if frame.owner == list and frame:IsShown() then
            assert(not page, "multiple settings pages visible")
            page = frame
        end
    end
    assert(page and #SortPageRows(page) >= 2)
    assert(list.height == math.max(scroll.height, page.height) and scroll.offset == 0)
    if pages[key] then assert(page == pages[key], "page is reused") end
    pages[key] = page
    return page
end

for _, entry in ipairs(entries) do
    local button = pageButtons[ST.optionChecks[entry.key].owner]
    if not entry.page then
        assert(not button)
    else
        local page = EnterPage(entry.key, pageTitles[entry.page])
        if entry.page == "emoteWheel" then
            local collectionButton
            for _, frame in ipairs(frames) do
                if frame.text == ST.GetUIString("emoteCollection.open")
                    and frame.owner and frame.owner.owner == page then
                    collectionButton = frame
                    break
                end
            end
            assert(collectionButton, "emote wheel settings show the collection button")
            collectionButton:Click()
            assert(collection:IsShown() and collection.GetSelectedWheel() >= 1 and collection.GetSelectedWheel() <= 4,
                "the settings button opens the emote collection")
        end
        if entry.page == "swing" or entry.page == "fiveSec" then
            assert(calls[#calls][1] == entry.page .. "Preview" and calls[#calls][3] == true and scroll.scrollRange > 0)
        end
        back:Click()
        assert(not page:IsShown() and not back:IsShown() and search:IsShown() and scroll.offset == 130)
        if entry.page == "emoteWheel" then
            assert(not collection:IsShown(), "leaving emote settings closes the collection")
        end
        if entry.page == "swing" or entry.page == "fiveSec" then
            assert(calls[#calls][1] == entry.page .. "Preview" and calls[#calls][3] == false)
        end
    end
end

nav[2]:Click()
search:SetText("  E  ")
assert(scroll.scrollRange >= 75)
scroll:SetVerticalScroll(75)
local matchingRows = {}
for _, key in ipairs(expectedKeys) do
    if ST.optionChecks[key].owner:IsShown() then matchingRows[#matchingRows + 1] = key end
end
local swing = EnterPage("swingTimer", "Schwungtimer")
scroll:SetVerticalScroll(scroll.scrollRange)
assert(scroll.offset > 0)
back:Click()
assert(nav[2].selected and search:GetText() == "  E  " and scroll.offset == 75 and Region(pane, "Suchergebnisse"):IsShown())
AssertVisible(matchingRows)
search.clearButton:Click()
assert(scroll.offset == 0 and Region(pane, "Oberfläche"):IsShown())

nav[3]:Click()
EnterPage("swingTimer", "Schwungtimer")
for _, label in ipairs({ "Live-Vorschau", "Kreisanzeige", "Farben und Deckkraft", "Radiuslinie", "Position" }) do
    PageRow(swing, label)
end
local function ChangeTimerNumber(page, label, direction)
    Control(PageRow(page, label), direction):Click()
end
ChangeTimerNumber(swing, "Größe", "+")
assert(SimpleTweaksDB.swingTimerCircleSize == 12 and calls[#calls][1] == "SetCircleSize")
PageControl(swing, "Zunehmend"):Click()
assert(SimpleTweaksDB.swingTimerPie == "fill" and calls[#calls][1] == "SetPie")
PageControl(swing, "Abnehmend"):Click()
assert(SimpleTweaksDB.swingTimerPie == "drain" and calls[#calls][1] == "SetPie")
PageControl(swing, "Funke"):Click()
AssertPageCheckbox(PageControl(swing, "Funke"))
assert(SimpleTweaksDB.swingTimerSpark and calls[#calls][1] == "SetSpark")
ChangeTimerNumber(swing, "Randdicke", "+")
assert(SimpleTweaksDB.swingTimerBorderThickness == 2 and calls[#calls][1] == "SetBorderThickness")
ChangeTimerNumber(swing, "Deckkraft der Linie", "-")
assert(SimpleTweaksDB.swingTimerLineA == 0.95 and calls[#calls][1] == "SetLineAlpha")
ChangeTimerNumber(swing, "Liniendicke", "+")
assert(SimpleTweaksDB.swingTimerLineThickness == 2 and calls[#calls][1] == "SetLineThickness")
PageControl(swing, "Am Levelkreis des Spielerfensters verankern"):Click()
AssertPageCheckbox(PageControl(swing, "Am Levelkreis des Spielerfensters verankern"))
assert(SimpleTweaksDB.swingTimerAnchorPlayer and calls[#calls][1] == "SetPlayerFrameAnchor")

local swatchFields = {
    { "Füllfarbe und Deckkraft", "Fill color and opacity", "Circle", "SetCircleColor" },
    { "Randfarbe und Deckkraft", "Border color and opacity", "Border", "SetBorderColor" },
    { "Hintergrundfarbe und Deckkraft", "Background color and opacity", "Back", "SetBackColor" },
}
local function CheckColor(key, expected, sample)
    for index, suffix in ipairs({ "R", "G", "B", "A" }) do
        assert(SimpleTweaksDB[key .. suffix] == expected[index], key .. suffix)
        assert(sample.vertexColor[index] == expected[index], key .. suffix .. " swatch")
    end
end

local function TestTimerSwatches(page, prefix)
    for _, modern in ipairs({ true, false }) do
        local picker = NewPicker(modern)
        ColorPickerFrame = picker
        local callback = modern and "swatchFunc" or "func"
        if modern then
            assert(not picker.SetColorRGB)
            OpacitySliderFrame = nil
        else
            assert(not picker.SetupColorPickerAndShow and not picker.GetColorAlpha)
            OpacitySliderFrame = { GetValue = function() return picker.slider end }
        end
        for _, swatch in ipairs(swatchFields) do
            local key = prefix .. swatch[3]
            local button = Control(PageRow(page, swatch[1]), "")
            local initial = { SimpleTweaksDB[key .. "R"], SimpleTweaksDB[key .. "G"],
                SimpleTweaksDB[key .. "B"], SimpleTweaksDB[key .. "A"] }
            local before = #calls
            button:Click()
            assert(picker:IsShown() and picker.raised and picker.strata == window.strata)
            if swatch == swatchFields[1] then
                assert(PressEscape(window) == false and window:IsShown() and picker:IsShown())
            end
            assert(picker.hasOpacity and picker.slider == (modern and initial[4] or 1 - initial[4]))
            assert(#calls == before, "picker setup should not overwrite saved RGBA")
            CheckColor(key, initial, button.lastTexture)

            picker:SetSampleColor(0, 0.125, 0.25)
            picker[callback]()
            picker:SetSampleAlpha(0)
            picker.opacityFunc()
            assert(calls[#calls][1] == swatch[4])
            CheckColor(key, { 0, 0.125, 0.25, 0 }, button.lastTexture)
            picker:Hide()
            picker.cancelFunc(picker.previousValues)
            CheckColor(key, initial, button.lastTexture)

            button:Click()
            picker:SetSampleColor(0.375, 0, 0.5)
            picker:SetSampleAlpha(0)
            picker:Hide()
            picker[callback]()
            picker.opacityFunc()
            CheckColor(key, { 0.375, 0, 0.5, 0 }, button.lastTexture)

            button:Click()
            picker:SetSampleColor(1, 1, 1)
            picker:SetSampleAlpha(1)
            picker[callback]()
            picker:Hide()
            picker.cancelFunc(picker.previousValues)
            CheckColor(key, { 0.375, 0, 0.5, 0 }, button.lastTexture)
        end

        local key = prefix .. "Circle"
        local fill = Control(PageRow(page, swatchFields[1][1]), "")
        picker:HookScript("OnShow", function(self)
            self:SetSampleColor(0.38, 0, 0.5)
            self:SetSampleAlpha(0.001)
        end)
        fill:Click()
        picker:Hide()
        picker[callback]()
        CheckColor(key, { 0.375, 0, 0.5, 0 }, fill.lastTexture)
    end
end

TestTimerSwatches(swing, "swingTimer")
for _, swatch in ipairs(swatchFields) do
    local button = Control(PageRow(swing, swatch[1]), "")
    button:Fire("OnEnter")
    assert(GameTooltip:IsOwned(button) and GameTooltip:GetText() == swatch[1])
end
Control(PageRow(swing, swatchFields[3][1]), ""):Click()
local abandoned = ColorPickerFrame.func
local previousCalls = #calls
dropdown.choices[2].select("enUS")
assert(back:GetText() == "Back" and GameTooltip:GetText() == swatchFields[3][2])
assert(Region(pane, "Swing timer"):IsShown() and #calls == previousCalls and swing:IsShown())
for _, label in ipairs({ "Live preview", "Circle display", "Colors and opacity", "Radius line", "Position",
    "Size", "Fill direction", "Border thickness", "Line opacity", "Line thickness" }) do PageRow(swing, label) end
for _, label in ipairs({ "Filling", "Draining", "Spark", "Anchor to the player frame's level circle" }) do PageControl(swing, label) end
for _, swatch in ipairs(swatchFields) do PageRow(swing, swatch[2]) end
dropdown.choices[1].select("deDE")
nav[3]:Click()
assert(not swing:IsShown() and not ColorPickerFrame:IsShown() and not GameTooltip:IsShown())
assert(not ColorPickerFrame.func and not ColorPickerFrame.opacityFunc and not ColorPickerFrame.cancelFunc)
assert(calls[#calls][1] == "swingPreview" and calls[#calls][3] == false)
previousCalls = #calls
abandoned()
assert(#calls == previousCalls, "hidden page's picker callback is inert")
local five = EnterPage("fiveSec", "5-Sekunden-Regel")
assert(calls[#calls][1] == "fiveSecPreview" and calls[#calls][3] == true)
assert(not pcall(PageRow, five, "Position"))
ChangeTimerNumber(five, "Größe", "+")
assert(SimpleTweaksDB.fiveSecCircleSize == 12)
PageControl(five, "Zunehmend"):Click()
assert(SimpleTweaksDB.fiveSecPie == "fill")
PageControl(five, "Funke"):Click()
assert(SimpleTweaksDB.fiveSecSpark)
ChangeTimerNumber(five, "Randdicke", "+")
ChangeTimerNumber(five, "Deckkraft der Linie", "-")
ChangeTimerNumber(five, "Liniendicke", "+")
assert(SimpleTweaksDB.fiveSecBorderThickness == 2 and SimpleTweaksDB.fiveSecLineA == 0.95 and SimpleTweaksDB.fiveSecLineThickness == 2)

TestTimerSwatches(five, "fiveSec")
ColorPickerFrame = NewPicker(true)
OpacitySliderFrame = nil
Control(PageRow(five, swatchFields[1][1]), ""):Click()
abandoned = ColorPickerFrame.swatchFunc
local otherOwner = function() end
ColorPickerFrame.swatchFunc, ColorPickerFrame.opacityFunc, ColorPickerFrame.cancelFunc = otherOwner, otherOwner, otherOwner
dropdown.choices[2].select("enUS")
assert(Region(pane, "Five-second rule"):IsShown() and five:IsShown())
PageRow(five, "Live preview")
dropdown.choices[1].select("deDE")
close:Click()
assert(not window:IsShown() and not five:IsShown() and ColorPickerFrame:IsShown())
assert(ColorPickerFrame.swatchFunc == otherOwner and ColorPickerFrame.cancelFunc == otherOwner)
assert(calls[#calls][1] == "fiveSecPreview" and calls[#calls][3] == false)
previousCalls = #calls
abandoned()
assert(#calls == previousCalls, "picker taken over by another owner should not update a hidden page")
ColorPickerFrame:Hide()
SlashCmdList.SIMPLETWEAKS("optionen")
assert(Region(pane, "Kampf"):IsShown() and not back:IsShown())

local range = EnterPage("hunterRangeIndicator", "Jäger Reichweitenindikator")
PageRow(range, "Namensplakette")
PageRow(range, "Position")
local position = PageControl(range, "Links vom Lebensbalken")
assert(position.template == "WowStyle1DropdownTemplate" and #position.choices == 3 and position.width == 186)
assert(position.choices[1].isSelected("leftOfHealthBar"))
assert(position.choices[2].label == "Über dem Namen" and position.choices[3].label == "Oben links")
position.choices[2].select("aboveName")
assert(SimpleTweaksDB.hunterRangeIndicatorPosition == "aboveName" and position.text == "Über dem Namen")
assert(calls[#calls][1] == "hunterRangeIndicator" and calls[#calls][2] == SimpleTweaksDB.hunterRangeIndicator)
dropdown.choices[2].select("enUS")
assert(Region(pane, "Hunter range indicator"):IsShown())
PageRow(range, "Nameplate")
assert(position.text == "Above Name" and position.choices[1].label == "Left of Health Bar")
assert(position.choices[3].label == "Top Left")
position.choices[1].select("leftOfHealthBar")
assert(position.text == "Left of Health Bar" and SimpleTweaksDB.hunterRangeIndicatorPosition == "leftOfHealthBar")
position.choices[3].select("topLeft")
assert(position.text == "Top Left" and SimpleTweaksDB.hunterRangeIndicatorPosition == "topLeft")
dropdown.choices[1].select("deDE")
back:Click()
assert(EnterPage("hunterRangeIndicator", "Jäger Reichweitenindikator") == range and position.text == "Oben links")
back:Click()

nav[4]:Click()
local farm = EnterPage("farmHud", "FarmHUD")
PageRow(farm, "Minimap-Projektion")
local farmButtonCheck = PageControl(farm, "Minimap-Knopf anzeigen")
AssertPageCheckbox(farmButtonCheck)
assert(farmButtonCheck:GetChecked())
farmButtonCheck:Click()
assert(not SimpleTweaksDB.farmHudShowMinimapButton and calls[#calls][1] == "farmHud")
assert(messages[#messages]:find("FarmHUD-Minimap-Knopf ausgeblendet.", 1, true))
PageControl(farm, "Karte mit Blickrichtung drehen"):Click()
AssertPageCheckbox(PageControl(farm, "Karte mit Blickrichtung drehen"))
assert(SimpleTweaksDB.farmHudRotate and calls[#calls][1] == "farmHudOptions")
PageControl(farm, "Blaue Questbereiche anzeigen"):Click()
AssertPageCheckbox(PageControl(farm, "Blaue Questbereiche anzeigen"))
assert(not SimpleTweaksDB.farmHudQuestBlobs and calls[#calls][1] == "farmHudOptions")
PageControl(farm, "Groß"):Click()
assert(SimpleTweaksDB.farmHudSize == 560 and calls[#calls][1] == "farmHudOptions")
dropdown.choices[2].select("enUS")
PageRow(farm, "Minimap projection")
for _, label in ipairs({ "Rotate the map with your facing", "Show blue quest areas", "Small", "Medium", "Large" }) do
    PageControl(farm, label)
end
assert(PageControl(farm, "Show Minimap Button") == farmButtonCheck and not farmButtonCheck:GetChecked())
farmButtonCheck:Click()
assert(SimpleTweaksDB.farmHudShowMinimapButton and calls[#calls][1] == "farmHud")
assert(messages[#messages]:find("FarmHUD minimap button enabled.", 1, true))
farmButtonCheck:Click()
assert(farm:IsShown() and PageControl(farm, "Large").selected)
local largeChoice = PageControl(farm, "Large")
assert(largeChoice.quietStyle and not largeChoice.dragGrip
    and largeChoice.quietBackground.color[1] == 0.20 and largeChoice.quietBackground.color[2] == 0.15
    and not PageControl(farm, "Medium").quietSelected,
    "the selected choice uses the quiet selected fill and no drag grip")
back:Click()
local farmMasterCheck = ST.optionChecks.farmHud
farmMasterCheck:Click()
assert(not SimpleTweaksDB.farmHud and messages[#messages]:find("FarmHUD projection option disabled.", 1, true))
farmMasterCheck:Click()
assert(SimpleTweaksDB.farmHud and not SimpleTweaksDB.farmHudShowMinimapButton)
assert(messages[#messages]:find("FarmHUD projection option enabled.", 1, true))
dropdown.choices[1].select("deDE")
farmMasterCheck:Click()
assert(messages[#messages]:find("FarmHUD-Projektion in den Einstellungen deaktiviert.", 1, true))
farmMasterCheck:Click()
assert(messages[#messages]:find("FarmHUD-Projektion in den Einstellungen aktiviert.", 1, true))

local emotePage = EnterPage("emoteWheel", "Emote-Rad")
PageRow(emotePage, "Räder")
assert(PageControl(emotePage, "3 Räder").selected)
assert(not PageControl(emotePage, "1 Rad").selected and not PageControl(emotePage, "2 Räder").selected)
PageControl(emotePage, "1 Rad"):Click()
assert(SimpleTweaksDB.emoteWheelCount == 1 and PageControl(emotePage, "1 Rad").selected)
assert(not PageControl(emotePage, "3 Räder").selected)
PageControl(emotePage, "2 Räder"):Click()
assert(SimpleTweaksDB.emoteWheelCount == 2 and PageControl(emotePage, "2 Räder").selected)
PageControl(emotePage, "Position zurücksetzen"):Click()
local showClickButton = PageControl(emotePage, "Klick-Button anzeigen")
assert(showClickButton:GetChecked())
showClickButton:Click()
assert(SimpleTweaksDB.emoteWheelShowButton == false and messages[#messages]:find("Klick-Button ausgeblendet.", 1, true))
showClickButton:Click()
assert(SimpleTweaksDB.emoteWheelShowButton and messages[#messages]:find("Klick-Button angezeigt.", 1, true))
local hideTooltip = PageControl(emotePage, "Button-Tooltip ausblenden")
assert(not hideTooltip:GetChecked())
hideTooltip:Click()
assert(SimpleTweaksDB.emoteWheelHideButtonTooltip and messages[#messages]:find("Der Button zeigt keinen Tooltip.", 1, true))
hideTooltip:Click()
assert(not SimpleTweaksDB.emoteWheelHideButtonTooltip and messages[#messages]:find("Der Button zeigt den Tooltip.", 1, true))
PageRow(emotePage, "Tastenbelegung")
PageRow(emotePage, "Rad anpassen")
local namesOnly = PageControl(emotePage, "Nur den Namen anzeigen")
assert(not namesOnly:GetChecked())
namesOnly:Click()
assert(SimpleTweaksDB.emoteWheelNamesOnly and messages[#messages]:find("Nur der Emote-Name wird angezeigt.", 1, true))
namesOnly:Click()
assert(not SimpleTweaksDB.emoteWheelNamesOnly)
local hideIcons = PageControl(emotePage, "Icons ausblenden")
assert(not hideIcons:GetChecked())
hideIcons:Click()
assert(SimpleTweaksDB.emoteWheelHideListIcons and messages[#messages]:find("Die Emote-Liste zeigt nur Text.", 1, true))
hideIcons:Click()
assert(not SimpleTweaksDB.emoteWheelHideListIcons and messages[#messages]:find("Die Emote-Liste zeigt Icons.", 1, true))
assert(SimpleTweaksEmotePick == nil, "the legacy inline emote picker is removed from main settings")
assert(SimpleTweaksEmoteWheelName == nil, "the redundant wheel-name input is removed from main settings")
for _, frame in ipairs(frames) do
    if frame.owner and frame.owner.owner == emotePage then
        assert(not frame.slot, "the legacy inline wheel preview is removed from main settings")
        assert(not frame.listSlot, "the legacy inline emote list is removed from main settings")
        assert(frame.template ~= "InputBoxTemplate", "no redundant list-management input remains in main settings")
    end
end
assert(not pcall(PageRow, emotePage, "Dieses Rad") and not pcall(PageRow, emotePage, "Name")
    and not pcall(PageControl, emotePage, "Rad zurücksetzen"),
    "redundant list management controls are removed from main emote settings")
PageControl(emotePage, "Liste"):Click()
assert(SimpleTweaksDB.emoteWheelStyle == "list")
PageRow(emotePage, "Listen")
PageRow(emotePage, "Liste anpassen")
PageRow(emotePage, "Anzahl Listen")
assert(not pcall(PageRow, emotePage, "Diese Liste") and not pcall(PageControl, emotePage, "Liste zurücksetzen"))
assert(PageControl(emotePage, "1 Liste") and not PageControl(emotePage, "1 Liste").selected)
assert(PageControl(emotePage, "2 Listen").selected)
assert(PageControl(emotePage, "3 Listen") and not PageControl(emotePage, "3 Listen").selected)
PageControl(emotePage, "Rad"):Click()
assert(SimpleTweaksDB.emoteWheelStyle == "wheel")
PageRow(emotePage, "Räder")
assert(PageControl(emotePage, "2 Räder").selected)
local emoteKey = PageControl(emotePage, "Tastenkürzel: F8")
local resetPosition = PageControl(emotePage, "Position zurücksetzen")
assert(emoteKey.width == 228 and resetPosition.width == emoteKey.width)
assert(resetPosition.point[1] == "LEFT" and not resetPosition.point[2])
local emoteListener
for _, frame in ipairs(frames) do
    if frame.owner == emotePage and frame.events and frame.events.UPDATE_BINDINGS then
        emoteListener = frame
    end
end
assert(emoteListener and not emoteListener.keyboard)
inCombat = true
emoteKey:Click()
assert(not emoteListener.keyboard and emoteKey:GetText() == ST.GetUIString("binding.combat"))
inCombat = false
emoteListener:Fire("OnEvent", "PLAYER_REGEN_ENABLED")
assert(emoteKey:GetText() == "Tastenkürzel: F8")
emoteKey:Click()
assert(emoteListener.keyboard and emoteKey:GetText() == ST.GetUIString("binding.listening"))
emoteListener:Fire("OnKeyDown", "F3")
assert(emoteListener.keyboard and emoteKeys[1] == "F8" and savedBindings == 0)
emoteListener:Fire("OnKeyDown", "G")
assert(not emoteListener.keyboard and emoteKeys[1] == "G" and savedBindings == 1)
assert(emoteKey:GetText() == "Tastenkürzel: G")
savedBindings = 0
local useFavorites = PageControl(emotePage, "Favoriten verwenden")
assert(not useFavorites:GetChecked())
useFavorites:Click()
assert(SimpleTweaksDB.emoteWheelFavorites)
assert(messages[#messages]:find("Favoriten stehen an erster Stelle.", 1, true))
do
    local savedMoveLayout = {}
    for wheel, slots in pairs(SimpleTweaksDB.emoteWheelLayout or {}) do
        savedMoveLayout[wheel] = {}
        for slot, token in pairs(slots) do savedMoveLayout[wheel][slot] = token end
    end
    for slot = 1, 6 do ST.ClearEmoteWheelSlot(1, slot) end
    for slot, token in ipairs({ "AGREE", "HELLO", "BYE", "WAVE" }) do
        ST.SetEmoteWheelSlot(1, slot, token)
    end
    local refreshMoveCount = 0
    local originalWheelRefresh = ST.RefreshEmoteWheel
    ST.RefreshEmoteWheel = function() refreshMoveCount = refreshMoveCount + 1 end
    assert(ST.MoveEmoteWheelSlot(1, 2, 4), "moving to an occupied slot succeeds")
    local movedTokens = ST.EmoteWheelTokens(1)
    assert(movedTokens[1] == "AGREE" and movedTokens[2] == "BYE" and movedTokens[3] == "WAVE"
        and movedTokens[4] == "HELLO", "an occupied drop inserts stably in either direction")
    assert(refreshMoveCount == 1, "a successful move stores and refreshes once")
    assert(ST.MoveEmoteWheelSlot(1, 4, 2), "moving upward to an occupied slot succeeds")
    movedTokens = ST.EmoteWheelTokens(1)
    assert(movedTokens[1] == "AGREE" and movedTokens[2] == "HELLO" and movedTokens[3] == "BYE"
        and movedTokens[4] == "WAVE", "upward insertion shifts intervening rows stably")
    ST.ClearEmoteWheelSlot(1, 5)
    ST.ClearEmoteWheelSlot(1, 6)
    assert(ST.MoveEmoteWheelSlot(1, 4, 6), "moving into an empty slot succeeds")
    movedTokens = ST.EmoteWheelTokens(1)
    assert(movedTokens[4] == nil and movedTokens[5] == nil and movedTokens[6] == "WAVE"
        and SimpleTweaksDB.emoteWheelLayout[1][4] == false,
        "an empty drop preserves intervening rows and the explicit empty source")
    ST.ClearEmoteWheelSlot(1, 10)
    local refreshBeforeInvalid = refreshMoveCount
    assert(not ST.MoveEmoteWheelSlot(1, 10, 4) and not ST.MoveEmoteWheelSlot(1, 1, 1)
        and not ST.MoveEmoteWheelSlot(1, 1.5, 2) and not ST.MoveEmoteWheelSlot(1, 1, 21),
        "empty, self, fractional, and out-of-range moves are rejected")
    assert(refreshMoveCount == refreshBeforeInvalid, "invalid moves do not persist or refresh")
    SimpleTweaksDB.emoteWheelLayout = next(savedMoveLayout) and savedMoveLayout or nil
    ST.RefreshEmoteWheel = originalWheelRefresh
end
useFavorites:Click()
assert(not SimpleTweaksDB.emoteWheelFavorites)
dropdown.choices[2].select("enUS")
PageRow(emotePage, "Wheels")
PageRow(emotePage, "Number of wheels")
PageRow(emotePage, "Key binding")
PageRow(emotePage, "Edit wheel")
assert(PageControl(emotePage, "Show only the name"))
assert(PageControl(emotePage, "Show click button"))
assert(emoteKey:GetText() == "Shortcut: G")
for _, label in ipairs({ "1 wheel", "2 wheels", "3 wheels", "Reset position", "Wheel", "List" }) do
    PageControl(emotePage, label)
end
assert(PageControl(emotePage, "2 wheels").selected)
PageControl(emotePage, "List"):Click()
PageRow(emotePage, "Lists")
PageRow(emotePage, "Number of lists")
assert(PageControl(emotePage, "1 list") and PageControl(emotePage, "2 lists").selected and PageControl(emotePage, "3 lists"))
PageControl(emotePage, "Wheel"):Click()
PageRow(emotePage, "Wheels")
PageControl(emotePage, "3 wheels"):Click()
assert(SimpleTweaksDB.emoteWheelCount == 3 and PageControl(emotePage, "3 wheels").selected)
dropdown.choices[1].select("deDE")
local emoteCheck = ST.optionChecks.emoteWheel
local emoteEnabled = SimpleTweaksDB.emoteWheel
emoteCheck:Click()
assert(SimpleTweaksDB.emoteWheel == not emoteEnabled)
assert(messages[#messages]:find(emoteEnabled and "Emote-Rad deaktiviert." or "Emote-Rad aktiviert.", 1, true))
emoteCheck:Click()
assert(SimpleTweaksDB.emoteWheel == emoteEnabled)
back:Click()

local loot = EnterPage("instantLoot", "Sofort plündern")
PageRow(loot, "Beuteanzeige")
PageControl(loot, "Lootfenster anzeigen"):Click()
assert(not SimpleTweaksDB.lootReceiptEnabled and calls[#calls][1] == "lootReceiptEnabled" and calls[#calls][2] == false)
assert(messages[#messages]:find("Lootfenster deaktiviert.", 1, true))
dropdown.choices[2].select("enUS")
assert(Region(pane, "Instant loot"):IsShown())
PageRow(loot, "Loot display")
assert(not PageControl(loot, "Show loot receipt"):GetChecked())
dropdown.choices[1].select("deDE")
nav[5]:Click()
assert(not loot:IsShown() and Region(pane, "Screenshots"):IsShown())

local screenshot = EnterPage("hideInterfaceScreenshot", "Screenshots und Forever Vistas")
for _, label in ipairs({ "Tastenbelegung", "Bildqualität", "Forever Vistas" }) do PageRow(screenshot, label) end
local captureKey = PageControl(screenshot, "Tastenkürzel: F1")
assert(captureKey.width == 228 and captureKey.Text.wordWrap)
local listener
for _, frame in ipairs(frames) do
    if frame.owner == screenshot and frame.events.UPDATE_BINDINGS then listener = frame end
end
assert(listener and not listener.keyboard and listener.events.PLAYER_REGEN_DISABLED and listener.events.PLAYER_REGEN_ENABLED)
inCombat = true
captureKey:Click()
assert(not listener.keyboard and captureKey:GetText() == ST.GetUIString("binding.combat"))
inCombat = false
listener:Fire("OnEvent", "PLAYER_REGEN_ENABLED")
assert(captureKey:GetText() == "Tastenkürzel: F1")
captureKey:Click()
assert(listener.keyboard and captureKey:GetText() == ST.GetUIString("binding.listening"))
listener:Fire("OnKeyDown", "F3")
assert(listener.keyboard and keys[1] == "F1" and savedBindings == 0)
assert(captureKey:GetText() == ST.GetUIString("binding.conflict"))
dropdown.choices[2].select("enUS")
assert(back:GetText() == "Back" and Region(pane, "Screenshots and Forever Vistas"):IsShown())
assert(screenshot:IsShown() and listener.keyboard and captureKey:GetText() == "Key already in use. Choose another key or press Esc.")
for _, label in ipairs({ "Key binding", "Image quality", "Forever Vistas" }) do PageRow(screenshot, label) end
for _, label in ipairs({ "Enable Forever Vistas Capture", "Optimize screenshot quality",
    "Restore original settings" }) do PageControl(screenshot, label) end
dropdown.choices[1].select("deDE")
listener:Fire("OnKeyDown", "F4")
assert(not listener.keyboard and keys[1] == "F4" and keys[2] == "F2" and savedBindings == 1)
assert(captureKey.text == "Tastenkürzel: F4")
failSaveCount = 1
captureKey:Click()
listener:Fire("OnKeyDown", "F5")
assert(listener.keyboard and keys[1] == "F4" and keys[2] == "F2" and savedBindings == 3)
assert(captureKey:GetText() == ST.GetUIString("binding.saveFailed"))
listener:Fire("OnKeyDown", "ESCAPE")
assert(not listener.keyboard and not listener.scripts.OnKeyDown and captureKey:GetText() == "Tastenkürzel: F4")
assert(PressEscape(window) and window:IsShown() and screenshot:IsShown())
captureKey:Click()
assert(listener.keyboard)
assert(PressEscape(window) and not listener.keyboard and window:IsShown() and screenshot:IsShown())
listener:Fire("OnKeyDown", "ESCAPE")
assert(not listener.keyboard and window:IsShown())

failSaveCount, failSetKey = 1, "F4"
captureKey:Click()
listener:Fire("OnKeyDown", "F6")
assert(not listener.keyboard and captureKey:GetText() == ST.GetUIString("binding.restoreFailed"))
failSetKey = nil
keys = {}
listener:Fire("OnEvent", "UPDATE_BINDINGS")
assert(captureKey:GetText() == "Tastenkürzel: Nicht belegt")
keys = { "F4", "F2" }
listener:Fire("OnEvent", "UPDATE_BINDINGS")
captureKey:Click()
inCombat = true
listener:Fire("OnEvent", "PLAYER_REGEN_DISABLED")
assert(not listener.keyboard and not listener.scripts.OnKeyDown)
inCombat = false
PageControl(screenshot, "Forever Vistas Capture aktivieren"):Click()
AssertPageCheckbox(PageControl(screenshot, "Forever Vistas Capture aktivieren"))
assert(SimpleTweaksDB.fvCaptureEnabled)
local optimize = PageControl(screenshot, "Screenshot-Qualität optimieren")
local revert = PageControl(screenshot, "Originale Einstellungen wiederherstellen")
assert(not revert.enabled)
optimize:Click()
assert(calls[#calls][1] == "optimize")
SimpleTweaksDB.screenshotQualityBackup = { format = "jpg", quality = "8" }
optimize:Click()
assert(revert.enabled)
revert:Click()
assert(calls[#calls][1] == "revert")
captureKey:Click()
assert(listener.keyboard)
ST.testVistaHistoryPanel:SelectCapture()
assert(screenshot:IsShown() and not listener.keyboard)

local function AssertCaptureStopped()
    assert(not screenshot:IsShown() and not listener.keyboard and not listener.scripts.OnKeyDown and not next(listener.events))
    assert(captureKey:GetText() == "Tastenkürzel: F4")
end
captureKey:Click()
back:Click()
AssertCaptureStopped()
EnterPage("hideInterfaceScreenshot", "Screenshots und Forever Vistas")
captureKey:Click()
nav[3]:Click()
AssertCaptureStopped()
assert(nav[3].selected and Region(pane, "Kampf"):IsShown())

nav[5]:Click()
EnterPage("hideInterfaceScreenshot", "Screenshots und Forever Vistas")
captureKey:Click()
close:Click()
AssertCaptureStopped()
assert(not window:IsShown() and not back:IsShown())

SlashCmdList.SIMPLETWEAKS("optionen")
nav[4]:Click()
search:SetText("Geistregeneration")
AssertVisible({ "fiveSec" })
dropdown.choices[2].select(dropdown.choices[2].value)
assert(window:IsShown() and SimpleTweaksOptionsWindow == window)
assert(ST.GetUILocale() == "enUS" and SimpleTweaksDB.uiLanguage == "enUS")
assert(dropdown:GetText() == "English" and dropdown.choices[2].isSelected("enUS"))
assert(Region(sidebar, "Language"):IsShown() and Region(pane, "Search"):IsShown())
assert(Region(pane, "Search results"):IsShown() and search.Instructions.text == "Search all tweaks")
assert(Region(list, ST.GetUIString("searchEmpty")):IsShown())
AssertVisible({})
search:SetText("spirit-based")
AssertVisible({ "fiveSec" })
assert(nav[4].selected and nav[4]:GetText() == "World & convenience")
assert(Region(list, "Combat"):IsShown())
search.clearButton:Click()
assert(Region(pane, "World & convenience"):IsShown())
AssertVisible({ "disableMapFade", "farmHud", "instantLoot", "emoteWheel" })
assert(pageButtons[ST.optionChecks.swingTimer.owner].text == "Settings")
assert(ST.optionChecks.swingTimer.Text.text == "Swing timer")
for _, entry in ipairs(entries) do
    local check = ST.optionChecks[entry.key]
    assert(check.Text.text == ST.GetUIString(entry.label) and check.Text.text ~= entry.label)
    assert(check.owner.fontStrings[1].text == ST.GetUIString(entry.description))
    assert(check.owner.fontStrings[1].text ~= entry.description)
end
SlashCmdList.SIMPLETWEAKS("schwung aus")
assert(not SimpleTweaksDB.swingTimer and not ST.optionChecks.swingTimer:GetChecked())
assert(messages[#messages]:find("Swing timer disabled.", 1, true))
local savedLanguage = SimpleTweaksDB.uiLanguage
dropdown.choices[1].select(dropdown.choices[1].value)
assert(Region(pane, "Welt & Komfort"):IsShown() and SimpleTweaksDB.uiLanguage == "deDE")
SimpleTweaksDB.uiLanguage = savedLanguage
assert(loadfile("SimpleTweaksEvents.lua"))()
LoadSavedVariables(frames[#frames])
assert(ST.GetUILocale() == "enUS" and dropdown:GetText() == "English")
dropdown.choices[1].select(dropdown.choices[1].value)
SlashCmdList.SIMPLETWEAKS("map on")
assert(SimpleTweaksDB.disableMapFade and ST.optionChecks.disableMapFade:GetChecked())
assert(calls[#calls][1] == "disableMapFade" and calls[#calls][2] == true)
SlashCmdList.SIMPLETWEAKS("makros aus")
assert(not SimpleTweaksDB.hideMacroNames and not ST.optionChecks.hideMacroNames:GetChecked())
assert(messages[#messages]:find("Makronamen wiederhergestellt.", 1, true))

local function RunOptionsResizeChecks()
    local grip
    for _, frame in ipairs(frames) do
        if frame.owner == window and frame.normalTexture == "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up" then
            grip = frame
        end
    end
    assert(grip and grip.point[1] == "BOTTOMRIGHT" and window.resizable)
    assert(grip.highlightTexture:find("SizeGrabber%-Highlight") and grip.pushedTexture:find("SizeGrabber%-Down"))
    assert(window.minWidth == 700 and window.minHeight == 400
        and window.maxWidth == 1184 and window.maxHeight == 784)
    grip:Fire("OnMouseDown", "RightButton")
    assert(not window.sizing)

    local function BeginResize()
        cursorX, cursorY, leftMouseDown = 300, 300, true
        grip:Fire("OnMouseDown", "LeftButton")
        assert(ST.UI.IsPanelResizing(window) and grip.scripts.OnUpdate)
        return window:GetWidth(), window:GetHeight()
    end

    local function MoveResize(startWidth, startHeight, width, height)
        local scale = window:GetEffectiveScale()
        cursorX = 300 + (width - startWidth) * scale
        cursorY = 300 - (height - startHeight) * scale
        grip:Fire("OnUpdate")
    end

    local function Resize(width, height)
        local left, top = window:GetLeft(), window:GetTop()
        local startWidth, startHeight = BeginResize()
        assert(window.point[1] == "TOPLEFT" and window.point[2] == UIParent and window.point[3] == "BOTTOMLEFT")
        assert(window:GetLeft() == left and window:GetTop() == top, "resize start preserves the panel position")
        assert(not window.clamped and #window.registeredDrag == 0)
        assert(window.maxWidth <= UIParent.width - left and window.maxHeight <= top)
        window:Fire("OnDragStart")
        assert(not window.moving, "window drag cannot start during resizing")
        assert(captureKey.width == math.min(228, scroll.width - 24))
        MoveResize(startWidth, startHeight, width, height)
        assert(list.width == scroll.width and sidebar.width == 170)
        assert(scroll.offset <= list.height - scroll.height)
        leftMouseDown = false
        grip:Fire("OnMouseUp", "LeftButton")
        assert(not ST.UI.IsPanelResizing(window) and not grip.scripts.OnUpdate and window.clamped and #window.registeredDrag == 1)
        assert(window.maxWidth == math.max(1, UIParent.width - 16))
        assert(window.maxHeight == math.max(1, UIParent.height - 16))
        assert(SimpleTweaksDB.optionsWidth == window.width and SimpleTweaksDB.optionsHeight == window.height)
    end

    nav[1]:Click()
    local combo = ST.optionChecks.comboPoints
    local description = combo.owner.fontStrings[1]
    Resize(1010, 620)
    local wideLabel = combo.Text.width
    local wideDescription = description:GetStringHeight()
    scroll:SetVerticalScroll(90)
    Resize(100, 100)
    assert(window.width == 700 and window.height == 400 and scroll.width == 450 and scroll.height == 261)
    assert(combo.Text.width < wideLabel and scroll.offset == 90)
    assert(description:GetStringHeight() > wideDescription and combo.owner.height > 51)
    assert(pageButtons[ST.optionChecks.swingTimer.owner].width == 108)
    scroll:SetVerticalScroll(0)

    for _, locale in ipairs({ "deDE", "enUS" }) do
        ST.SetUILocale(locale)
        for _, button in ipairs(nav) do
            button:Click()
            Resize(900, 600)
            Resize(700, 400)
            assert(scroll.offset == 0)
        end
    end

    ST.SetUILocale("deDE")
    nav[1]:Click()
    search:SetText("  E  ")
    scroll:SetVerticalScroll(68)
    for _, entry in ipairs(entries) do
        if entry.page then
            local page = EnterPage(entry.key, pageTitles[entry.page])
            local before = #calls
            local smallHeight = page.height
            Resize(980, 600)
            SortPageRows(page)
            Resize(700, 400)
            assert(page.height == smallHeight and #calls == before)
            back:Click()
            assert(nav[1].selected and search:GetText() == "  E  " and scroll.offset == 68)
        end
    end
    search.clearButton:Click()
    EnterPage("hideInterfaceScreenshot", "Screenshots und Forever Vistas")
    assert(revert.point[3] == "BOTTOMLEFT" and captureKey.width == 228)
    captureKey:Click()
    Resize(900, 650)
    assert(revert.point[3] == "TOPRIGHT" and captureKey.width == 228 and listener.keyboard)
    dropdown.choices[2].select("enUS")
    Resize(700, 400)
    assert(revert.point[3] == "BOTTOMLEFT" and captureKey.width == 228 and listener.keyboard and captureKey:GetText() == "Press a key or Esc to cancel")
    dropdown.choices[1].select("deDE")
    back:Click()
    AssertCaptureStopped()

    Resize(5000, 5000)
    local preferredWidth = math.min(1184, UIParent.width - window.point[4])
    local preferredHeight = math.min(784, window.point[5])
    assert(window.width == preferredWidth and window.height == preferredHeight)
    local left, top = window:GetLeft(), window:GetTop()
    local width, height = window:GetSize()
    local savedWidth, savedHeight = SimpleTweaksDB.optionsWidth, SimpleTweaksDB.optionsHeight
    BeginResize()
    local sizingMaxWidth, sizingMaxHeight = window.maxWidth, window.maxHeight
    window:Fire("OnDragStop")
    assert(ST.UI.IsPanelResizing(window) and window.maxWidth == sizingMaxWidth and window.maxHeight == sizingMaxHeight)
    UIParent:SetSize(800, 600)
    assert(ST.UI.IsPanelResizing(window) and window.maxWidth == sizingMaxWidth and window.maxHeight == sizingMaxHeight)
    assert(window:GetLeft() == left and window:GetTop() == top and window.width == width and window.height == height)
    assert(SimpleTweaksDB.optionsWidth == savedWidth and SimpleTweaksDB.optionsHeight == savedHeight)
    window:Fire("OnDragStop")
    assert(ST.UI.IsPanelResizing(window), "window drag-stop cannot end the resize")
    leftMouseDown = false
    grip:Fire("OnUpdate")
    grip:Fire("OnMouseUp", "LeftButton")
    local screenMaxWidth, screenMaxHeight = 784, 584
    assert(not ST.UI.IsPanelResizing(window) and window.clamped)
    assert(window.minWidth == 700 and window.minHeight == 400)
    assert(window.maxWidth == screenMaxWidth and window.maxHeight == screenMaxHeight)
    assert(window.width == screenMaxWidth and window.height == screenMaxHeight)
    assert(SimpleTweaksDB.optionsWidth == preferredWidth and SimpleTweaksDB.optionsHeight == preferredHeight)

    UIParent:SetSize(400, 390)
    assert(window.width == 384 and window.height == 374)
    assert(SimpleTweaksDB.optionsWidth == preferredWidth and SimpleTweaksDB.optionsHeight == preferredHeight)
    local tinyRange = EnterPage("hunterRangeIndicator", "Jäger Reichweitenindikator")
    assert(position.width < 186 and position.point[1] == "TOPLEFT")
    SortPageRows(tinyRange)
    back:Click()
    local tinyScreenshot = EnterPage("hideInterfaceScreenshot", "Screenshots und Forever Vistas")
    assert(captureKey.width < 228)
    local captureCheckbox = PageControl(tinyScreenshot, "Forever Vistas Capture aktivieren")
    AssertPageCheckbox(captureCheckbox)
    assert(captureCheckbox.Text:GetStringHeight() > captureCheckbox:GetHeight())
    assert(captureCheckbox.hitInsets[3] < 0 and captureCheckbox.hitInsets[4] < 0)
    dropdown.choices[2].select("enUS")
    captureKey:Click()
    assert(listener.keyboard and captureKey.height > 24 and captureKey:GetText() == "Press a key or Esc to cancel")
    listener:Fire("OnKeyDown", "ESCAPE")
    assert(not listener.keyboard and captureKey.height >= 24)
    assert(PressEscape(window) and window:IsShown() and tinyScreenshot:IsShown())
    dropdown.choices[1].select("deDE")
    back:Click()
    assert(not tinyScreenshot:IsShown())

    UIParent:SetSize(1200, 800)
    assert(window.width == preferredWidth and window.height == preferredHeight, "expanding the screen restores preferred dimensions")
    assert(SimpleTweaksDB.optionsWidth == preferredWidth and SimpleTweaksDB.optionsHeight == preferredHeight)
    local narrowFarm = EnterPage("farmHud", "FarmHUD")
    local sizeRow = PageRow(narrowFarm, "Größe")
    local small, medium, large = Control(sizeRow, "Klein"), Control(sizeRow, "Mittel"), Control(sizeRow, "Groß")
    local normalHeight = sizeRow.height
    UIParent:SetSize(500, 390)
    assert(medium.point[2] == small and medium.point[3] == "TOPRIGHT")
    assert(large.point[2] == small and large.point[3] == "TOPLEFT" and large.point[5] == -small.height - 4)
    assert(sizeRow.height > normalHeight and small.width == 78 and medium.width == 78 and large.width == 78)
    UIParent:SetSize(400, 390)
    assert(medium.point[2] == small and medium.point[3] == "TOPLEFT")
    assert(large.point[2] == medium and large.point[3] == "TOPLEFT")
    assert(sizeRow.height >= 3 * large.height and large.width == 78)
    UIParent:SetSize(1200, 800)
    SortPageRows(narrowFarm)
    assert(window.width == preferredWidth and window.height == preferredHeight)
    assert(large.point[2] == medium and large.point[3] == "TOPRIGHT" and sizeRow.height == normalHeight)
    back:Click()

    local function TestFlushEdgeResize(width, height)
        window:ClearAllPoints()
        window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", UIParent.width - width, height)
        window:SetSize(width, height)
        ST.UI.SetPanelResizeBounds(window, 700, 400, 1184, 784)
        local startWidth, startHeight = BeginResize()
        assert(window.width <= window.maxWidth and window.height <= window.maxHeight)
        MoveResize(startWidth, startHeight, width, height)
        assert(window.width == width and window.height == height, "zero pointer movement must preserve size at the screen edge")
        MoveResize(startWidth, startHeight, width + 1, height + 1)
        assert(window.width == width and window.height == height, "outward movement must stop at the screen edge")
        MoveResize(startWidth, startHeight, width - 1, height - 1)
        if width == 700 then
            assert(window.width == 700 and window.height == 400, "the minimum size must hold at the screen edge")
        else
            assert(window.width == width - 1 and window.height == height - 1, "inward movement should resize smoothly")
        end
        leftMouseDown = false
        grip:Fire("OnMouseUp", "LeftButton")
        assert(SimpleTweaksDB.optionsWidth == window.width and SimpleTweaksDB.optionsHeight == window.height)
    end

    TestFlushEdgeResize(700, 400)
    TestFlushEdgeResize(900, 600)

    window:ClearAllPoints()
    window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 100, 600)
    window:SetSize(700, 400)
    window.scale = 2
    ST.UI.SetPanelResizeBounds(window, 700, 400, 1184, 784)
    local minStartWidth, minStartHeight = BeginResize()
    MoveResize(minStartWidth, minStartHeight, 699, 399)
    assert(window.width == 700 and window.height == 400, "minimum size must hold before reversing")
    MoveResize(minStartWidth, minStartHeight, 701, 401)
    assert(window.width == 701 and window.height == 401, "reversing at minimum must follow the cursor immediately")
    leftMouseDown = false
    grip:Fire("OnUpdate")
    assert(not ST.UI.IsPanelResizing(window) and not grip.scripts.OnUpdate,
        "polling must stop the drag after release even if OnMouseUp was lost")
    window.scale = nil

    local startWidth, startHeight = BeginResize()
    MoveResize(startWidth, startHeight, 882.5, 572.5)
    close:Click()
    assert(not ST.UI.IsPanelResizing(window) and SimpleTweaksDB.optionsWidth == 882.5 and SimpleTweaksDB.optionsHeight == 572.5)
    assert(loadfile("SimpleTweaksOptions.lua"))()
    ST.OpenOptions()
    local reopened = assert(SimpleTweaksOptionsWindow)
    assert(reopened ~= window and reopened.width == 882.5 and reopened.height == 572.5)

    local oldClient = NewWidget()
    oldClient.SetResizeBounds = false
    ST.UI.SetPanelResizeBounds(oldClient, 700, 400, 1184, 784)
    assert(oldClient.minWidth == 700 and oldClient.minHeight == 400 and oldClient.maxWidth == 1184 and oldClient.maxHeight == 784)
end
RunOptionsResizeChecks()

do
    local function ExpectMessage(command, text)
        SlashCmdList.SIMPLETWEAKS(command)
        assert(messages[#messages]:find(text, 1, true), messages[#messages])
    end

    ExpectMessage("map", "Karte nicht ausblenden: an. /tweaks karte an|aus")
    ExpectMessage("makros off", "Verwendung: /tweaks makros an|aus")
    ExpectMessage("emote", "Emote-Rad: an. /tweaks emote an|aus")
    assert(BINDING_NAME_SIMPLETWEAKS_CLEAN_SCREENSHOT == "Screenshot mit SimpleTweaks")
    assert(BINDING_NAME_SIMPLETWEAKS_TOGGLE_FARMHUD == "FarmHUD-Projektion umschalten")
    assert(BINDING_NAME_SIMPLETWEAKS_TOGGLE_EMOTE_WHEEL == "Emote-Rad halten")

    assert(loadfile("SimpleTweaksScreenshot.lua"))()
    SimpleTweaksDB.screenshotQualityBackup = nil
    assert(not ST.RevertScreenshotQuality())
    assert(messages[#messages]:find("Es sind keine ursprünglichen Screenshot-Einstellungen gespeichert.", 1, true))

    assert(loadfile("SimpleTweaksVistaCapture.lua"))()
    SimpleTweaksDB.vistaHistory = {}
    local historyPanel = ST.CreateVistaHistoryPanel(UIParent)
    assert(historyPanel and Region(historyPanel, "Noch keine Vistas aufgenommen."):IsShown())
    local historyRow
    local historyRows, historyInput = {}, nil
    for _, frame in ipairs(frames) do
        if frame.owner == historyPanel then
            if frame.quietStyle and not frame.dragGrip then
                assert(frame.label.justifyH == "LEFT" and frame.label.font == "GameFontHighlightSmall"
                    and frame.quietBackground.color[1] == 0.10,
                    "Vista captures are quiet selectable rows without a drag grip")
                historyRows[#historyRows + 1] = frame
            elseif frame.template == "InputBoxTemplate" then
                historyInput = frame
            end
        end
    end
    historyRow = historyRows[1]
    assert(#historyRows == 10 and historyInput, "the inline list has ten buttons and a code field")
    for _, row in ipairs(historyRows) do
        assert(row.points.TOPLEFT[2] == 0 and row.points.RIGHT[2] == 0 and row.points.RIGHT[3] == 0)
    end
    local inputLeft = historyInput.points.TOPLEFT
    local inputRight = historyInput.points.RIGHT
    local historyInstruction = Region(historyPanel, "Aufnahme auswählen und Strg+C drücken:")
    assert(inputLeft[2] == historyInstruction and inputLeft[3] == "BOTTOMLEFT" and inputLeft[4] == 3,
        "the edit box left art is offset to align with the capture buttons")
    assert(inputRight[2] == historyPanel and inputRight[4] == 0,
        "the edit box right edge aligns with the capture buttons")
    local capture = { mapID = 1, x = 33.25, y = 44.12 }
    assert(ST.AddVistaCapture(capture))
    assert(not Region(historyPanel, "Noch keine Vistas aufgenommen."):IsShown())
    assert(historyRow and historyRow:IsShown() and historyRow:GetText():find("33.25, 44.12", 1, true))
    historyRow:Click()
    local historyEdit = Control(historyPanel, ST.EncodeVistaCapture(capture))
    assert(historyEdit.focused and historyEdit.highlighted)
    for index = 2, 11 do
        assert(ST.AddVistaCapture({ mapID = index, x = index, y = index }))
    end
    assert(#SimpleTweaksDB.vistaHistory == 10, "the history retains the ten latest captures")
    for index, row in ipairs(historyRows) do
        local expected = 12 - index
        assert(row:IsShown() and row:GetText():find(string.format("%.2f, %.2f", expected, expected), 1, true),
            "history rows display captures from newest to oldest")
    end
    ST.ShowVistaCaptureCode(capture)
    local copyWindow
    for _, frame in ipairs(frames) do
        if pcall(Region, frame, "Vista-Code kopieren") then copyWindow = frame end
    end
    assert(copyWindow and copyWindow:IsShown())
    local copyBox = Control(copyWindow, ST.EncodeVistaCapture(capture))
    assert(copyBox.focused and copyBox.highlighted)
    ST.SetUILocale("enUS")
    assert(not Region(historyPanel, "No Vistas captured yet."):IsShown())
    assert(Region(historyPanel, "Select a capture and press Ctrl+C:"):IsShown())
    assert(Region(copyWindow, "Copy Vista code"):IsShown() and copyBox.focused)
    assert(Region(copyWindow, "Press Ctrl+C to copy the code:"):IsShown())
    assert(copyBox:GetText() == ST.EncodeVistaCapture(capture))
    assert(SimpleTweaksOptionsWindow:IsShown())
    function GetCurrentKeyBoardFocus() return copyBox end
    assert(PressEscape(copyWindow) == false)
    assert(copyWindow:IsShown() and SimpleTweaksOptionsWindow:IsShown())
    copyBox:Fire("OnEscapePressed")
    assert(not copyWindow:IsShown())
    GetCurrentKeyBoardFocus = nil
    assert(PressEscape(SimpleTweaksOptionsWindow))
    assert(not SimpleTweaksOptionsWindow:IsShown())
    assert(not EscapeListener(SimpleTweaksOptionsWindow):IsShown())
    ExpectMessage("map", "Keep the map visible: on. /tweaks map on|off")
    ExpectMessage("karte off", "Usage: /tweaks karte an|aus")
    ExpectMessage("fsr", "/tweaks fsr on|off")
    ExpectMessage("rad aus", "Emote wheel disabled.")
    assert(not SimpleTweaksDB.emoteWheel and not ST.optionChecks.emoteWheel:GetChecked())
    assert(not ST.RevertScreenshotQuality())
    assert(messages[#messages]:find("There are no original screenshot settings to restore.", 1, true))
    assert(BINDING_NAME_SIMPLETWEAKS_CLEAN_SCREENSHOT == "Take screenshot with SimpleTweaks")
    assert(BINDING_NAME_SIMPLETWEAKS_TOGGLE_FARMHUD == "Toggle FarmHUD projection")
    assert(BINDING_NAME_SIMPLETWEAKS_TOGGLE_EMOTE_WHEEL == "Hold emote wheel")
    SimpleTweaksDB.suppressAddonToasts = false
    assert(loadfile("SimpleTweaksEvents.lua"))()
    LoadSavedVariables(frames[#frames])
    assert(messages[#messages]:find("Loaded. Use /tweaks to open settings.", 1, true))
    assert(not SimpleTweaksDB.farmHudShowMinimapButton and SimpleTweaksDB.hunterRangeIndicatorPosition == "topLeft")
end

print("native resize, settings layout, registry, search, navigation, locales, color pickers, previews, bindings, and slash commands passed")
