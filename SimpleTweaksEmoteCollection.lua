-- Vollständige, sortierte Emote-Sammlung für die Einstellungen des Emote-Rads.
local ST = SimpleTweaks
local UI = ST.UI
local L = ST.GetUIString

local CATEGORY_ORDER = {
    "yesNo", "greetings", "celebrate", "laughter", "affection", "thinking",
    "sad", "annoyed", "group", "silly", "poses", "other",
}

local CATEGORY_BY_ID = {}
local function Assign(category, ids)
    for id in string.gmatch(ids, "%S+") do
        CATEGORY_BY_ID[id] = category
    end
end

Assign("yesNo", "AGREE APOLOGY BLANK BRB CALM COLD DISAGREE DOUBT HOLDIT NO NOD OBJECT OFFER PROMISE QUESTION READY REGRET SILENCE THANK THANKS TRUCE VETO YES YW")
Assign("greetings", "BASHFUL BEG BLINK BOW BYE CURTSEY EXCLAIM FAREWELL GASP GAZE GOODBYE GREET GRIN HAIL HELLO HI INTRODUC INTRODUCE SALUTE SHY SMILE STARE SURPRISE WAVE WELCOME WHOA WINK")
Assign("celebrate", "APPLAUD BRAVO CHEER CLAP COMMEND CONGRATS CRACK DANCE DING ENCOURAG EXCITED GLAD GLOAT GRATS HAPPY HIGHFIVE LAVISH LUCK PRAISE PROUD PULSE RAISE SHINDIG SING VICTORY WOOT YAY")
Assign("laughter", "CACKLE CHUCKLE GIGGLE GUFFAW JK LAUGH LOL ROFL SNICKER")
Assign("affection", "BITE BLUSH CHARM COMFORT CUDDLE EMBARRAS FLIRT HOLDHND HUG JEALOUS KISS LOVE MASSAGE PAT PET PINCH PURR RUFFLE SMACK SNIFF SOOTHE SPOON TAP TEASE")
Assign("thinking", "BACKPACK BROW CONFUSE CURIOUS EYE EYEBROW FIDGET FROWN HEADACHE IDEA LOOK MAP PONDER PUZZLE RASP SCRATCH SEARCH SHIFTY SHRUG THINK TWIDDLE")
Assign("sad", "BADFEEL BLEED BLOOD COWER CRY DOOM DSPPNTD FAINT FEAR LOST MERCY MOURN NERVOUS OOPS PANIC PITY PLEAD POUT SAD SCARED SHIVER SHUDDER SIGH SOB SORRY SWEAT WEEP WHINE")
Assign("annoyed", "ANGRY BLAME BRANDISH CAT CATTY DISGUSTED DOH EYEROLL FACEPALM GLARE GLOWER GROWL IMPATNT INSULT MAD MOCK MUTTER PALM REVENGE ROLLEYES RUDE SCOFF SCOLD SCOWL SHUSH SLAP SNAP SNARL SNUB SUSPCT THREAT THREATEN WARN WRATH")
Assign("group", "ATTACK CHALLENG CHARGE ENEMY FLEE FIRE FOLLOW GO GOING HEALME HELPME HURRY INCOMING LISTEN OOM PACK RETREAT SHOO SHOUT SIGNAL TALK TRAIN VOLUNTR WAIT")
Assign("silly", "AMAZE AWE BARK BOGGLE BONK BOOP BORED BOUNCE CHICKEN CRINGE CVREARS DUCK GOLFCLAP HICCUP HISS LICK MEOW MOO NOSEPICK PEON PEST POKE RAWR SHIMMY SILLY SMIRK SNEAK SNEEZE SNORT SQUEAL TICKLE VIOLIN WHISTLE WICKED")
Assign("poses", "ABSENT ARM BECKON BREATH CHEW CHUG CRSSARMS DRINK EAT FEAST FIST FLAP FLEX FLOP FOOD GROVEL HUNGRY KNEEL KNUCKLES LAY LIE PEER PIZZA POINT PRAY PUNCH ROAR SEXY SHKFIST SIT SLEEP STAND STRONG STRUT SURREND SURRENDER TAUNT THIRSTY TIRED WORK YAWN")

local SEARCH_FOLDS = { ["Ä"] = "ä", ["Ö"] = "ö", ["Ü"] = "ü", ["ẞ"] = "ß" }
local function Fold(value)
    value = value or ""
    for upper, lower in pairs(SEARCH_FOLDS) do
        value = string.gsub(value, upper, lower)
    end
    return string.lower(value)
end

local function BuildEmotes()
    local byId = {}
    local function Add(emote)
        local id = emote and (emote.id or emote.token)
        if type(id) == "string" and not byId[id] then
            byId[id] = {
                id = id,
                token = emote.token or id,
                category = CATEGORY_BY_ID[id] or "other",
            }
        end
    end
    for _, wheel in ipairs(ST.EMOTE_WHEELS or {}) do
        for _, emote in ipairs(wheel.emotes or {}) do Add(emote) end
    end
    for _, emote in ipairs(ST.EMOTE_CATALOG or {}) do Add(emote) end

    local categories = {}
    for _, id in ipairs(CATEGORY_ORDER) do
        categories[id] = {
            id = id,
            key = "emoteCollection.category." .. id,
            navKey = "emoteCollection.nav." .. id,
            emotes = {},
        }
    end
    for _, emote in pairs(byId) do
        local category = categories[emote.category]
        local idKey = "emote." .. emote.id
        local tokenKey = "emote." .. emote.token
        emote.label = L(idKey)
        if emote.label == idKey then
            emote.label = L(tokenKey, emote.id)
        end
        emote.searchText = Fold(emote.label .. "\n" .. emote.id .. "\n" .. emote.token .. "\n/" .. emote.token)
        category.emotes[#category.emotes + 1] = emote
    end
    for _, category in ipairs(CATEGORY_ORDER) do
        local emotes = categories[category].emotes
        table.sort(emotes, function(first, second)
            if first.label == second.label then return first.id < second.id end
            return first.label < second.label
        end)
    end
    local ordered = {}
    for _, id in ipairs(CATEGORY_ORDER) do
        local category = categories[id]
        if #category.emotes > 0 then ordered[#ordered + 1] = category end
    end
    return ordered
end

local panel
local searchBox
local sidebarContent
local collectionContent
local collectionScroll
local listInset
local listScroll
local listContent
local sidebarBar
local collectionBar
local listBar
local listDropdown
local refreshListDropdown
local setListDropdownWidth
local listChoices
local listRows = {}
local selectedList = 1
local listStatus
local pinnedCategory = "all"
local clearUi = {}
local dragUi = {}
local renameMenuButton
local renameBox
local renamePrompt
local renameCommand
local renameSave
local ApplyCategoryHighlight
local CategoryFromScroll
local HideClearConfirm = function() end
local categoryButtons = {}
local sectionHeaders = {}
local emptyLabel
local currentSearch = ""
local activeTooltip
local OpenContextMenu
local contextMenu
local contextOutside
local menuTitle
local menuSlash
local menuMessage
local listMenuButton
local favoritesMenuButton
local removeMenuButton
local backMenuButton
local wheelMenuButtons = {}
local replacementButtons = {}
local selectedEmote
local selectedContextSlot
local selectedWheel
local onChanged
local menuState
local menuOrigin
local rootMenuRows = 3
local menuAnchorX
local menuAnchorY
local dragGrips = {}
local virtualGrid = {
    rows = {},
    rowCount = 0,
    pool = {},
    idle = {},
    idleCount = 0,
    activeById = {},
    needed = {},
    free = {},
    visibleHeaders = {},
    catalogEmotes = {},
}
local perf = {
    enabled = false,
    stats = {},
}
local function PerfNow()
    if type(debugprofilestop) == "function" then return debugprofilestop() end
    if os and os.clock then return os.clock() * 1000 end
    return 0
end
local function PerfRecord(name, elapsedMs)
    if not perf.enabled then return end
    local entry = perf.stats[name]
    if not entry then
        entry = { calls = 0, totalMs = 0, maxMs = 0 }
        perf.stats[name] = entry
    end
    entry.calls = entry.calls + 1
    entry.totalMs = entry.totalMs + elapsedMs
    if elapsedMs > entry.maxMs then entry.maxMs = elapsedMs end
end
perf.now = PerfNow
perf.record = PerfRecord
local CloseContextMenu = function() end
local PositionContextMenu
local RefreshListColumn = function() end
local NotifyListChanged
local TILE_WIDTH, TILE_HEIGHT, TILE_GAP = 122, 25, 4
local SECTION_GAP = 12
local collectionChrome = {
    minWidth = 700,
    minHeight = 420,
    maxWidth = 1160,
    maxHeight = 650,
    screenMargin = 32,
    outerPad = 14,
    bodyTop = 42,
    columnGap = 10,
    navMin = 160,
    listMin = 230,
    panePad = 10,
    barOffset = 15,
    searchInputBorder = 5,
    searchHeight = 22,
    searchGap = 8,
    listIdleTop = 40,
    listStatusTop = 62,
    listBottom = 40,
    resizeInterval = 0.05,
}
local PLAY_TEXTURE = "Interface\\AddOns\\" .. ST.addonName .. "\\Media\\play_triangle.tga"
local DRAG_GRIP_TEXTURE = "Interface\\AddOns\\" .. ST.addonName .. "\\Media\\drag_grip.tga"
local PLAY_REST = { 0.78, 0.64, 0.40, 0.72 }
local PLAY_HOVER = { 1, 0.86, 0.48, 1 }
local SURFACE_COLORS = {
    confirmBg = { 0.08, 0.06, 0.045, 0.98 },
    confirmBorder = { 0.55, 0.39, 0.2, 0.95 },
    previewBg = { 0.10, 0.085, 0.065, 0.96 },
    previewBorder = { 0.72, 0.56, 0.30, 0.95 },
}

local function TintPlay(play, hovering)
    local icon = play and play.playIcon
    if not icon then return end
    local tint = hovering and PLAY_HOVER or PLAY_REST
    icon:SetVertexColor(tint[1], tint[2], tint[3], tint[4])
end

local function Match(emote, query)
    if query == "" then return true end
    return emote.searchText and string.find(emote.searchText, query, 1, true) ~= nil
end

local function Trim(value)
    return string.gsub(value or "", "^%s*(.-)%s*$", "%1")
end

local function CreateQuietButton(parent, fontObject)
    local button = CreateFrame("Button", nil, parent)
    button:EnableMouse(true)
    local label = button:CreateFontString(nil, "OVERLAY", fontObject or "GameFontHighlightSmall")
    label:SetPoint("LEFT", button, "LEFT", 5, 0)
    label:SetPoint("RIGHT", button, "RIGHT", -5, 0)
    label:SetJustifyH("LEFT")
    if label.SetWordWrap then label:SetWordWrap(false) end
    button.label = label
    button:SetFontString(label)
    local background = button:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints(button)
    background:SetColorTexture(0.10, 0.085, 0.065, 0.94)
    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(button)
    highlight:SetColorTexture(0.72, 0.56, 0.30, 0.14)
    button:SetHighlightTexture(highlight)
    button.quietBackground = background
    button.quietHighlight = highlight
    button.quietStyle = true
    return button
end

local function CreateQuietIconButton(parent)
    local button = CreateFrame("Button", nil, parent)
    button:EnableMouse(true)
    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(button)
    highlight:SetColorTexture(0.82, 0.64, 0.30, 0.18)
    button:SetHighlightTexture(highlight)
    button.quietHighlight = highlight
    button.quietStyle = true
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
        px, width, height = DragGripMetrics(grip.gripParent or panel)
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

local function RefreshDragGrips(force)
    local px, width, height = DragGripMetrics(panel)
    if not force and dragUi.lastPx == px then return end
    dragUi.lastPx = px
    dragUi.cachedPx, dragUi.cachedW, dragUi.cachedH = px, width, height
    for _, grip in ipairs(dragGrips) do
        LayoutDragGrip(grip, px, width, height)
    end
end
dragUi.refreshGrips = RefreshDragGrips

local function CreateDragGrip(parent, offset)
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
    if not dragUi.cachedPx then
        local px, width, height = DragGripMetrics(panel or parent)
        dragUi.cachedPx, dragUi.cachedW, dragUi.cachedH = px, width, height
        dragUi.lastPx = px
    end
    LayoutDragGrip(grip, dragUi.cachedPx, dragUi.cachedW, dragUi.cachedH)
    return grip
end

local function ClampScrollOffset(scroll)
    if not scroll then return end
    local range = math.max(0, scroll:GetVerticalScrollRange() or 0)
    local offset = scroll:GetVerticalScroll() or 0
    if offset > range then
        scroll:SetVerticalScroll(range)
    elseif offset < 0 then
        scroll:SetVerticalScroll(0)
    end
end
collectionChrome.clampScroll = ClampScrollOffset

local function FitCollectionWindow(frame)
    if not frame or UI.IsPanelResizing(frame) then return end
    local minWidth = collectionChrome.minWidth
    local minHeight = collectionChrome.minHeight
    local screenWidth = UIParent:GetWidth()
    local screenHeight = UIParent:GetHeight()
    local maxWidth = math.max(minWidth, screenWidth - collectionChrome.screenMargin)
    local maxHeight = math.max(minHeight, screenHeight - collectionChrome.screenMargin)
    local defaultWidth = math.max(minWidth, math.min(collectionChrome.maxWidth, maxWidth))
    local defaultHeight = math.max(minHeight, math.min(collectionChrome.maxHeight, maxHeight))
    local function Clamp(saved, fallback, minimum, maximum)
        local requested = tonumber(saved)
        if not requested or requested ~= requested then requested = fallback end
        return math.max(minimum, math.min(maximum, requested))
    end
    local savedWidth = SimpleTweaksDB and SimpleTweaksDB.emoteCollectionWidth
    local savedHeight = SimpleTweaksDB and SimpleTweaksDB.emoteCollectionHeight
    local width = Clamp(savedWidth, defaultWidth, minWidth, maxWidth)
    local height = Clamp(savedHeight, defaultHeight, minHeight, maxHeight)
    UI.SetPanelResizeBounds(frame, minWidth, minHeight, maxWidth, maxHeight)
    if frame:GetWidth() ~= width or frame:GetHeight() ~= height then
        frame:SetSize(width, height)
    end
end
collectionChrome.fitWindow = FitCollectionWindow

local function UpdateScrollRectTracked(scroll)
    if not scroll then return end
    local t0 = perf.enabled and PerfNow() or nil
    scroll:UpdateScrollChildRect()
    if t0 then PerfRecord("UpdateScrollChildRect", PerfNow() - t0) end
end
collectionChrome.updateScrollRect = UpdateScrollRectTracked

local function AlignSearchBox(contentWidth)
    if not searchBox or not panel or not panel.collectionInset then return end
    local pad = collectionChrome.panePad
    local border = collectionChrome.searchInputBorder
    local targetWidth = math.max(border + 1, contentWidth or collectionContent:GetWidth())
    if collectionChrome.lastSearchWidth == targetWidth then return end
    collectionChrome.lastSearchWidth = targetWidth
    searchBox:ClearAllPoints()
    searchBox:SetPoint("TOPLEFT", panel.collectionInset, "TOPLEFT", pad + border, -pad)
    searchBox:SetPoint("TOPRIGHT", panel.collectionInset, "TOPLEFT", pad + targetWidth, -pad)
    searchBox:SetHeight(collectionChrome.searchHeight)
end
collectionChrome.alignSearch = AlignSearchBox

local function ResizeChrome(width, height)
    local t0 = perf.enabled and PerfNow() or nil
    local outerPad = collectionChrome.outerPad
    local bodyTop = -collectionChrome.bodyTop
    local bodyHeight = math.max(1, height - collectionChrome.bodyTop - outerPad)
    local gap = collectionChrome.columnGap
    local pad = collectionChrome.panePad
    local barOffset = collectionChrome.barOffset
    local navWidth = math.min(176, math.max(collectionChrome.navMin, width * 0.19))
    local listWidth = math.min(230, math.max(collectionChrome.listMin, width * 0.25))
    local centerLeft = outerPad + navWidth + gap
    local listLeft = width - outerPad - listWidth
    local centerWidth = math.max(96, listLeft - centerLeft - gap)

    local bodyHeightChanged = (collectionChrome.chromeBodyH ~= bodyHeight)
    local sidebar = panel.sidebar
    local sidebarScrollWidth = math.max(1, navWidth - pad * 2 - barOffset)
    local sidebarScrollHeight = math.max(1, bodyHeight - pad * 2)
    if collectionChrome.chromeNavW ~= navWidth or bodyHeightChanged then
        sidebar:SetSize(navWidth, bodyHeight)
        panel.sidebarScroll:SetSize(sidebarScrollWidth, sidebarScrollHeight)
        collectionChrome.sidebarDirty = true
        if bodyHeightChanged then collectionChrome.sidebarRectDirty = true end
        collectionChrome.chromeNavW = navWidth
    end

    local collectionScrollWidth = math.max(1, centerWidth - pad * 2 - barOffset)
    local collectionTop = pad + collectionChrome.searchHeight + collectionChrome.searchGap
    local collectionScrollHeight = math.max(1, bodyHeight - collectionTop - pad)
    if collectionChrome.chromeCenterL ~= centerLeft then
        panel.collectionInset:SetPoint("TOPLEFT", panel, "TOPLEFT", centerLeft, bodyTop)
        collectionChrome.chromeCenterL = centerLeft
    end
    if collectionChrome.chromeCenterW ~= centerWidth or bodyHeightChanged then
        panel.collectionInset:SetSize(centerWidth, bodyHeight)
        collectionScroll:SetSize(collectionScrollWidth, collectionScrollHeight)
        if collectionChrome.lastSearchWidth and collectionChrome.lastSearchWidth > collectionScrollWidth then
            AlignSearchBox(collectionScrollWidth)
        end
        collectionChrome.catalogDirty = true
        if bodyHeightChanged then collectionChrome.catalogRectDirty = true end
        collectionChrome.chromeCenterW = centerWidth
    end

    local listTop = (listStatus and listStatus:IsShown()) and collectionChrome.listStatusTop or collectionChrome.listIdleTop
    local listTopChanged = (collectionChrome.chromeListTop ~= listTop)
    local listScrollWidth = math.max(1, listWidth - pad * 2 - barOffset)
    local listScrollHeight = math.max(1, bodyHeight - listTop - collectionChrome.listBottom)
    if collectionChrome.chromeListL ~= listLeft then
        listInset:SetPoint("TOPLEFT", panel, "TOPLEFT", listLeft, bodyTop)
        collectionChrome.chromeListL = listLeft
    end
    if collectionChrome.chromeListW ~= listWidth or bodyHeightChanged or listTopChanged then
        listInset:SetSize(listWidth, bodyHeight)
        if listScroll then
            if listTopChanged then
                listScroll:ClearAllPoints()
                listScroll:SetPoint("TOPLEFT", listInset, "TOPLEFT", pad, -listTop)
            end
            listScroll:SetSize(listScrollWidth, listScrollHeight)
        end
        collectionChrome.listDirty = true
        if bodyHeightChanged or listTopChanged then collectionChrome.listRectDirty = true end
        collectionChrome.chromeListW = listWidth
        collectionChrome.chromeListTop = listTop
    end
    collectionChrome.chromeBodyH = bodyHeight
    collectionChrome.targetNavW = navWidth
    collectionChrome.targetSidebarScrollW = sidebarScrollWidth
    collectionChrome.targetCollectionScrollW = collectionScrollWidth
    collectionChrome.targetCollectionScrollH = collectionScrollHeight
    collectionChrome.targetListW = listWidth
    collectionChrome.targetListScrollW = listScrollWidth
    collectionChrome.targetListScrollH = listScrollHeight
    collectionChrome.pendingLayout = true
    if t0 then PerfRecord("ResizeChrome", PerfNow() - t0) end
end

local function SetListStatus(text)
    if not listStatus then return end
    local nextText = (text and text ~= "") and text or ""
    local shouldShow = nextText ~= ""
    if listStatus:GetText() == nextText and listStatus:IsShown() == shouldShow then return end
    if shouldShow then
        listStatus:SetText(nextText)
        listStatus:Show()
    else
        listStatus:SetText("")
        listStatus:Hide()
    end
    if panel and panel:GetWidth() > 0 and panel:GetHeight() > 0 then
        ResizeChrome(panel:GetWidth(), panel:GetHeight())
        if collectionChrome.flushLayout then collectionChrome.flushLayout(false, false) end
    end
end
collectionChrome.setStatus = SetListStatus

local function IsAlreadyInWheel(wheelIndex, emoteId)
    local tokens = ST.EmoteWheelTokens(wheelIndex)
    for slot = 1, ST.EmoteWheelSlotCount(wheelIndex) do
        local existing = ST.EmoteByToken(tokens[slot])
        if existing and existing.id == emoteId then return true end
    end
    return false
end

local function FirstFreeSlot(wheelIndex)
    local tokens = ST.EmoteWheelTokens(wheelIndex)
    for slot = 1, ST.EmoteWheelSlotCount(wheelIndex) do
        if not tokens[slot] then return slot end
    end
end

local menuMetrics = {
    width = 224,
    firstRow = -30,
    rowHeight = 20,
    rowStep = 23,
    padX = 6,
    bottomPad = 8,
    messageExtra = 24,
}

local function MenuHeightForRows(count)
    return math.abs(menuMetrics.firstRow) + (count - 1) * menuMetrics.rowStep
        + menuMetrics.rowHeight + menuMetrics.bottomPad
end

local function CanRemoveSelectedEmote()
    if not selectedEmote then return false end
    if selectedContextSlot then
        local existing = ST.EmoteByToken(ST.EmoteWheelTokens(selectedList)[selectedContextSlot])
        if existing and existing.id == selectedEmote.id then return true end
    end
    return IsAlreadyInWheel(selectedList, selectedEmote.id)
end

local function PlaceMenuRow(button, index)
    button:Show()
    button:SetHeight(menuMetrics.rowHeight)
    button:ClearAllPoints()
    local y = menuMetrics.firstRow - (index - 1) * menuMetrics.rowStep
    button:SetPoint("TOPLEFT", contextMenu, "TOPLEFT", menuMetrics.padX, y)
    button:SetPoint("TOPRIGHT", contextMenu, "TOPRIGHT", -menuMetrics.padX, y)
end

local function ShowContextMessage(key, value)
    local message = L(key)
    menuMessage:SetText(value and message:format(value) or message)
    menuMessage:Show()
    if menuState == "root" or menuState == "lists" then
        menuMessage:ClearAllPoints()
        menuMessage:SetPoint("BOTTOMLEFT", contextMenu, "BOTTOMLEFT", 8, 7)
        menuMessage:SetPoint("BOTTOMRIGHT", contextMenu, "BOTTOMRIGHT", -8, 7)
        local baseHeight = MenuHeightForRows(menuState == "root" and rootMenuRows or 4)
        PositionContextMenu(baseHeight + menuMetrics.messageExtra, menuMetrics.width)
    end
end

local function HideContextChoices()
    listMenuButton:Hide()
    favoritesMenuButton:Hide()
    backMenuButton:Hide()
    if renameMenuButton then renameMenuButton:Hide() end
    if removeMenuButton then removeMenuButton:Hide() end
    if renameBox then renameBox:Hide() end
    if renamePrompt then renamePrompt:Hide() end
    if renameCommand then renameCommand:Hide() end
    if renameSave then renameSave:Hide() end
    for _, button in ipairs(wheelMenuButtons) do button:Hide() end
    for _, button in ipairs(replacementButtons) do button:Hide() end
end

PositionContextMenu = function(height, requestedWidth)
    local width = requestedWidth or math.min(360, math.max(240, panel:GetWidth() - 24))
    local availableHeight = math.max(1, panel:GetHeight() - 20)
    contextMenu:SetSize(width, math.min(height, availableHeight))
    contextMenu:ClearAllPoints()
    contextMenu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", menuAnchorX, menuAnchorY)
    contextMenu:SetClampedToScreen(true)
    contextMenu:SetFrameStrata("TOOLTIP")
    contextOutside:SetFrameStrata("TOOLTIP")
    contextOutside:SetFrameLevel(10)
    contextMenu:SetFrameLevel(30)
    contextOutside:Show()
    contextMenu:Show()
end

local function ShowRootMenu()
    HideContextChoices()
    menuState = "root"
    menuMessage:Hide()
    local rows = 0
    rows = rows + 1
    PlaceMenuRow(listMenuButton, rows)
    rows = rows + 1
    PlaceMenuRow(favoritesMenuButton, rows)
    if renameMenuButton then
        rows = rows + 1
        PlaceMenuRow(renameMenuButton, rows)
    end
    if removeMenuButton and CanRemoveSelectedEmote() then
        rows = rows + 1
        PlaceMenuRow(removeMenuButton, rows)
    end
    rootMenuRows = rows
    PositionContextMenu(MenuHeightForRows(rows), menuMetrics.width)
end

local function ShowListMenu()
    HideContextChoices()
    menuState = "lists"
    menuMessage:Hide()
    PlaceMenuRow(backMenuButton, 1)
    for wheelIndex = 1, 3 do
        local button = wheelMenuButtons[wheelIndex]
        button:SetText(ST.EmoteWheelName(wheelIndex))
        button.wheelIndex = wheelIndex
        PlaceMenuRow(button, wheelIndex + 1)
    end
    PositionContextMenu(MenuHeightForRows(4), menuMetrics.width)
end

local function ShowReplacementMenu(wheelIndex)
    HideContextChoices()
    menuState = "replace"
    selectedWheel = wheelIndex
    PlaceMenuRow(backMenuButton, 1)
    ShowContextMessage("emoteCollection.replacePrompt", ST.EmoteWheelName(wheelIndex))
    menuMessage:ClearAllPoints()
    menuMessage:SetPoint("TOPLEFT", contextMenu, "TOPLEFT", 8, -54)
    menuMessage:SetPoint("TOPRIGHT", contextMenu, "TOPRIGHT", -8, -54)

    local width = math.min(360, math.max(240, panel:GetWidth() - 24))
    local availableHeight = math.max(1, panel:GetHeight() - 20)
    local menuHeight = math.min(296, availableHeight)
    local slotsTop = 78
    local slotStep = math.max(16, math.min(21, (menuHeight - slotsTop - 8) / 10))
    local slotHeight = slotStep - 2
    local columnGap = 5
    local buttonWidth = math.floor((width - 16 - columnGap) / 2)
    local tokens = ST.EmoteWheelTokens(wheelIndex)
    local slotCount = ST.EmoteWheelSlotCount(wheelIndex)
    if contextMenu and contextMenu.ensureReplacements then
        contextMenu.ensureReplacements(slotCount)
    end
    for slot = 1, slotCount do
        local button = replacementButtons[slot]
        button:Show()
        button.slot = slot
        button:SetHeight(slotHeight)
        button:SetWidth(buttonWidth)
        local occupied = tokens[slot]
        local slotLabel = occupied and ST.EmoteListLabel(wheelIndex, occupied) or L("emoteCollection.emptySlot")
        button:SetText(slot .. ". " .. slotLabel)
        button:ClearAllPoints()
        local column = (slot - 1) % 2
        local row = math.floor((slot - 1) / 2)
        button:SetPoint("TOPLEFT", contextMenu, "TOPLEFT", 8 + column * (buttonWidth + columnGap),
            -(slotsTop + row * slotStep))
    end
    PositionContextMenu(menuHeight, width)
end

local function FinishAdding(wheelIndex, slot)
    ST.SetEmoteWheelSlot(wheelIndex, slot, selectedEmote.id)
    if wheelIndex == 4 and not ST.EmoteWheelFavoritesEnabled() then
        ST.SetEmoteWheelFavorites(true)
    end
    SetListStatus(nil)
    if NotifyListChanged then NotifyListChanged() end
    CloseContextMenu()
end

local function RemoveFromCurrentList()
    if not selectedEmote then return end
    local removed = false
    if selectedContextSlot then
        local existing = ST.EmoteByToken(ST.EmoteWheelTokens(selectedList)[selectedContextSlot])
        if existing and existing.id == selectedEmote.id then
            ST.ClearEmoteWheelSlot(selectedList, selectedContextSlot)
            removed = true
        end
    end
    if not removed then
        local tokens = ST.EmoteWheelTokens(selectedList)
        for slot = 1, ST.EmoteWheelSlotCount(selectedList) do
            local existing = ST.EmoteByToken(tokens[slot])
            if existing and existing.id == selectedEmote.id then
                ST.ClearEmoteWheelSlot(selectedList, slot)
                removed = true
            end
        end
    end
    if not removed then return end
    SetListStatus(nil)
    if NotifyListChanged then NotifyListChanged() end
    CloseContextMenu()
end

local function SaveListRename()
    if not selectedEmote or not renameBox then return end
    if not IsAlreadyInWheel(selectedList, selectedEmote.id) then return end
    ST.SetEmoteListLabel(selectedList, selectedEmote.id, renameBox:GetText())
    SetListStatus(nil)
    RefreshListColumn()
    CloseContextMenu()
end

local function ShowRenameMenu()
    HideContextChoices()
    menuState = "rename"
    PlaceMenuRow(backMenuButton, 1)
    local wheelName = ST.EmoteWheelName(selectedList)
    if not selectedEmote or not IsAlreadyInWheel(selectedList, selectedEmote.id) then
        menuMessage:SetText(L("emoteCollection.renameMissing"):format(wheelName))
        menuMessage:ClearAllPoints()
        menuMessage:SetPoint("TOPLEFT", contextMenu, "TOPLEFT", 10, -56)
        menuMessage:SetPoint("TOPRIGHT", contextMenu, "TOPRIGHT", -10, -56)
        menuMessage:Show()
        PositionContextMenu(92, menuMetrics.width)
        return
    end
    menuMessage:Hide()
    renamePrompt:Show()
    renamePrompt:SetText(L("emoteCollection.renamePrompt"):format(wheelName))
    renamePrompt:ClearAllPoints()
    renamePrompt:SetPoint("TOPLEFT", contextMenu, "TOPLEFT", 10, -56)
    renamePrompt:SetPoint("TOPRIGHT", contextMenu, "TOPRIGHT", -10, -56)
    renameBox:Show()
    renameBox:ClearAllPoints()
    renameBox:SetPoint("TOPLEFT", contextMenu, "TOPLEFT", 14, -73)
    renameBox:SetPoint("TOPRIGHT", contextMenu, "TOPRIGHT", -10, -73)
    renameBox:SetText(ST.EmoteListLabel(selectedList, selectedEmote.id))
    renameBox:HighlightText()
    renameBox:SetFocus()
    local token = selectedEmote.token or selectedEmote.id
    renameCommand:Show()
    renameCommand:ClearAllPoints()
    renameCommand:SetPoint("TOPLEFT", contextMenu, "TOPLEFT", 10, -98)
    renameCommand:SetPoint("TOPRIGHT", contextMenu, "TOPRIGHT", -10, -98)
    renameCommand:SetText(L("emoteCollection.renameCommand"):format("/" .. string.lower(token)))
    renameSave:Show()
    renameSave:ClearAllPoints()
    renameSave:SetPoint("TOPLEFT", contextMenu, "TOPLEFT", menuMetrics.padX, -116)
    renameSave:SetPoint("TOPRIGHT", contextMenu, "TOPRIGHT", -menuMetrics.padX, -116)
    renameSave:SetHeight(menuMetrics.rowHeight)
    PositionContextMenu(144, menuMetrics.width)
end

local function AddToWheel(wheelIndex)
    if IsAlreadyInWheel(wheelIndex, selectedEmote.id) then
        ShowContextMessage("emoteCollection.alreadyInList", ST.EmoteWheelName(wheelIndex))
        return
    end
    local slot = FirstFreeSlot(wheelIndex)
    if slot then
        FinishAdding(wheelIndex, slot)
        return
    end
    ShowReplacementMenu(wheelIndex)
end

local function CreateContextMenu()
    contextOutside = CreateFrame("Button", nil, UIParent)
    contextOutside:SetAllPoints(UIParent)
    contextOutside:EnableMouse(true)
    contextOutside:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    contextOutside:SetFrameStrata("TOOLTIP")
    contextOutside:SetScript("OnClick", function() CloseContextMenu() end)
    contextOutside:Hide()
    panel.contextOutside = contextOutside

    contextMenu = UI.CreateInset(panel)
    contextMenu:EnableMouse(true)
    contextMenu:SetFrameStrata("TOOLTIP")
    contextMenu:Hide()
    panel.contextMenu = contextMenu
    menuSlash = contextMenu:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    menuSlash:SetJustifyH("RIGHT")
    menuSlash:SetWordWrap(false)
    menuSlash:SetTextColor(0.9, 0.79, 0.61)
    menuSlash:SetPoint("TOPRIGHT", contextMenu, "TOPRIGHT", -10, -9)
    panel.menuCommand = menuSlash
    menuTitle = contextMenu:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    menuTitle:SetTextColor(1, 0.82, 0.15)
    menuTitle:SetJustifyH("LEFT")
    menuTitle:SetWordWrap(false)
    menuTitle:SetPoint("TOPLEFT", contextMenu, "TOPLEFT", 10, -9)
    menuTitle:SetPoint("RIGHT", menuSlash, "LEFT", -6, 0)
    menuMessage = contextMenu:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    panel.contextMessage = menuMessage
    menuMessage:SetJustifyH("LEFT")
    menuMessage:SetWordWrap(true)

    local function CreateMenuButton(text, action)
        local button = CreateQuietButton(contextMenu)
        button:SetText(text)
        button:SetHeight(menuMetrics.rowHeight)
        button.contextAction = action
        button:Hide()
        return button
    end

    listMenuButton = CreateMenuButton(L("emoteCollection.addToList"), "list")
    listMenuButton:SetScript("OnClick", ShowListMenu)
    favoritesMenuButton = CreateMenuButton(L("emoteCollection.addToFavorites"), "favorites")
    favoritesMenuButton:SetScript("OnClick", function()
        menuOrigin = "root"
        AddToWheel(4)
    end)
    renameMenuButton = CreateMenuButton(L("emoteCollection.rename"), "rename")
    renameMenuButton:SetScript("OnClick", ShowRenameMenu)
    removeMenuButton = CreateMenuButton(L("emoteCollection.removeFromList"), "remove")
    removeMenuButton:SetScript("OnClick", RemoveFromCurrentList)
    renamePrompt = contextMenu:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    renamePrompt:SetJustifyH("LEFT")
    renamePrompt:SetWordWrap(false)
    renamePrompt:SetPoint("TOPLEFT", contextMenu, "TOPLEFT", 10, -56)
    renamePrompt:SetPoint("TOPRIGHT", contextMenu, "TOPRIGHT", -10, -56)
    renamePrompt:Hide()
    renameBox = CreateFrame("EditBox", nil, contextMenu, "InputBoxTemplate")
    renameBox:SetAutoFocus(false)
    renameBox:SetMaxLetters(32)
    renameBox:SetHeight(20)
    renameBox:SetPoint("TOPLEFT", contextMenu, "TOPLEFT", 14, -73)
    renameBox:SetPoint("TOPRIGHT", contextMenu, "TOPRIGHT", -10, -73)
    renameBox:Hide()
    renameBox:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        SaveListRename()
    end)
    renameBox:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
        ShowRootMenu()
    end)
    renameCommand = contextMenu:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    renameCommand:SetJustifyH("LEFT")
    renameCommand:SetTextColor(0.9, 0.79, 0.61)
    renameCommand:SetPoint("TOPLEFT", contextMenu, "TOPLEFT", 10, -98)
    renameCommand:SetPoint("TOPRIGHT", contextMenu, "TOPRIGHT", -10, -98)
    renameCommand:Hide()
    renameSave = CreateMenuButton(L("emoteCollection.renameSave"), "renameSave")
    renameSave.label:SetJustifyH("CENTER")
    renameSave:SetScript("OnClick", SaveListRename)
    panel.renameBox = renameBox
    panel.renameCommand = renameCommand
    panel.renameSave = renameSave
    backMenuButton = CreateMenuButton(L("emoteCollection.back"), "back")

    local function OnWheelMenuClick(self)
        menuOrigin = "lists"
        AddToWheel(self.wheelIndex)
    end
    for wheelIndex = 1, 3 do
        local button = CreateMenuButton("")
        button.contextWheel = wheelIndex
        button:SetScript("OnClick", OnWheelMenuClick)
        wheelMenuButtons[wheelIndex] = button
    end
    local function OnReplacementClick(self)
        FinishAdding(selectedWheel, self.slot)
    end
    local function OnReplacementEnter(self)
        activeTooltip = self
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self:GetText())
        GameTooltip:Show()
    end
    local function OnReplacementLeave(self)
        if activeTooltip == self then
            activeTooltip = nil
            GameTooltip:Hide()
        end
    end
    contextMenu.ensureReplacements = function(count)
        for slot = #replacementButtons + 1, count do
            local button = CreateMenuButton("")
            button.contextSlot = slot
            button:SetScript("OnClick", OnReplacementClick)
            button:SetScript("OnEnter", OnReplacementEnter)
            button:SetScript("OnLeave", OnReplacementLeave)
            replacementButtons[slot] = button
            button:Hide()
        end
    end
    contextMenu:SetScript("OnHide", function()
        contextOutside:Hide()
        if renameBox then renameBox:ClearFocus() end
        if activeTooltip then
            activeTooltip = nil
            GameTooltip:Hide()
        end
    end)
    backMenuButton:SetScript("OnClick", function()
        if menuState == "replace" and menuOrigin == "lists" then
            ShowListMenu()
        else
            ShowRootMenu()
        end
    end)
    UI.RegisterEscapeClose(contextMenu)
end

CloseContextMenu = function()
    if not menuState and not (contextMenu and contextMenu:IsShown()) then return end
    if contextMenu then contextMenu:Hide() end
    if contextOutside then contextOutside:Hide() end
    selectedEmote = nil
    selectedContextSlot = nil
    selectedWheel = nil
    menuState = nil
    menuOrigin = nil
end

OpenContextMenu = function(emote, slot)
    if not contextMenu then CreateContextMenu() end
    searchBox:ClearFocus()
    HideClearConfirm()
    CloseContextMenu()
    if activeTooltip then
        activeTooltip = nil
        GameTooltip:Hide()
    end
    selectedEmote = emote
    selectedContextSlot = slot
    local cursorX, cursorY = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    menuAnchorX = cursorX / scale + 10
    menuAnchorY = cursorY / scale - 10
    local token = emote.token or emote.id or ""
    menuTitle:SetText(emote.label or ST.EmoteLabel(emote))
    menuSlash:SetText("/" .. string.lower(token))
    menuOrigin = "root"
    ShowRootMenu()
end

local function UpdateFilteredSections(forceFilter)
    local query = Fold(currentSearch)
    if not forceFilter and collectionChrome.cachedQuery == query then return false end
    local t0 = perf.enabled and PerfNow() or nil
    collectionChrome.cachedQuery = query
    local visibleCount = 0
    local sideY = 0
    local allButton = categoryButtons.all
    for _, section in ipairs(sectionHeaders) do
        local matched = section.matched
        if not matched then
            matched = {}
            section.matched = matched
        end
        local count = 0
        for _, emote in ipairs(section.category.emotes) do
            if Match(emote, query) then
                count = count + 1
                matched[count] = emote
                visibleCount = visibleCount + 1
            end
        end
        for index = count + 1, #matched do matched[index] = nil end
        section.matchedCount = count
        section.heading:SetText(L(section.category.key) .. "  ·  " .. count)
        if count == 0 and section.heading:IsShown() then
            section.heading:Hide()
        end
    end
    if allButton then
        if visibleCount > 0 then
            allButton:Show()
            allButton:SetText(L("emoteCollection.nav.all") .. "  " .. visibleCount)
            allButton.categoryTop = 0
            allButton:ClearAllPoints()
            allButton:SetPoint("TOPLEFT", sidebarContent, "TOPLEFT", 0, -sideY)
            allButton:SetPoint("TOPRIGHT", sidebarContent, "TOPRIGHT", 0, -sideY)
            sideY = sideY + 27
        else
            allButton:Hide()
        end
    end
    for _, section in ipairs(sectionHeaders) do
        local button = categoryButtons[section.category.id]
        local count = section.matchedCount or 0
        if count > 0 then
            button:Show()
            button:SetText(L(section.category.navKey) .. "  " .. count)
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", sidebarContent, "TOPLEFT", 0, -sideY)
            button:SetPoint("TOPRIGHT", sidebarContent, "TOPRIGHT", 0, -sideY)
            sideY = sideY + 27
        else
            button:Hide()
        end
    end
    collectionChrome.visibleCount = visibleCount
    collectionChrome.sideY = sideY
    collectionChrome.sidebarDirty = true
    if visibleCount == 0 then
        emptyLabel:Show()
    else
        emptyLabel:Hide()
    end
    if pinnedCategory and categoryButtons[pinnedCategory] and not categoryButtons[pinnedCategory]:IsShown() then
        pinnedCategory = nil
    end
    virtualGrid.rowsDirty = true
    collectionChrome.gridDirty = true
    if t0 then PerfRecord("UpdateFilteredSections", PerfNow() - t0) end
    return true
end

local function BuildVirtualRows(columns)
    local t0 = perf.enabled and PerfNow() or nil
    local rows = virtualGrid.rows
    local rowCount = 0
    local y = 0
    local stepY = TILE_HEIGHT + TILE_GAP
    for _, section in ipairs(sectionHeaders) do
        local count = section.matchedCount or 0
        if count > 0 then
            section.top = y
            local button = categoryButtons[section.category.id]
            if button then button.categoryTop = y end
            rowCount = rowCount + 1
            local headerRow = rows[rowCount]
            if not headerRow then
                headerRow = {}
                rows[rowCount] = headerRow
            end
            headerRow.kind = "header"
            headerRow.top = y
            headerRow.bottom = y + 24
            headerRow.section = section
            headerRow.startIndex = nil
            headerRow.count = nil
            y = y + 24

            local index = 1
            while index <= count do
                local itemCount = count - index + 1
                if itemCount > columns then itemCount = columns end
                rowCount = rowCount + 1
                local tileRow = rows[rowCount]
                if not tileRow then
                    tileRow = {}
                    rows[rowCount] = tileRow
                end
                tileRow.kind = "row"
                tileRow.top = y
                tileRow.bottom = y + TILE_HEIGHT
                tileRow.section = section
                tileRow.startIndex = index
                tileRow.count = itemCount
                y = y + stepY
                index = index + columns
            end
            y = y + SECTION_GAP
        else
            section.top = nil
            if section.heading:IsShown() then section.heading:Hide() end
        end
    end
    virtualGrid.rowCount = rowCount
    virtualGrid.totalHeight = y
    virtualGrid.rowsDirty = false
    virtualGrid.renderVersion = (virtualGrid.renderVersion or 0) + 1
    if t0 then PerfRecord("BuildVirtualRows", PerfNow() - t0) end
end

local function CreateTileSlot()
    local t0 = perf.enabled and PerfNow() or nil
    local tile = CreateQuietButton(collectionContent)
    tile:SetSize(TILE_WIDTH, TILE_HEIGHT)
    tile:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    tile.dragGrip = CreateDragGrip(tile, 5)
    local tileLabel = tile:GetFontString()
    tile:SetFontString(tileLabel)
    tileLabel:ClearAllPoints()
    tileLabel:SetPoint("LEFT", tile, "LEFT", 17, 0)
    tileLabel:SetPoint("RIGHT", tile, "RIGHT", -23, 0)
    tileLabel:SetJustifyH("LEFT")
    if tileLabel.SetWordWrap then tileLabel:SetWordWrap(false) end
    tile.collectionRole = "tile"
    tile:SetScript("OnClick", virtualGrid.onTileClick)
    if collectionBar then collectionBar.BindWheel(tile) end
    tile:RegisterForDrag("LeftButton")
    tile:SetScript("OnDragStart", virtualGrid.onTileDragStart)
    tile:SetScript("OnDragStop", virtualGrid.onTileDragStop)
    tile:SetScript("OnEnter", virtualGrid.onTileEnter)
    tile:SetScript("OnLeave", virtualGrid.onTileLeave)

    local play = CreateQuietIconButton(tile)
    play:SetSize(20, TILE_HEIGHT)
    play:SetPoint("RIGHT", tile, "RIGHT")
    local playIcon = play:CreateTexture(nil, "ARTWORK")
    playIcon:SetSize(9, 10)
    playIcon:SetPoint("CENTER", play, "CENTER", 0, 0)
    playIcon:SetTexture(PLAY_TEXTURE)
    play.playIcon = playIcon
    play.collectionRole = "play"
    TintPlay(play, false)
    play:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    play:SetScript("OnClick", virtualGrid.onPlayClick)
    if collectionBar then collectionBar.BindWheel(play) end
    play:SetScript("OnEnter", virtualGrid.onTileEnter)
    play:SetScript("OnLeave", virtualGrid.onPlayLeave)

    local slot = { tile = tile, play = play, width = TILE_WIDTH }
    virtualGrid.pool[#virtualGrid.pool + 1] = slot
    if t0 then PerfRecord("CreateTileSlot", PerfNow() - t0) end
    return slot
end

local function RenderVisibleCatalog(force)
    if not collectionContent or not collectionScroll then return end
    local t0 = perf.enabled and PerfNow() or nil
    local rowCount = virtualGrid.rowCount or 0
    local activeById = virtualGrid.activeById
    local idle = virtualGrid.idle
    local idleCount = virtualGrid.idleCount or 0

    if rowCount == 0 then
        local free = virtualGrid.free
        local freeCount = 0
        for _, slot in pairs(activeById) do
            freeCount = freeCount + 1
            free[freeCount] = slot
        end
        for i = 1, freeCount do
            local slot = free[i]
            free[i] = nil
            activeById[slot.emoteId] = nil
            if activeTooltip == slot.tile or activeTooltip == slot.play then
                activeTooltip = nil
                GameTooltip:Hide()
            end
            if slot.tile.quietHighlight then slot.tile.quietHighlight:Hide() end
            if slot.play.quietHighlight then slot.play.quietHighlight:Hide() end
            TintPlay(slot.play, false)
            if slot.tile:IsShown() then slot.tile:Hide() end
            if slot.play:IsShown() then slot.play:Hide() end
            slot.emote = nil
            slot.emoteId = nil
            slot.tile.emote = nil
            slot.play.emote = nil
            idleCount = idleCount + 1
            idle[idleCount] = slot
        end
        virtualGrid.idleCount = idleCount
        for _, section in ipairs(sectionHeaders) do
            if section.heading:IsShown() then section.heading:Hide() end
        end
        virtualGrid.lastFirstRow = 0
        virtualGrid.lastLastRow = 0
        virtualGrid.lastRenderVersion = virtualGrid.renderVersion
        if t0 then PerfRecord("RenderVisibleCatalog", PerfNow() - t0) end
        return
    end

    local viewTop = collectionScroll:GetVerticalScroll() or 0
    local viewHeight = collectionScroll:GetHeight() or 0
    local buffer = TILE_HEIGHT + TILE_GAP
    local minY = math.max(0, viewTop - buffer)
    local maxY = viewTop + viewHeight + buffer
    local rows = virtualGrid.rows

    local lo, hi = 1, rowCount
    while lo < hi do
        local mid = math.floor((lo + hi) * 0.5)
        if rows[mid].bottom < minY then
            lo = mid + 1
        else
            hi = mid
        end
    end
    local firstRow = lo
    if rows[firstRow].bottom < minY then firstRow = rowCount + 1 end

    lo, hi = firstRow, rowCount
    local lastRow = firstRow - 1
    while lo <= hi do
        local mid = math.floor((lo + hi) * 0.5)
        if rows[mid].top <= maxY then
            lastRow = mid
            lo = mid + 1
        else
            hi = mid - 1
        end
    end

    local columns = collectionChrome.lastColumns or 1
    local tileWidth = collectionChrome.lastTileWidth or TILE_WIDTH
    local version = virtualGrid.renderVersion or 0
    if not force
        and virtualGrid.lastFirstRow == firstRow
        and virtualGrid.lastLastRow == lastRow
        and virtualGrid.lastTileWidth == tileWidth
        and virtualGrid.lastColumns == columns
        and virtualGrid.lastRenderVersion == version then
        if t0 then PerfRecord("RenderVisibleCatalog", PerfNow() - t0) end
        return
    end

    local needed = virtualGrid.needed
    for key in pairs(needed) do needed[key] = nil end
    local visibleHeaders = virtualGrid.visibleHeaders
    for key in pairs(visibleHeaders) do visibleHeaders[key] = nil end

    for i = firstRow, lastRow do
        local row = rows[i]
        if row.kind == "header" then
            visibleHeaders[row.section] = row.top
        else
            local matched = row.section.matched
            local startIndex = row.startIndex
            for offset = 0, row.count - 1 do
                local emote = matched[startIndex + offset]
                if emote then needed[emote.id] = true end
            end
        end
    end

    local free = virtualGrid.free
    local freeCount = 0
    for emoteId, slot in pairs(activeById) do
        if not needed[emoteId] then
            freeCount = freeCount + 1
            free[freeCount] = slot
        end
    end
    for i = 1, freeCount do
        local slot = free[i]
        free[i] = nil
        activeById[slot.emoteId] = nil
        if activeTooltip == slot.tile or activeTooltip == slot.play then
            activeTooltip = nil
            GameTooltip:Hide()
        end
        if slot.tile.quietHighlight then slot.tile.quietHighlight:Hide() end
        if slot.play.quietHighlight then slot.play.quietHighlight:Hide() end
        TintPlay(slot.play, false)
        if slot.tile:IsShown() then slot.tile:Hide() end
        if slot.play:IsShown() then slot.play:Hide() end
        slot.emote = nil
        slot.emoteId = nil
        slot.tile.emote = nil
        slot.play.emote = nil
        idleCount = idleCount + 1
        idle[idleCount] = slot
    end

    for _, section in ipairs(sectionHeaders) do
        local headerTop = visibleHeaders[section]
        if headerTop ~= nil then
            if section.headingY ~= headerTop then
                section.heading:ClearAllPoints()
                section.heading:SetPoint("TOPLEFT", collectionContent, "TOPLEFT", 0, -headerTop)
                section.heading:SetPoint("TOPRIGHT", collectionContent, "TOPRIGHT", 0, -headerTop)
                section.headingY = headerTop
            end
            if not section.heading:IsShown() then section.heading:Show() end
        elseif section.heading:IsShown() then
            section.heading:Hide()
        end
    end

    local stepX = tileWidth + TILE_GAP
    for i = firstRow, lastRow do
        local row = rows[i]
        if row.kind == "row" then
            local tileY = -row.top
            local matched = row.section.matched
            local startIndex = row.startIndex
            for col = 0, row.count - 1 do
                local emote = matched[startIndex + col]
                if emote then
                    local slot = activeById[emote.id]
                    if not slot then
                        if idleCount > 0 then
                            slot = idle[idleCount]
                            idle[idleCount] = nil
                            idleCount = idleCount - 1
                        else
                            slot = CreateTileSlot()
                        end
                        activeById[emote.id] = slot
                        slot.emote = emote
                        slot.emoteId = emote.id
                        slot.tile.emote = emote
                        slot.play.emote = emote
                    end
                    if slot.labelText ~= emote.label then
                        slot.tile:SetText(emote.label)
                        slot.labelText = emote.label
                    end
                    if slot.width ~= tileWidth then
                        slot.tile:SetWidth(tileWidth)
                        slot.width = tileWidth
                    end
                    local tileX = col * stepX
                    if slot.x ~= tileX or slot.y ~= tileY then
                        slot.tile:SetPoint("TOPLEFT", collectionContent, "TOPLEFT", tileX, tileY)
                        slot.x = tileX
                        slot.y = tileY
                    end
                    if not slot.tile:IsShown() then slot.tile:Show() end
                    if not slot.play:IsShown() then slot.play:Show() end
                end
            end
        end
    end

    virtualGrid.idleCount = idleCount
    virtualGrid.lastFirstRow = firstRow
    virtualGrid.lastLastRow = lastRow
    virtualGrid.lastTileWidth = tileWidth
    virtualGrid.lastColumns = columns
    virtualGrid.lastRenderVersion = version
    if t0 then PerfRecord("RenderVisibleCatalog", PerfNow() - t0) end
end
virtualGrid.renderVisible = RenderVisibleCatalog

local function FlushCollectionLayout(forceFilter, forceLayout)
    if not panel or not collectionContent then return end
    local t0 = perf.enabled and PerfNow() or nil
    collectionChrome.pendingLayout = false

    local filterChanged = UpdateFilteredSections(forceFilter)

    if collectionChrome.sidebarDirty or filterChanged or forceLayout then
        local sidebarScrollW = collectionChrome.targetSidebarScrollW or panel.sidebarScroll:GetWidth()
        local sidebarScrollH = panel.sidebarScroll:GetHeight()
        if sidebarScrollW > 0 and sidebarContent:GetWidth() ~= sidebarScrollW then
            sidebarContent:SetWidth(sidebarScrollW)
        end
        local sideH = math.max(collectionChrome.sideY or 0, sidebarScrollH)
        local sideHeightChanged = (sidebarContent:GetHeight() ~= sideH)
        if sideHeightChanged then
            sidebarContent:SetHeight(sideH)
        end
        if collectionChrome.sidebarRectDirty or sideHeightChanged or filterChanged or forceLayout then
            UpdateScrollRectTracked(panel.sidebarScroll)
            ClampScrollOffset(panel.sidebarScroll)
            if sidebarBar then sidebarBar.Update() end
            collectionChrome.sidebarRectDirty = false
        end
        collectionChrome.sidebarDirty = false
    end

    if collectionChrome.listDirty or forceLayout then
        local listWidth = collectionChrome.targetListW or (listInset and listInset:GetWidth()) or 230
        local pad = collectionChrome.panePad
        local dropdownW = math.max(100, listWidth - pad * 2)
        if setListDropdownWidth and collectionChrome.lastDropdownW ~= dropdownW then
            setListDropdownWidth(dropdownW)
            collectionChrome.lastDropdownW = dropdownW
        end
        if listContent and listScroll then
            local listScrollW = collectionChrome.targetListScrollW or listScroll:GetWidth()
            local listScrollH = listScroll:GetHeight()
            if listScrollW > 0 and listContent:GetWidth() ~= listScrollW then
                listContent:SetWidth(listScrollW)
                for _, row in ipairs(listRows) do
                    row:SetWidth(listScrollW)
                end
            end
            local listH = math.max(ST.EmoteWheelSlotCount(selectedList) * 24, listScrollH)
            local listHeightChanged = (listContent:GetHeight() ~= listH)
            if listHeightChanged then
                listContent:SetHeight(listH)
            end
            if collectionChrome.listRectDirty or listHeightChanged or forceLayout then
                UpdateScrollRectTracked(listScroll)
                ClampScrollOffset(listScroll)
                if listBar then listBar.Update() end
                collectionChrome.listRectDirty = false
            end
        end
        collectionChrome.listDirty = false
    end

    local width = collectionChrome.targetCollectionScrollW or collectionScroll:GetWidth()
    local scrollHeight = collectionScroll:GetHeight()
    if width > 0 and collectionContent:GetWidth() ~= width then
        collectionContent:SetWidth(width)
    end
    local compactTileWidth = math.min(TILE_WIDTH,
        math.max(68, math.floor((width - 2 * TILE_GAP) / 3)))
    local columns = math.max(1, math.min(10,
        math.floor((width + TILE_GAP) / (compactTileWidth + TILE_GAP))))
    local tileWidth = math.max(1, math.floor((width - (columns - 1) * TILE_GAP) / columns))
    local gridWidth = math.min(width, columns * tileWidth + (columns - 1) * TILE_GAP)

    local columnsChanged = (columns ~= collectionChrome.lastColumns)
    local widthChanged = (tileWidth ~= collectionChrome.lastTileWidth)
    local needsRows = virtualGrid.rowsDirty or columnsChanged or forceLayout
    if needsRows then
        BuildVirtualRows(columns)
    end

    AlignSearchBox(gridWidth)
    collectionChrome.lastColumns = columns
    collectionChrome.lastTileWidth = tileWidth
    collectionChrome.gridDirty = false

    local contentHeight = math.max(virtualGrid.totalHeight or 0, scrollHeight)
    local heightChanged = (collectionContent:GetHeight() ~= contentHeight)
    if heightChanged then
        collectionContent:SetHeight(contentHeight)
    end
    if collectionChrome.catalogRectDirty or needsRows or heightChanged or filterChanged or forceLayout then
        UpdateScrollRectTracked(collectionScroll)
        ClampScrollOffset(collectionScroll)
        if collectionBar then collectionBar.Update() end
        collectionChrome.catalogRectDirty = false
    end
    collectionChrome.catalogDirty = false

    if (collectionChrome.visibleCount or 0) == 0 then
        emptyLabel:ClearAllPoints()
        emptyLabel:SetWidth(math.max(1, width - 16))
        emptyLabel:SetPoint("TOP", collectionContent, "TOP", 0, -24)
    end

    RenderVisibleCatalog(forceLayout or filterChanged or columnsChanged or widthChanged)

    if ApplyCategoryHighlight then
        ApplyCategoryHighlight(pinnedCategory or (CategoryFromScroll and CategoryFromScroll()) or "all")
    end
    if t0 then PerfRecord("FlushCollectionLayout", PerfNow() - t0) end
end
collectionChrome.flushLayout = FlushCollectionLayout

local function DetachResizeCoalescer()
    collectionChrome.coalescerActive = false
    if panel and panel.collectionInset then
        panel.collectionInset:SetScript("OnUpdate", nil)
    end
end

local function StopResizeCoalescer()
    DetachResizeCoalescer()
    collectionChrome.lastResizeFlush = nil
end
collectionChrome.stopCoalescer = StopResizeCoalescer

local function CoalescedResizeUpdate()
    if not panel or not panel:IsShown() then
        StopResizeCoalescer()
        return
    end
    if not collectionChrome.pendingLayout then
        DetachResizeCoalescer()
        return
    end
    if not UI.IsPanelResizing(panel) or type(GetTime) ~= "function" then
        StopResizeCoalescer()
        FlushCollectionLayout(false, false)
        return
    end
    local now = GetTime()
    local lastFlush = collectionChrome.lastResizeFlush or 0
    if (now - lastFlush) >= collectionChrome.resizeInterval then
        local t0 = perf.enabled and PerfNow() or nil
        collectionChrome.lastResizeFlush = now
        FlushCollectionLayout(false, false)
        if not collectionChrome.pendingLayout then
            DetachResizeCoalescer()
        end
        if t0 then PerfRecord("CoalescedResizeUpdate", PerfNow() - t0) end
    end
end

local function HandlePanelSizeChanged(_, width, height)
    if not (width > 0 and height > 0) then return end
    local t0 = perf.enabled and PerfNow() or nil
    local resizing = UI.IsPanelResizing(panel)
    if resizing then
        CloseContextMenu()
        HideClearConfirm()
    end
    ResizeChrome(width, height)
    if resizing and type(GetTime) == "function" then
        local now = GetTime()
        local lastFlush = collectionChrome.lastResizeFlush
        if not lastFlush or (now - lastFlush) >= collectionChrome.resizeInterval then
            collectionChrome.lastResizeFlush = now
            FlushCollectionLayout(false, false)
        elseif not collectionChrome.coalescerActive and panel.collectionInset then
            collectionChrome.coalescerActive = true
            panel.collectionInset:SetScript("OnUpdate", CoalescedResizeUpdate)
        end
    else
        if collectionChrome.coalescerActive then StopResizeCoalescer() end
        FlushCollectionLayout(false, false)
    end
    if t0 then PerfRecord("OnSizeChanged", PerfNow() - t0) end
end
collectionChrome.onSizeChanged = HandlePanelSizeChanged

local function CreateCollection()
    panel = UI.CreatePanel("SimpleTweaksEmoteCollection", UIParent, 0.94)
    panel:EnableMouse(true)
    panel:SetMovable(true)
    panel:SetFrameStrata("FULLSCREEN_DIALOG")
    panel:SetClampedToScreen(true)
    panel:SetPoint("CENTER", UIParent, "CENTER")
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", function(self)
        if not UI.IsPanelResizing(self) then
            CloseContextMenu()
            HideClearConfirm()
            self:StartMoving()
        end
    end)
    panel:SetScript("OnDragStop", function(self)
        if not UI.IsPanelResizing(self) then self:StopMovingOrSizing() end
    end)
    panel.minWidth = collectionChrome.minWidth
    panel.minHeight = collectionChrome.minHeight
    panel:Hide()
    if panel.SetTitle then
        UI.SetPanelTitle(panel, L("emoteCollection.title"), true)
    else
        panel.titleText = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        panel.titleText:SetPoint("TOP", panel, "TOP", 0, -18)
        panel.titleText:SetText(L("emoteCollection.title"))
        panel.titleText:SetTextColor(1, 0.82, 0.15)
    end
    UI.AddPanelCloseButton(panel)

    panel.sidebar = UI.CreateInset(panel)
    panel.sidebar:SetPoint("TOPLEFT", panel, "TOPLEFT", collectionChrome.outerPad, -collectionChrome.bodyTop)
    panel.collectionInset = UI.CreateInset(panel)
    listInset = UI.CreateInset(panel)
    panel.listInset = listInset
    searchBox = UI.CreateSearchBox(panel.collectionInset, "SimpleTweaksEmoteCollectionSearch")
    if searchBox.Instructions then
        searchBox.Instructions:SetText(L("emoteCollection.search"))
    end
    searchBox:HookScript("OnTextChanged", function(self)
        local nextSearch = Trim(self:GetText())
        if nextSearch == currentSearch then return end
        if panel.CancelCollectionDrag then panel.CancelCollectionDrag() end
        CloseContextMenu()
        currentSearch = nextSearch
        pinnedCategory = "all"
        collectionScroll:SetVerticalScroll(0)
        panel.sidebarScroll:SetVerticalScroll(0)
        collectionChrome.flushLayout(false, false)
    end)

    panel.sidebarScroll, sidebarContent = UI.CreateScrollFrame(panel.sidebar, nil, 150, 400, 27, false)
    panel.sidebarScroll:SetPoint("TOPLEFT", panel.sidebar, "TOPLEFT", collectionChrome.panePad, -collectionChrome.panePad)
    collectionScroll, collectionContent = UI.CreateScrollFrame(panel.collectionInset, nil, 600, 400, TILE_HEIGHT + TILE_GAP, false)
    collectionScroll:SetPoint("TOPLEFT", panel.collectionInset, "TOPLEFT", collectionChrome.panePad,
        -(collectionChrome.panePad + collectionChrome.searchHeight + collectionChrome.searchGap))
    listScroll, listContent = UI.CreateScrollFrame(listInset, nil, 180, 400, 24, false)
    listScroll:SetPoint("TOPLEFT", listInset, "TOPLEFT", collectionChrome.panePad, -collectionChrome.listIdleTop)
    collectionChrome.chromeListTop = collectionChrome.listIdleTop
    panel.collectionScroll = collectionScroll
    sidebarBar = UI.CreateScrollBar(panel.sidebarScroll, panel.sidebar, nil, 27, collectionChrome.barOffset)
    collectionBar = UI.CreateScrollBar(collectionScroll, panel.collectionInset, nil, TILE_HEIGHT + TILE_GAP, collectionChrome.barOffset)
    listBar = UI.CreateScrollBar(listScroll, listInset, nil, 24, collectionChrome.barOffset)
    panel.sidebarBar = sidebarBar
    panel.collectionBar = collectionBar
    panel.listBar = listBar
    panel.listScroll = listScroll
    panel.listContent = listContent
    listChoices = {}
    for wheelIndex = 1, 4 do
        listChoices[wheelIndex] = { value = wheelIndex, label = ST.EmoteWheelName(wheelIndex) }
    end
    listDropdown, refreshListDropdown, setListDropdownWidth = UI.CreateDropdown(listInset,
        "SimpleTweaksEmoteCollectionList", 160, listChoices, function()
            return selectedList
        end, function(wheelIndex)
            if wheelIndex == selectedList then return end
            if panel.CancelCollectionDrag then panel.CancelCollectionDrag() end
            CloseContextMenu()
            HideClearConfirm()
            selectedList = wheelIndex
            if listScroll then listScroll:SetVerticalScroll(0) end
            collectionChrome.setStatus(nil)
            RefreshListColumn()
        end)
    panel.GetSelectedWheel = function() return selectedList end
    local listPad = collectionChrome.panePad
    listDropdown:ClearAllPoints()
    listDropdown:SetPoint("TOPLEFT", listInset, "TOPLEFT", listPad, -listPad)
    listStatus = listInset:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    listStatus:SetJustifyH("LEFT")
    listStatus:SetWordWrap(true)
    listStatus:SetPoint("TOPLEFT", listInset, "TOPLEFT", listPad, -38)
    listStatus:SetPoint("TOPRIGHT", listInset, "TOPRIGHT", -listPad, -38)
    listStatus:SetHeight(22)
    listStatus:SetText("")
    listStatus:Hide()
    local clearButton = CreateQuietButton(listInset)
    clearButton:SetHeight(22)
    clearButton:SetPoint("BOTTOMLEFT", listInset, "BOTTOMLEFT", listPad, listPad)
    clearButton:SetPoint("BOTTOMRIGHT", listInset, "BOTTOMRIGHT", -listPad, listPad)
    clearButton.label:SetJustifyH("CENTER")
    clearButton:SetText(L("emoteCollection.clearList"))
    panel.clearListButton = clearButton
    clearUi.button = clearButton

    local clearConfirm = UI.CreateSurface(nil, panel, 10, 2, SURFACE_COLORS.confirmBg, SURFACE_COLORS.confirmBorder)
    clearConfirm:SetFrameStrata("FULLSCREEN_DIALOG")
    clearConfirm:SetClampedToScreen(true)
    clearConfirm:EnableMouse(true)
    clearConfirm:SetHeight(58)
    clearConfirm:SetPoint("BOTTOMLEFT", clearButton, "TOPLEFT", 0, 6)
    clearConfirm:SetPoint("BOTTOMRIGHT", clearButton, "TOPRIGHT", 0, 6)
    clearConfirm:Hide()
    local confirmMessage = clearConfirm:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    confirmMessage:SetPoint("TOPLEFT", clearConfirm, "TOPLEFT", 10, -8)
    confirmMessage:SetPoint("TOPRIGHT", clearConfirm, "TOPRIGHT", -10, -8)
    confirmMessage:SetJustifyH("CENTER")
    confirmMessage:SetWordWrap(false)
    local confirmNo = CreateQuietButton(clearConfirm)
    confirmNo:SetSize(96, 20)
    confirmNo:SetPoint("BOTTOM", clearConfirm, "BOTTOM", 39, 8)
    confirmNo.label:SetJustifyH("CENTER")
    confirmNo:SetText(L("emoteCollection.clearNo"))
    local confirmYes = CreateQuietButton(clearConfirm)
    confirmYes:SetSize(72, 20)
    confirmYes:SetPoint("RIGHT", confirmNo, "LEFT", -6, 0)
    confirmYes.label:SetJustifyH("CENTER")
    confirmYes.label:SetTextColor(1, 0.82, 0.15)
    confirmYes.quietBackground:SetColorTexture(0.24, 0.18, 0.09, 0.98)
    confirmYes:SetText(L("emoteCollection.clearYes"))
    clearUi.confirm = clearConfirm
    clearUi.yes = confirmYes
    clearUi.no = confirmNo
    panel.clearConfirm = clearConfirm
    panel.clearConfirmYes = confirmYes
    panel.clearConfirmNo = confirmNo
    local function ClearSelectedList()
        local wheel = clearUi.wheel or selectedList
        local labels = SimpleTweaksDB and SimpleTweaksDB.emoteListLabels
        if type(labels) == "table" then labels[wheel] = nil end
        for slot = 1, ST.EmoteWheelSlotCount(wheel) do
            ST.ClearEmoteWheelSlot(wheel, slot)
        end
        HideClearConfirm()
        collectionChrome.setStatus(nil)
        if NotifyListChanged then NotifyListChanged() end
    end
    HideClearConfirm = function()
        clearUi.wheel = nil
        if clearConfirm then clearConfirm:Hide() end
    end
    panel.HideClearConfirm = HideClearConfirm
    clearButton:SetScript("OnClick", function()
        if clearConfirm:IsShown() then return end
        if panel.CancelCollectionDrag then panel.CancelCollectionDrag() end
        CloseContextMenu()
        clearUi.wheel = selectedList
        confirmMessage:SetText(L("emoteCollection.clearConfirm"):format(ST.EmoteWheelName(selectedList)))
        clearConfirm:SetFrameLevel(panel:GetFrameLevel() + 30)
        clearConfirm:Show()
    end)
    confirmNo:SetScript("OnClick", HideClearConfirm)
    confirmYes:SetScript("OnClick", ClearSelectedList)
    UI.RegisterEscapeClose(clearConfirm)
    panel.listDropdown = listDropdown
    panel.listStatus = listStatus
    panel.listChoices = listChoices

    local function SetRowDropState(row, state)
        if not row or not row.dropIndicator or row.dropState == state then return end
        row.dropState = state
        if state == "target" then
            row.dropIndicator:SetColorTexture(1, 0.82, 0.15, 0.30)
            row.dropIndicator:Show()
        elseif state == "valid" then
            row.dropIndicator:SetColorTexture(0.82, 0.62, 0.28, 0.18)
            row.dropIndicator:Show()
        else
            row.dropIndicator:Hide()
        end
    end
    local function OnListRowClick(self, mouseButton)
        if mouseButton == "RightButton" and self.listEmote then
            OpenContextMenu(self.listEmote, self.listSlot)
        end
    end
    local function OnListRowDragStart(self)
        local emote = self.listEmote
        if not emote then return end
        if panel.BeginCollectionDrag then
            panel.BeginCollectionDrag("list", emote, self.listSlot, self:GetText())
        end
    end
    local function OnListRowDragStop()
        if panel.FinishCollectionDrag then panel.FinishCollectionDrag() end
    end
    local function OnListRowEnter(self)
        self.quietHighlight:Show()
        if self.listEmote and not dragUi.state then
            activeTooltip = self
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:SetText(self.listSlot .. ". " .. self.listLabel)
            GameTooltip:AddLine("/" .. self.listEmote.token, 0.9, 0.79, 0.61)
            GameTooltip:Show()
        end
    end
    local function OnListRowLeave(self)
        self.quietHighlight:Hide()
        if activeTooltip == self then
            activeTooltip = nil
            GameTooltip:Hide()
        end
    end

    for slot = 1, 20 do
        local row = CreateQuietButton(listContent)
        row:SetSize(140, 22)
        row.dragGrip = CreateDragGrip(row, 5)
        local label = row.label
        label:ClearAllPoints()
        label:SetPoint("LEFT", row, "LEFT", 17, 0)
        label:SetPoint("RIGHT", row, "RIGHT", -4, 0)
        row:SetFontString(label)
        row.listSlot = slot
        row:SetPoint("TOPLEFT", listContent, "TOPLEFT", 0, -(slot - 1) * 24)
        row:SetPoint("TOPRIGHT", listContent, "TOPRIGHT", 0, -(slot - 1) * 24)
        local dropIndicator = row:CreateTexture(nil, "OVERLAY")
        dropIndicator:SetAllPoints(row)
        dropIndicator:Hide()
        row.dropIndicator = dropIndicator
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        row:SetScript("OnClick", OnListRowClick)
        row:RegisterForDrag("LeftButton")
        row:SetScript("OnDragStart", OnListRowDragStart)
        row:SetScript("OnDragStop", OnListRowDragStop)
        row:SetScript("OnEnter", OnListRowEnter)
        row:SetScript("OnLeave", OnListRowLeave)
        listBar.BindWheel(row)
        listRows[slot] = row
    end
    listContent:SetHeight(20 * 24)

    RefreshListColumn = function()
        if not listContent then return end
        local tokens = ST.EmoteWheelTokens(selectedList)
        for slot, row in ipairs(listRows) do
            local emote = ST.EmoteByToken(tokens[slot])
            row.listEmote = emote
            row.listLabel = emote and ST.EmoteListLabel(selectedList, tokens[slot]) or L("emoteCollection.emptySlot")
            row.dragGrip:SetShown(emote ~= nil)
            row.quietBackground:SetColorTexture(0.10, 0.085, 0.065, emote and 0.94 or 0.52)
            row:SetText(string.format("%02d. %s", slot, row.listLabel))
            if activeTooltip == row then
                activeTooltip = nil
                GameTooltip:Hide()
            end
        end
        listContent:SetHeight(math.max(ST.EmoteWheelSlotCount(selectedList) * 24, listScroll:GetHeight()))
        collectionChrome.updateScrollRect(listScroll)
        collectionChrome.clampScroll(listScroll)
        if listBar then listBar.Update() end
    end
    NotifyListChanged = function()
        RefreshListColumn()
        if onChanged then onChanged() end
    end

    local dragPreview = UI.CreateSurface(nil, UIParent, 8, 2, SURFACE_COLORS.previewBg, SURFACE_COLORS.previewBorder)
    dragPreview:SetFrameStrata("TOOLTIP")
    dragPreview:EnableMouse(false)
    dragPreview:SetClampedToScreen(true)
    dragPreview:SetSize(168, 24)
    dragPreview:Hide()
    dragPreview.dragGrip = CreateDragGrip(dragPreview, 6)
    local dragPreviewLabel = dragPreview:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    dragPreviewLabel:SetPoint("LEFT", dragPreview, "LEFT", 18, 0)
    dragPreviewLabel:SetPoint("RIGHT", dragPreview, "RIGHT", -8, 0)
    dragPreviewLabel:SetJustifyH("LEFT")
    if dragPreviewLabel.SetWordWrap then dragPreviewLabel:SetWordWrap(false) end
    dragPreviewLabel:SetTextColor(0.95, 0.88, 0.70)
    panel.dragPreview = dragPreview
    panel.dragPreviewText = dragPreviewLabel

    local function CursorInside(frame, x, y)
        if not frame or not frame.IsShown or not frame:IsShown() then return false end
        if frame.IsVisible and not frame:IsVisible() then return false end
        local left, right = frame:GetLeft(), frame:GetRight()
        local top, bottom = frame:GetTop(), frame:GetBottom()
        return left and right and top and bottom
            and x >= left and x <= right and y <= top and y >= bottom
    end
    local function DropTargetAtPoint(x, y)
        if not CursorInside(listScroll, x, y) then return nil end
        for _, row in ipairs(listRows) do
            if row:IsShown() and CursorInside(row, x, y) then return row end
        end
    end
    local function DropTargetAtCursor()
        local x, y = GetCursorPosition()
        local scale = UIParent:GetEffectiveScale()
        if not scale or scale == 0 then scale = 1 end
        return DropTargetAtPoint(x / scale, y / scale)
    end
    local function RowCanReceive(row, state)
        if not row or not row:IsShown() or not state or state.wheel ~= selectedList or not state.emote then
            return false
        end
        if state.kind == "list" then
            return row.listSlot ~= state.slot
        end
        if state.kind == "catalog" then
            return state.canInsert == true
        end
        return false
    end
    local function PlaceDragPreview(sx, sy)
        if not dragPreview or not dragUi.state then return end
        dragPreview:ClearAllPoints()
        dragPreview:SetPoint("LEFT", UIParent, "BOTTOMLEFT", sx + 14, sy)
        if not dragPreview:IsShown() then dragPreview:Show() end
    end
    local function ClearCollectionDrag()
        panel:SetScript("OnUpdate", nil)
        for _, row in ipairs(listRows) do
            SetRowDropState(row, nil)
        end
        dragUi.dropTarget = nil
        dragUi.state = nil
        dragUi.lastX = nil
        dragUi.lastY = nil
        if dragPreview and dragPreview:IsShown() then dragPreview:Hide() end
    end
    local function UpdateCollectionDrag()
        local state = dragUi.state
        if not state then return end
        local rawX, rawY = GetCursorPosition()
        if rawX == dragUi.lastX and rawY == dragUi.lastY then return end
        dragUi.lastX, dragUi.lastY = rawX, rawY
        local scale = UIParent:GetEffectiveScale()
        if not scale or scale == 0 then scale = 1 end
        local sx, sy = rawX / scale, rawY / scale
        PlaceDragPreview(sx, sy)
        local hovered = DropTargetAtPoint(sx, sy)
        local nextTarget = (hovered and RowCanReceive(hovered, state)) and hovered or nil
        local prevTarget = dragUi.dropTarget
        if prevTarget ~= nextTarget then
            if prevTarget then
                SetRowDropState(prevTarget, RowCanReceive(prevTarget, state) and "valid" or nil)
            end
            if nextTarget then SetRowDropState(nextTarget, "target") end
            dragUi.dropTarget = nextTarget
        end
    end
    panel.CancelCollectionDrag = ClearCollectionDrag
    panel.BeginCollectionDrag = function(kind, emote, slot, label)
        if not emote then return end
        CloseContextMenu()
        HideClearConfirm()
        if activeTooltip then
            activeTooltip = nil
            GameTooltip:Hide()
        end
        ClearCollectionDrag()
        local canInsert = false
        if kind == "catalog" then
            canInsert = not IsAlreadyInWheel(selectedList, emote.id) and FirstFreeSlot(selectedList) ~= nil
        end
        local state = { kind = kind, emote = emote, slot = slot, wheel = selectedList, canInsert = canInsert }
        dragUi.state = state
        if dragPreviewLabel then
            dragPreviewLabel:SetText(label or emote.label or emote.id)
        end
        for _, row in ipairs(listRows) do
            SetRowDropState(row, RowCanReceive(row, state) and "valid" or nil)
        end
        panel:SetScript("OnUpdate", UpdateCollectionDrag)
        UpdateCollectionDrag()
    end
    panel.FinishCollectionDrag = function()
        local state = dragUi.state
        if not state then return end
        local target = DropTargetAtCursor()
        ClearCollectionDrag()
        if not target or state.wheel ~= selectedList or not panel:IsShown() then return end
        if state.kind == "catalog" then
            local ok, reason = ST.InsertEmoteWheelSlot(selectedList, target.listSlot, state.emote.id)
            if not ok then
                if reason == "duplicate" then
                    collectionChrome.setStatus(L("emoteCollection.dropDuplicate"):format(state.emote.label))
                elseif reason == "full" then
                    collectionChrome.setStatus(L("emoteCollection.dropFull"))
                end
                return
            end
            if selectedList == 4 and not ST.EmoteWheelFavoritesEnabled() then
                ST.SetEmoteWheelFavorites(true)
            end
            collectionChrome.setStatus(nil)
            NotifyListChanged()
        elseif state.kind == "list" and state.wheel == selectedList
            and ST.MoveEmoteWheelSlot(selectedList, state.slot, target.listSlot) then
            collectionChrome.setStatus(nil)
            NotifyListChanged()
        end
    end
    collectionScroll:HookScript("OnVerticalScroll", function()
        local t0 = perf.enabled and perf.now() or nil
        CloseContextMenu()
        if virtualGrid.renderVisible then virtualGrid.renderVisible(false) end
        if ApplyCategoryHighlight then
            if pinnedCategory then
                local button = categoryButtons[pinnedCategory]
                local target = button and button.categoryTop or 0
                local clamped = math.min(target, collectionScroll:GetVerticalScrollRange())
                if math.abs(collectionScroll:GetVerticalScroll() - clamped) > 2 then
                    pinnedCategory = nil
                    ApplyCategoryHighlight(CategoryFromScroll())
                end
            else
                ApplyCategoryHighlight(CategoryFromScroll())
            end
        end
        if t0 then perf.record("OnVerticalScroll", perf.now() - t0) end
    end)
    panel.sidebarScroll:HookScript("OnVerticalScroll", function()
        CloseContextMenu()
    end)
    listScroll:HookScript("OnVerticalScroll", function()
        CloseContextMenu()
    end)
    CategoryFromScroll = function()
        local offset = collectionScroll:GetVerticalScroll()
        if offset <= 1 then return "all" end
        local active = "all"
        for _, section in ipairs(sectionHeaders) do
            if section.matchedCount and section.matchedCount > 0 and section.top and section.top <= offset + 8 then
                active = section.category.id
            end
        end
        return active
    end
    ApplyCategoryHighlight = function(id)
        local activeId = id or "all"
        for categoryId, button in pairs(categoryButtons) do
            local active = button:IsShown() and categoryId == activeId
            local wasActive = button.categoryActive == true
            if active ~= wasActive or button.categoryPainted == nil then
                button.categoryActive = active or nil
                button.categoryPainted = true
                if button.quietBackground then
                    if active then
                        button.quietBackground:SetColorTexture(0.20, 0.15, 0.08, 0.98)
                        button.label:SetTextColor(1, 0.82, 0.15)
                    else
                        button.quietBackground:SetColorTexture(0.10, 0.085, 0.065, 0.94)
                        button.label:SetTextColor(1, 1, 1)
                    end
                end
                if button.activeBar then button.activeBar:SetShown(active) end
            end
        end
    end
    local function OnCategoryButtonClick(self)
        pinnedCategory = self.categoryId
        local top = self.categoryTop or 0
        collectionScroll:SetVerticalScroll(math.min(top, collectionScroll:GetVerticalScrollRange()))
        ApplyCategoryHighlight(pinnedCategory)
    end
    local function CreateCategoryButton(id)
        local button = CreateQuietButton(sidebarContent)
        button:SetHeight(25)
        button.categoryId = id
        local bar = button:CreateTexture(nil, "ARTWORK")
        bar:SetWidth(2)
        bar:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
        bar:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 0, 0)
        bar:SetColorTexture(0.86, 0.68, 0.32, 0.95)
        bar:Hide()
        button.activeBar = bar
        button.label:SetTextColor(1, 1, 1)
        button:SetScript("OnClick", OnCategoryButtonClick)
        sidebarBar.BindWheel(button)
        categoryButtons[id] = button
        return button
    end
    CreateCategoryButton("all")

    virtualGrid.onTileClick = function(self, mouseButton)
        if mouseButton == "RightButton" and self.emote then OpenContextMenu(self.emote) end
    end
    virtualGrid.onTileDragStart = function(self)
        if self.emote and panel.BeginCollectionDrag then
            panel.BeginCollectionDrag("catalog", self.emote, nil, self.emote.label)
        end
    end
    virtualGrid.onTileDragStop = function()
        if panel.FinishCollectionDrag then panel.FinishCollectionDrag() end
    end
    virtualGrid.onPlayClick = function(self, mouseButton)
        if not self.emote then return end
        if mouseButton == "RightButton" then
            OpenContextMenu(self.emote)
        elseif ST.PerformEmote then
            ST.PerformEmote(self.emote.token)
        end
    end
    virtualGrid.onTileEnter = function(self)
        if dragUi.state or not self.emote then return end
        self.quietHighlight:Show()
        activeTooltip = self
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.emote.label, 1, 0.82, 0.15)
        GameTooltip:AddLine("/" .. self.emote.token, 0.9, 0.79, 0.61)
        if self.collectionRole == "play" then
            TintPlay(self, true)
            GameTooltip:AddLine(L("emoteCollection.play"), 0.9, 0.79, 0.61)
        end
        GameTooltip:Show()
    end
    virtualGrid.onTileLeave = function(self)
        self.quietHighlight:Hide()
        if activeTooltip == self then
            activeTooltip = nil
            GameTooltip:Hide()
        end
    end
    virtualGrid.onPlayLeave = function(self)
        self.quietHighlight:Hide()
        TintPlay(self, false)
        if activeTooltip == self then
            activeTooltip = nil
            GameTooltip:Hide()
        end
    end

    local categories = BuildEmotes()
    for _, category in ipairs(categories) do
        local header = collectionContent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        header:SetTextColor(1, 0.82, 0.15)
        header:Hide()
        sectionHeaders[#sectionHeaders + 1] = { category = category, heading = header }

        CreateCategoryButton(category.id)

        for _, emote in ipairs(category.emotes) do
            virtualGrid.catalogEmotes[emote.id] = emote
        end
    end
    panel.tilePool = virtualGrid.pool
    panel.catalogEmotes = virtualGrid.catalogEmotes
    emptyLabel = collectionContent:CreateFontString(nil, "ARTWORK", "GameFontDisable")
    emptyLabel:SetJustifyH("CENTER")
    if emptyLabel.SetWordWrap then emptyLabel:SetWordWrap(true) end
    emptyLabel:SetText(L("emoteCollection.empty"))
    emptyLabel:Hide()

    local resizeGrip = UI.AddPanelResizeHandle(panel, function(width, height)
        collectionChrome.stopCoalescer()
        if SimpleTweaksDB then
            SimpleTweaksDB.emoteCollectionWidth = width
            SimpleTweaksDB.emoteCollectionHeight = height
        end
        collectionChrome.fitWindow(panel)
        collectionChrome.flushLayout(false, false)
    end)
    if resizeGrip and listInset then
        resizeGrip:SetFrameLevel(math.max(resizeGrip:GetFrameLevel(), listInset:GetFrameLevel() + 5))
    end
    panel.resizeGrip = resizeGrip

    panel:SetScript("OnSizeChanged", collectionChrome.onSizeChanged)
    panel:SetScript("OnShow", function()
        pinnedCategory = "all"
        HideClearConfirm()
        collectionChrome.fitWindow(panel)
        dragUi.refreshGrips()
        if searchBox:GetText() ~= "" then searchBox:SetText("") end
        collectionScroll:SetVerticalScroll(0)
        panel.sidebarScroll:SetVerticalScroll(0)
    end)
    UIParent:HookScript("OnSizeChanged", function()
        if panel:IsShown() and not UI.IsPanelResizing(panel) then
            collectionChrome.fitWindow(panel)
        end
    end)
    panel:RegisterEvent("UI_SCALE_CHANGED")
    panel:RegisterEvent("DISPLAY_SIZE_CHANGED")
    panel:SetScript("OnEvent", function()
        if panel:IsShown() then dragUi.refreshGrips() end
    end)
    panel:HookScript("OnHide", function()
        collectionChrome.stopCoalescer()
        collectionChrome.pendingLayout = false
        if panel.CancelCollectionDrag then panel.CancelCollectionDrag() end
        HideClearConfirm()
        CloseContextMenu()
        onChanged = nil
        searchBox:ClearFocus()
        if activeTooltip then
            activeTooltip = nil
            GameTooltip:Hide()
        end
    end)
    UI.RegisterEscapeClose(panel)
end

function ST.RefreshEmoteCollection()
    if not panel then return end
    if listChoices and refreshListDropdown then
        for wheelIndex = 1, 4 do
            listChoices[wheelIndex].label = ST.EmoteWheelName(wheelIndex)
        end
        refreshListDropdown(true)
    end
    RefreshListColumn()
end

function ST.OpenEmoteCollection(onEmoteListChanged, initialWheel)
    initialWheel = tonumber(initialWheel)
    if initialWheel and initialWheel >= 1 and initialWheel <= 4 then
        selectedList = math.floor(initialWheel)
    end
    onChanged = onEmoteListChanged
    if not panel then CreateCollection() end
    local wasShown = panel:IsShown()
    ST.RefreshEmoteCollection()
    SetListStatus(nil)
    panel:Show()
    if wasShown or not collectionChrome.lastColumns or collectionChrome.pendingLayout then
        collectionChrome.flushLayout(false, false)
    end
end

function ST.CloseEmoteCollection()
    if panel then
        if panel.CancelCollectionDrag then panel.CancelCollectionDrag() end
        panel:Hide()
    end
    onChanged = nil
end

function ST.RefreshEmoteCollectionLocale()
    if not panel then return end
    if panel.CancelCollectionDrag then panel.CancelCollectionDrag() end
    CloseContextMenu()
    if panel.SetTitle then
        UI.SetPanelTitle(panel, L("emoteCollection.title"), true)
    elseif panel.titleText then
        panel.titleText:SetText(L("emoteCollection.title"))
    end
    for _, section in ipairs(sectionHeaders) do
        section.category.key = "emoteCollection.category." .. section.category.id
    end
    for _, section in ipairs(sectionHeaders) do
        for _, emote in ipairs(section.category.emotes) do
            local idKey = "emote." .. emote.id
            local tokenKey = "emote." .. emote.token
            emote.label = L(idKey)
            if emote.label == idKey then
                emote.label = L(tokenKey, emote.id)
            end
            emote.searchText = Fold(emote.label .. "\n" .. emote.id .. "\n" .. emote.token .. "\n/" .. emote.token)
        end
        table.sort(section.category.emotes, function(first, second)
            if first.label == second.label then return first.id < second.id end
            return first.label < second.label
        end)
    end
    if emptyLabel then emptyLabel:SetText(L("emoteCollection.empty")) end
    if searchBox.Instructions then
        searchBox.Instructions:SetText(L("emoteCollection.search"))
    end
    if listMenuButton then listMenuButton:SetText(L("emoteCollection.addToList")) end
    if favoritesMenuButton then favoritesMenuButton:SetText(L("emoteCollection.addToFavorites")) end
    if backMenuButton then backMenuButton:SetText(L("emoteCollection.back")) end
    if renameMenuButton then renameMenuButton:SetText(L("emoteCollection.rename")) end
    if removeMenuButton then removeMenuButton:SetText(L("emoteCollection.removeFromList")) end
    if renameSave then renameSave:SetText(L("emoteCollection.renameSave")) end
    if clearUi.button then clearUi.button:SetText(L("emoteCollection.clearList")) end
    if clearUi.yes then clearUi.yes:SetText(L("emoteCollection.clearYes")) end
    if clearUi.no then clearUi.no:SetText(L("emoteCollection.clearNo")) end
    HideClearConfirm()
    ST.RefreshEmoteCollection()
    SetListStatus(nil)
    collectionChrome.flushLayout(true, true)
end

function ST.EmotePerf(cmd)
    local action = type(cmd) == "string" and string.lower(cmd) or "report"
    if action == "reset" or action == "start" then
        for key in pairs(perf.stats) do perf.stats[key] = nil end
    end
    if action == "start" then
        perf.enabled = true
        ST.PerfRecord = PerfRecord
        if type(print) == "function" then
            print("|cffffd100SimpleTweaks EmotePerf:|r started")
        end
        return perf.stats
    elseif action == "stop" then
        perf.enabled = false
        ST.PerfRecord = nil
    end

    local names = {}
    for name in pairs(perf.stats) do names[#names + 1] = name end
    table.sort(names)

    local activeCount = 0
    for _ in pairs(virtualGrid.activeById) do activeCount = activeCount + 1 end
    local catalogCount = 0
    for _ in pairs(virtualGrid.catalogEmotes) do catalogCount = catalogCount + 1 end

    if type(print) == "function" and action ~= "reset" then
        print(string.format("|cffffd100SimpleTweaks EmotePerf (%s):|r pool=%d active=%d idle=%d catalog=%d",
            action, #virtualGrid.pool, activeCount, virtualGrid.idleCount or 0, catalogCount))
        for _, name in ipairs(names) do
            local entry = perf.stats[name]
            local avg = entry.calls > 0 and (entry.totalMs / entry.calls) or 0
            print(string.format("  %-24s calls=%-5d total=%7.2fms avg=%6.3fms max=%6.3fms",
                name, entry.calls, entry.totalMs, avg, entry.maxMs))
        end
    end
    return {
        enabled = perf.enabled,
        stats = perf.stats,
        pool = #virtualGrid.pool,
        active = activeCount,
        idle = virtualGrid.idleCount or 0,
        catalog = catalogCount,
    }
end
