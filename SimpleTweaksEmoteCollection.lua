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
local dragState
local dropTargetRow
local categoryButtons = {}
local sectionHeaders = {}
local emoteButtons = {}
local emptyLabel
local currentSearch = ""
local activeTooltip
local OpenContextMenu
local contextMenu
local contextOutside
local menuTitle
local menuMessage
local listMenuButton
local favoritesMenuButton
local backMenuButton
local wheelMenuButtons = {}
local replacementButtons = {}
local selectedEmote
local selectedWheel
local onChanged
local menuState
local menuOrigin
local menuAnchorX
local menuAnchorY
local CloseContextMenu = function() end
local PositionContextMenu
local RefreshListColumn = function() end
local NotifyListChanged
local TILE_WIDTH, TILE_HEIGHT, TILE_GAP = 122, 25, 4
local SECTION_GAP = 12

local function Match(emote, query)
    if query == "" then return true end
    return string.find(Fold(emote.label), query, 1, true)
        or string.find(Fold(emote.id), query, 1, true)
        or string.find(Fold(emote.token), query, 1, true)
        or string.find(Fold("/" .. emote.token), query, 1, true)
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

local function CreateDragGrip(parent, offset)
    local grip = CreateFrame("Frame", nil, parent)
    grip:SetSize(10, 12)
    grip:EnableMouse(false)
    grip:SetPoint("LEFT", parent, "LEFT", offset or 4, 0)
    grip.dots = {}
    for row = 1, 3 do
        for column = 1, 2 do
            local dot = grip:CreateTexture(nil, "ARTWORK")
            dot:SetSize(2, 2)
            dot:SetPoint("TOPLEFT", grip, "TOPLEFT", (column - 1) * 4, -(row - 1) * 4)
            dot:SetColorTexture(0.78, 0.68, 0.48, 0.9)
            grip.dots[#grip.dots + 1] = dot
        end
    end
    return grip
end

local function ResizeCollection(width, height)
    local navWidth = math.min(176, math.max(72, width * 0.19))
    local listWidth = math.min(230, math.max(112, width * 0.25))
    local bodyTop = -64
    local bodyHeight = height - 64 - 18
    local left = 16
    local gap = 8
    local centerLeft = left + navWidth + gap
    local listLeft = width - 16 - listWidth
    local centerWidth = math.max(96, listLeft - centerLeft - gap)

    searchBox:ClearAllPoints()
    searchBox:SetPoint("TOPLEFT", panel, "TOPLEFT", centerLeft + 4, -38)
    searchBox:SetPoint("TOPRIGHT", panel, "TOPLEFT", listLeft - gap, -38)
    searchBox:SetHeight(26)

    local sidebar = panel.sidebar
    sidebar:ClearAllPoints()
    sidebar:SetPoint("TOPLEFT", panel, "TOPLEFT", left, bodyTop)
    sidebar:SetSize(navWidth, bodyHeight)
    panel.sidebarScroll:SetSize(math.max(1, navWidth - 22), bodyHeight - 16)
    panel.sidebarScroll:ClearAllPoints()
    panel.sidebarScroll:SetPoint("TOPLEFT", sidebar, "TOPLEFT", 4, -8)

    panel.collectionInset:ClearAllPoints()
    panel.collectionInset:SetPoint("TOPLEFT", panel, "TOPLEFT", centerLeft, bodyTop)
    panel.collectionInset:SetSize(centerWidth, bodyHeight)
    collectionScroll:ClearAllPoints()
    collectionScroll:SetPoint("TOPLEFT", panel.collectionInset, "TOPLEFT", 8, -8)
    collectionScroll:SetSize(math.max(1, centerWidth - 22), bodyHeight - 16)
    collectionContent:SetWidth(math.max(1, centerWidth - 30))
    sidebarContent:SetWidth(math.max(1, navWidth - 30))

    listInset:ClearAllPoints()
    listInset:SetPoint("TOPLEFT", panel, "TOPLEFT", listLeft, bodyTop)
    listInset:SetSize(listWidth, bodyHeight)
    if setListDropdownWidth then setListDropdownWidth(listWidth - 16) end
    if listScroll then
        listScroll:ClearAllPoints()
        listScroll:SetPoint("TOPLEFT", listInset, "TOPLEFT", 8, -58)
        listScroll:SetSize(math.max(1, listWidth - 22), math.max(1, bodyHeight - 66))
        listContent:SetWidth(math.max(1, listWidth - 30))
        listContent:SetHeight(ST.EmoteWheelSlotCount(selectedList) * 24)
        for _, row in ipairs(listRows) do row:SetWidth(listContent:GetWidth()) end
        listScroll:UpdateScrollChildRect()
        if listBar then listBar.Update() end
    end
    panel.sidebarScroll:UpdateScrollChildRect()
    collectionScroll:UpdateScrollChildRect()
    if sidebarBar then sidebarBar.Update() end
    if collectionBar then collectionBar.Update() end
end

local function EmoteDisplayLabel(token)
    local emote = ST.EmoteByToken(token)
    if not emote then return token or "" end
    local key = "emote." .. emote.id
    local label = L(key)
    if label == key then
        label = L("emote." .. emote.token, emote.id)
    end
    return label
end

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

local function ShowContextMessage(key, value)
    local message = L(key)
    menuMessage:SetText(value and message:format(value) or message)
    menuMessage:Show()
    if menuState == "root" or menuState == "lists" then
        menuMessage:ClearAllPoints()
        menuMessage:SetPoint("BOTTOMLEFT", contextMenu, "BOTTOMLEFT", 10, 10)
        menuMessage:SetPoint("BOTTOMRIGHT", contextMenu, "BOTTOMRIGHT", -10, 10)
        PositionContextMenu(menuState == "root" and 160 or 174, 310)
    end
end

local function HideContextChoices()
    listMenuButton:Hide()
    favoritesMenuButton:Hide()
    backMenuButton:Hide()
    for _, button in ipairs(wheelMenuButtons) do button:Hide() end
    for _, button in ipairs(replacementButtons) do button:Hide() end
end

PositionContextMenu = function(height, requestedWidth)
    local width = requestedWidth or math.min(440, math.max(280, panel:GetWidth() - 24))
    local availableHeight = math.max(1, panel:GetHeight() - 20)
    contextMenu:SetSize(width, math.min(height, availableHeight))
    contextMenu:ClearAllPoints()
    contextMenu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", menuAnchorX, menuAnchorY)
    contextMenu:SetClampedToScreen(true)
    contextMenu:SetFrameLevel(panel:GetFrameLevel() + 20)
    contextOutside:SetFrameLevel(panel:GetFrameLevel() + 10)
    contextOutside:Show()
    contextMenu:Show()
end

local function ShowRootMenu()
    HideContextChoices()
    menuState = "root"
    menuMessage:Hide()
    listMenuButton:Show()
    favoritesMenuButton:Show()
    listMenuButton:ClearAllPoints()
    listMenuButton:SetPoint("TOPLEFT", contextMenu, "TOPLEFT", 8, -48)
    listMenuButton:SetPoint("TOPRIGHT", contextMenu, "TOPRIGHT", -8, -48)
    favoritesMenuButton:ClearAllPoints()
    favoritesMenuButton:SetPoint("TOPLEFT", contextMenu, "TOPLEFT", 8, -80)
    favoritesMenuButton:SetPoint("TOPRIGHT", contextMenu, "TOPRIGHT", -8, -80)
    PositionContextMenu(128, 310)
end

local function ShowListMenu()
    HideContextChoices()
    menuState = "lists"
    menuMessage:Hide()
    backMenuButton:Show()
    backMenuButton:ClearAllPoints()
    backMenuButton:SetPoint("TOPRIGHT", contextMenu, "TOPRIGHT", -8, -8)
    for wheelIndex = 1, 3 do
        local button = wheelMenuButtons[wheelIndex]
        button:Show()
        button:SetText(ST.EmoteWheelName(wheelIndex))
        button.wheelIndex = wheelIndex
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", contextMenu, "TOPLEFT", 8, -(42 + (wheelIndex - 1) * 29))
        button:SetPoint("TOPRIGHT", contextMenu, "TOPRIGHT", -8, -(42 + (wheelIndex - 1) * 29))
    end
    PositionContextMenu(148, 310)
end

local function ShowReplacementMenu(wheelIndex)
    HideContextChoices()
    menuState = "replace"
    selectedWheel = wheelIndex
    backMenuButton:Show()
    backMenuButton:ClearAllPoints()
    backMenuButton:SetPoint("TOPRIGHT", contextMenu, "TOPRIGHT", -8, -8)
    ShowContextMessage("emoteCollection.replacePrompt", ST.EmoteWheelName(wheelIndex))
    menuMessage:ClearAllPoints()
    menuMessage:SetPoint("TOPLEFT", contextMenu, "TOPLEFT", 10, -38)
    menuMessage:SetPoint("TOPRIGHT", contextMenu, "TOPRIGHT", -10, -38)

    local width = math.min(440, math.max(280, panel:GetWidth() - 24))
    local availableHeight = math.max(1, panel:GetHeight() - 20)
    local menuHeight = math.min(332, availableHeight)
    local slotStep = math.max(16, math.min(24, (menuHeight - 82) / 10))
    local slotHeight = slotStep - 2
    local columnGap = 6
    local buttonWidth = math.floor((width - 24 - columnGap) / 2)
    local tokens = ST.EmoteWheelTokens(wheelIndex)
    for slot = 1, ST.EmoteWheelSlotCount(wheelIndex) do
        local button = replacementButtons[slot]
        button:Show()
        button.slot = slot
        button:SetHeight(slotHeight)
        button:SetWidth(buttonWidth)
        button:SetText(slot .. ". " .. EmoteDisplayLabel(tokens[slot]))
        button:ClearAllPoints()
        local column = (slot - 1) % 2
        local row = math.floor((slot - 1) / 2)
        button:SetPoint("TOPLEFT", contextMenu, "TOPLEFT", 8 + column * (buttonWidth + columnGap),
            -(68 + row * slotStep))
    end
    PositionContextMenu(menuHeight)
end

local function FinishAdding(wheelIndex, slot)
    ST.SetEmoteWheelSlot(wheelIndex, slot, selectedEmote.id)
    if wheelIndex == 4 and not ST.EmoteWheelFavoritesEnabled() then
        ST.SetEmoteWheelFavorites(true)
    end
    if listStatus then listStatus:SetText(L("emoteCollection.dropHint")) end
    if NotifyListChanged then NotifyListChanged() end
    CloseContextMenu()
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
    contextOutside:SetFrameStrata("FULLSCREEN_DIALOG")
    contextOutside:SetScript("OnClick", function() CloseContextMenu() end)
    contextOutside:Hide()
    panel.contextOutside = contextOutside

    contextMenu = UI.CreateInset(panel)
    contextMenu:EnableMouse(true)
    contextMenu:SetFrameStrata("FULLSCREEN_DIALOG")
    contextMenu:Hide()
    panel.contextMenu = contextMenu
    menuTitle = contextMenu:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    menuTitle:SetTextColor(1, 0.82, 0.15)
    menuTitle:SetPoint("TOPLEFT", contextMenu, "TOPLEFT", 10, -12)
    menuTitle:SetPoint("TOPRIGHT", contextMenu, "TOPRIGHT", -68, -12)
    menuMessage = contextMenu:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    panel.contextMessage = menuMessage
    menuMessage:SetJustifyH("LEFT")
    menuMessage:SetWordWrap(true)

    listMenuButton = UI.CreateButton(contextMenu, L("emoteCollection.addToList"), 290, 25)
    listMenuButton.contextAction = "list"
    listMenuButton:SetScript("OnClick", ShowListMenu)
    favoritesMenuButton = UI.CreateButton(contextMenu, L("emoteCollection.addToFavorites"), 290, 25)
    favoritesMenuButton.contextAction = "favorites"
    favoritesMenuButton:SetScript("OnClick", function()
        menuOrigin = "root"
        AddToWheel(4)
    end)
    backMenuButton = UI.CreateButton(contextMenu, L("emoteCollection.back"), 56, 22)
    backMenuButton.contextAction = "back"

    for wheelIndex = 1, 3 do
        local button = UI.CreateButton(contextMenu, "", 290, 25)
        button.contextWheel = wheelIndex
        button:SetScript("OnClick", function(self)
            menuOrigin = "lists"
            AddToWheel(self.wheelIndex)
        end)
        wheelMenuButtons[wheelIndex] = button
    end
    for slot = 1, 20 do
        local button = UI.CreateButton(contextMenu, "", 200, 24)
        button.contextSlot = slot
        button:SetScript("OnClick", function(self) FinishAdding(selectedWheel, self.slot) end)
        button:SetScript("OnEnter", function(self)
            activeTooltip = self
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self:GetText())
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function(self)
            if activeTooltip == self then
                activeTooltip = nil
                GameTooltip:Hide()
            end
        end)
        replacementButtons[slot] = button
        button:Hide()
    end
    contextMenu:SetScript("OnHide", function()
        contextOutside:Hide()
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
    if contextMenu then contextMenu:Hide() end
    if contextOutside then contextOutside:Hide() end
    selectedEmote = nil
    selectedWheel = nil
    menuState = nil
    menuOrigin = nil
end

OpenContextMenu = function(emote)
    if not contextMenu then CreateContextMenu() end
    searchBox:ClearFocus()
    CloseContextMenu()
    if activeTooltip then
        activeTooltip = nil
        GameTooltip:Hide()
    end
    selectedEmote = emote
    local cursorX, cursorY = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    menuAnchorX = cursorX / scale + 12
    menuAnchorY = cursorY / scale - 12
    menuTitle:SetText(emote.label)
    menuOrigin = "root"
    ShowRootMenu()
end

local function RefreshCollection()
    if not collectionContent then return end
    local query = Fold(currentSearch)
    local width = collectionContent:GetWidth()
    local compactTileWidth = math.min(TILE_WIDTH,
        math.max(68, math.floor((width - 2 * TILE_GAP) / 3)))
    local columns = math.max(1, math.min(5,
        math.floor((width + TILE_GAP) / (compactTileWidth + TILE_GAP))))
    local tileWidth = math.max(1, math.floor((width - (columns - 1) * TILE_GAP) / columns))
    local y = 0
    local visibleCount = 0
    local visibleEmotes = {}
    for _, section in ipairs(sectionHeaders) do
        local category = section.category
        local matched = {}
        for _, emote in ipairs(category.emotes) do
            if Match(emote, query) then matched[#matched + 1] = emote end
        end
        section.heading:SetText(L(category.key) .. "  ·  " .. #matched)
        if #matched == 0 then
            section.heading:Hide()
        else
            section.heading:Show()
            section.heading:ClearAllPoints()
            section.heading:SetPoint("TOPLEFT", collectionContent, "TOPLEFT", 0, -y)
            section.heading:SetPoint("TOPRIGHT", collectionContent, "TOPRIGHT", 0, -y)
            section.top = y
            y = y + 24
            for index, emote in ipairs(matched) do
                local tile = emoteButtons[emote.id].tile
                local play = emoteButtons[emote.id].play
                visibleEmotes[emote.id] = true
                local gridIndex = index - 1
                tile:Show()
                play:Show()
                tile:SetWidth(tileWidth)
                tile:ClearAllPoints()
                tile:SetPoint("TOPLEFT", collectionContent, "TOPLEFT",
                    (gridIndex % columns) * (tileWidth + TILE_GAP),
                    -(y + math.floor(gridIndex / columns) * (TILE_HEIGHT + TILE_GAP)))
                tile:SetText(emote.label)
                tile.emote = emote
                play.emote = emote
                visibleCount = visibleCount + 1
            end
            local rows = math.ceil(#matched / columns)
            y = y + rows * (TILE_HEIGHT + TILE_GAP) + SECTION_GAP
        end
    end
    for id, row in pairs(emoteButtons) do
        if not visibleEmotes[id] then
            if activeTooltip == row.tile or activeTooltip == row.play then
                activeTooltip = nil
                GameTooltip:Hide()
            end
            row.tile:Hide()
            row.play:Hide()
        end
    end
    local sideY = 0
    for _, section in ipairs(sectionHeaders) do
        local sectionEntry = section
        local button = categoryButtons[sectionEntry.category.id]
        local count = 0
        for _, emote in ipairs(sectionEntry.category.emotes) do
            if Match(emote, query) then count = count + 1 end
        end
        if count > 0 then
            button:Show()
            button:SetText(L(sectionEntry.category.navKey) .. "  " .. count)
            button.categoryTop = sectionEntry.top or 0
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", sidebarContent, "TOPLEFT", 0, -sideY)
            button:SetPoint("TOPRIGHT", sidebarContent, "TOPRIGHT", 0, -sideY)
            button:SetScript("OnClick", function()
                collectionScroll:SetVerticalScroll(math.min(button.categoryTop or 0,
                    collectionScroll:GetVerticalScrollRange()))
            end)
            sidebarBar.BindWheel(button)
            sideY = sideY + 27
        else
            button:Hide()
        end
    end
    sidebarContent:SetHeight(math.max(sideY, panel.sidebarScroll:GetHeight()))
    collectionContent:SetHeight(math.max(y, collectionScroll:GetHeight()))
    collectionScroll:UpdateScrollChildRect()
    panel.sidebarScroll:UpdateScrollChildRect()
    if sidebarBar then sidebarBar.Update() end
    if collectionBar then collectionBar.Update() end
    if visibleCount == 0 then emptyLabel:Show() else emptyLabel:Hide() end
    if visibleCount == 0 then
        emptyLabel:ClearAllPoints()
        emptyLabel:SetPoint("TOP", collectionContent, "TOP", 0, -24)
    end
end

local function CreateCollection()
    panel = UI.CreatePanel("SimpleTweaksEmoteCollection", UIParent, 0.94)
    panel:EnableMouse(true)
    panel:SetFrameStrata("FULLSCREEN_DIALOG")
    panel:SetClampedToScreen(true)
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
    panel.collectionInset = UI.CreateInset(panel)
    listInset = UI.CreateInset(panel)
    panel.listInset = listInset
    searchBox = UI.CreateSearchBox(panel, "SimpleTweaksEmoteCollectionSearch")
    searchBox:SetTextInsets(8, 8, 0, 0)
    if searchBox.Instructions then
        searchBox.Instructions:SetText(L("emoteCollection.search"))
    end
    searchBox:HookScript("OnTextChanged", function(self)
        if panel.CancelCollectionDrag then panel.CancelCollectionDrag() end
        CloseContextMenu()
        currentSearch = Trim(self:GetText())
        collectionScroll:SetVerticalScroll(0)
        panel.sidebarScroll:SetVerticalScroll(0)
        RefreshCollection()
    end)

    panel.sidebarScroll, sidebarContent = UI.CreateScrollFrame(panel.sidebar, nil, 150, 400, 27, false)
    collectionScroll, collectionContent = UI.CreateScrollFrame(panel.collectionInset, nil, 600, 400, TILE_HEIGHT + TILE_GAP, false)
    listScroll, listContent = UI.CreateScrollFrame(listInset, nil, 180, 400, 24, false)
    panel.collectionScroll = collectionScroll
    sidebarBar = UI.CreateScrollBar(panel.sidebarScroll, panel.sidebar, nil, 27, 10)
    collectionBar = UI.CreateScrollBar(collectionScroll, panel.collectionInset, nil, TILE_HEIGHT + TILE_GAP, 6)
    listBar = UI.CreateScrollBar(listScroll, listInset, nil, 24, 6)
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
            selectedList = wheelIndex
            if listScroll then listScroll:SetVerticalScroll(0) end
            if listStatus then listStatus:SetText(L("emoteCollection.dropHint")) end
            RefreshListColumn()
        end)
    panel.GetSelectedWheel = function() return selectedList end
    listDropdown:ClearAllPoints()
    listDropdown:SetPoint("TOPLEFT", listInset, "TOPLEFT", 8, -8)
    listStatus = listInset:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    listStatus:SetJustifyH("LEFT")
    listStatus:SetWordWrap(true)
    listStatus:SetPoint("TOPLEFT", listInset, "TOPLEFT", 8, -34)
    listStatus:SetPoint("TOPRIGHT", listInset, "TOPRIGHT", -8, -34)
    listStatus:SetHeight(22)
    listStatus:SetText(L("emoteCollection.dropHint"))
    panel.listDropdown = listDropdown
    panel.listStatus = listStatus
    panel.listChoices = listChoices

    for slot = 1, 20 do
        local row = CreateQuietButton(listContent)
        row:SetSize(140, 22)
        local grip = CreateDragGrip(row, 4)
        row.dragGrip = grip
        local label = row.label
        label:ClearAllPoints()
        label:SetPoint("LEFT", row, "LEFT", 18, 0)
        label:SetPoint("RIGHT", row, "RIGHT", -4, 0)
        row:SetFontString(label)
        row.listSlot = slot
        row:SetPoint("TOPLEFT", listContent, "TOPLEFT", 0, -(slot - 1) * 24)
        row:SetPoint("TOPRIGHT", listContent, "TOPRIGHT", 0, -(slot - 1) * 24)
        local highlight = row:CreateTexture(nil, "OVERLAY")
        highlight:SetAllPoints(row)
        if highlight.SetColorTexture then
            highlight:SetColorTexture(1, 0.82, 0.15, 0.24)
        end
        highlight:Hide()
        row.dropHighlight = highlight
        row:RegisterForDrag("LeftButton")
        row:SetScript("OnDragStart", function(self)
            local emote = self.listEmote
            if not emote then return end
            if panel.BeginCollectionDrag then
                panel.BeginCollectionDrag("list", emote, self.listSlot)
            end
        end)
        row:SetScript("OnDragStop", function()
            if panel.FinishCollectionDrag then panel.FinishCollectionDrag() end
        end)
        row:SetScript("OnEnter", function(self)
            self.quietHighlight:Show()
            if self.listEmote and not dragState then
                activeTooltip = self
                GameTooltip:SetOwner(self, "ANCHOR_LEFT")
                GameTooltip:SetText(self.listSlot .. ". " .. self.listLabel)
                GameTooltip:AddLine("/" .. self.listEmote.token, 0.9, 0.79, 0.61)
                GameTooltip:Show()
            end
        end)
        row:SetScript("OnLeave", function(self)
            self.quietHighlight:Hide()
            if activeTooltip == self then
                activeTooltip = nil
                GameTooltip:Hide()
            end
        end)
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
            row.listLabel = emote and EmoteDisplayLabel(tokens[slot]) or L("emoteCollection.emptySlot")
            row.dragGrip:SetShown(emote ~= nil)
            row.quietBackground:SetColorTexture(0.10, 0.085, 0.065, emote and 0.94 or 0.52)
            row:SetText(string.format("%02d. %s", slot, row.listLabel))
            if activeTooltip == row then
                activeTooltip = nil
                GameTooltip:Hide()
            end
        end
        listContent:SetHeight(ST.EmoteWheelSlotCount(selectedList) * 24)
        listScroll:UpdateScrollChildRect()
        if listBar then listBar.Update() end
    end
    NotifyListChanged = function()
        RefreshListColumn()
        if onChanged then onChanged() end
    end

    local function CursorInside(frame, x, y)
        if not frame or not frame.IsShown or not frame:IsShown() then return false end
        if frame.IsVisible and not frame:IsVisible() then return false end
        local left, right = frame:GetLeft(), frame:GetRight()
        local top, bottom = frame:GetTop(), frame:GetBottom()
        return left and right and top and bottom
            and x >= left and x <= right and y <= top and y >= bottom
    end
    local function DropTargetAtCursor()
        local x, y = GetCursorPosition()
        local scale = UIParent:GetEffectiveScale()
        if not scale or scale == 0 then scale = 1 end
        x, y = x / scale, y / scale
        if not CursorInside(listScroll, x, y) then return nil end
        for _, row in ipairs(listRows) do
            if row:IsShown() and CursorInside(row, x, y) then return row end
        end
    end
    local function ClearCollectionDrag()
        panel:SetScript("OnUpdate", nil)
        if dropTargetRow then dropTargetRow.dropHighlight:Hide() end
        dropTargetRow = nil
        dragState = nil
    end
    local function UpdateCollectionDrag()
        local target = DropTargetAtCursor()
        if target == dropTargetRow then return end
        if dropTargetRow then dropTargetRow.dropHighlight:Hide() end
        dropTargetRow = target
        if target then target.dropHighlight:Show() end
    end
    panel.CancelCollectionDrag = ClearCollectionDrag
    panel.BeginCollectionDrag = function(kind, emote, slot)
        if not emote then return end
        CloseContextMenu()
        if activeTooltip then
            activeTooltip = nil
            GameTooltip:Hide()
        end
        ClearCollectionDrag()
        dragState = { kind = kind, emote = emote, slot = slot, wheel = selectedList }
        panel:SetScript("OnUpdate", UpdateCollectionDrag)
        UpdateCollectionDrag()
    end
    panel.FinishCollectionDrag = function()
        if not dragState then return end
        local state = dragState
        local target = DropTargetAtCursor()
        ClearCollectionDrag()
        if not target or state.wheel ~= selectedList or not panel:IsShown() then return end
        if state.kind == "catalog" then
            local ok, reason = ST.InsertEmoteWheelSlot(selectedList, target.listSlot, state.emote.id)
            if not ok then
                if reason == "duplicate" then
                    listStatus:SetText(L("emoteCollection.dropDuplicate"):format(state.emote.label))
                elseif reason == "full" then
                    listStatus:SetText(L("emoteCollection.dropFull"))
                end
                return
            end
            if selectedList == 4 and not ST.EmoteWheelFavoritesEnabled() then
                ST.SetEmoteWheelFavorites(true)
            end
            listStatus:SetText(L("emoteCollection.dropHint"))
            NotifyListChanged()
        elseif state.kind == "list" and state.wheel == selectedList
            and ST.MoveEmoteWheelSlot(selectedList, state.slot, target.listSlot) then
            listStatus:SetText(L("emoteCollection.dropHint"))
            NotifyListChanged()
        end
    end
    RefreshListColumn()
    collectionScroll:HookScript("OnVerticalScroll", function()
        CloseContextMenu()
    end)
    panel.sidebarScroll:HookScript("OnVerticalScroll", function()
        CloseContextMenu()
    end)
    listScroll:HookScript("OnVerticalScroll", function()
        CloseContextMenu()
    end)
    local categories = BuildEmotes()
    for _, category in ipairs(categories) do
        local header = collectionContent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        header:SetTextColor(1, 0.82, 0.15)
        sectionHeaders[#sectionHeaders + 1] = { category = category, heading = header }

        local button = UI.CreateButton(sidebarContent, "", 150, 25)
        local label = button.GetFontString and button:GetFontString()
        if label then label:SetJustifyH("LEFT") end
        categoryButtons[category.id] = button

        for _, emote in ipairs(category.emotes) do
            local tile = CreateQuietButton(collectionContent)
            tile:SetSize(TILE_WIDTH, TILE_HEIGHT)
            tile:RegisterForClicks("LeftButtonUp", "RightButtonUp")
            tile.dragGrip = CreateDragGrip(tile, 4)
            local tileLabel = tile:GetFontString()
            tile:SetFontString(tileLabel)
            tileLabel:ClearAllPoints()
            tileLabel:SetPoint("LEFT", tile, "LEFT", 17, 0)
            tileLabel:SetPoint("RIGHT", tile, "RIGHT", -23, 0)
            tileLabel:SetJustifyH("LEFT")
            if tileLabel.SetWordWrap then tileLabel:SetWordWrap(false) end
            tile:SetScript("OnClick", function(self, mouseButton)
                if mouseButton == "RightButton" then OpenContextMenu(self.emote) end
            end)
            collectionBar.BindWheel(tile)
            tile:RegisterForDrag("LeftButton")
            tile:SetScript("OnDragStart", function(self)
                if panel.BeginCollectionDrag then
                    panel.BeginCollectionDrag("catalog", self.emote)
                end
            end)
            tile:SetScript("OnDragStop", function()
                if panel.FinishCollectionDrag then panel.FinishCollectionDrag() end
            end)
            local play = CreateQuietButton(tile, "GameFontHighlightSmall")
            play:SetSize(20, TILE_HEIGHT)
            play:SetPoint("RIGHT", tile, "RIGHT")
            play:SetText("▶")
            play.quietBackground:SetColorTexture(0, 0, 0, 0)
            play.quietHighlight:SetColorTexture(0.72, 0.56, 0.30, 0.1)
            local playLabel = play:GetFontString()
            if playLabel then
                playLabel:ClearAllPoints()
                playLabel:SetPoint("CENTER", play, "CENTER")
                playLabel:SetTextColor(0.9, 0.8, 0.55)
            end
            play:RegisterForClicks("LeftButtonUp", "RightButtonUp")
            play:SetScript("OnClick", function(self, mouseButton)
                if mouseButton == "RightButton" then
                    OpenContextMenu(self.emote)
                elseif ST.PerformEmote then
                    ST.PerformEmote(self.emote.token)
                end
            end)
            collectionBar.BindWheel(play)
            local function ShowTileTooltip(self)
                if dragState then return end
                self.quietHighlight:Show()
                activeTooltip = self
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText(self.emote.label, 1, 0.82, 0.15)
                GameTooltip:AddLine("/" .. self.emote.token, 0.9, 0.79, 0.61)
                if self.collectionRole == "play" then
                    GameTooltip:AddLine(L("emoteCollection.play"), 0.9, 0.79, 0.61)
                end
                GameTooltip:Show()
            end
            tile.collectionRole = "tile"
            play.collectionRole = "play"
            tile:SetScript("OnEnter", ShowTileTooltip)
            play:SetScript("OnEnter", ShowTileTooltip)
            tile:SetScript("OnLeave", function(self)
                self.quietHighlight:Hide()
                if activeTooltip == self then
                    activeTooltip = nil
                    GameTooltip:Hide()
                end
            end)
            play:SetScript("OnLeave", function(self)
                self.quietHighlight:Hide()
                if activeTooltip == self then
                    activeTooltip = nil
                    GameTooltip:Hide()
                end
            end)
            emoteButtons[emote.id] = { tile = tile, play = play }
        end
    end
    emptyLabel = collectionContent:CreateFontString(nil, "ARTWORK", "GameFontDisable")
    emptyLabel:SetText(L("emoteCollection.empty"))
    emptyLabel:Hide()

    panel:SetScript("OnSizeChanged", function(_, width, height)
        if width > 0 and height > 0 then
            ResizeCollection(width, height)
            RefreshCollection()
        end
    end)
    panel:SetScript("OnShow", function()
        local screenWidth = UIParent:GetWidth()
        local screenHeight = UIParent:GetHeight()
        local width = math.max(360, math.min(1160, screenWidth - 32))
        local height = math.max(280, math.min(650, screenHeight - 32))
        panel:ClearAllPoints()
        panel:SetPoint("CENTER", UIParent, "CENTER")
        panel:SetSize(width, height)
        if searchBox:GetText() ~= "" then searchBox:SetText("") end
        collectionScroll:SetVerticalScroll(0)
        panel.sidebarScroll:SetVerticalScroll(0)
    end)
    panel:SetScript("OnHide", function()
        if panel.CancelCollectionDrag then panel.CancelCollectionDrag() end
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

function ST.OpenEmoteCollection(onEmoteListChanged, initialWheel)
    initialWheel = tonumber(initialWheel)
    if initialWheel and initialWheel >= 1 and initialWheel <= 4 then
        selectedList = math.floor(initialWheel)
    end
    onChanged = onEmoteListChanged
    if not panel then CreateCollection() end
    if listChoices and refreshListDropdown then
        for wheelIndex = 1, 4 do
            listChoices[wheelIndex].label = ST.EmoteWheelName(wheelIndex)
        end
        refreshListDropdown(true)
    end
    if listStatus then listStatus:SetText(L("emoteCollection.dropHint")) end
    RefreshListColumn()
    RefreshCollection()
    panel:Show()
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
        end
        table.sort(section.category.emotes, function(first, second)
            if first.label == second.label then return first.id < second.id end
            return first.label < second.label
        end)
    end
    if searchBox.Instructions then
        searchBox.Instructions:SetText(L("emoteCollection.search"))
    end
    if listMenuButton then listMenuButton:SetText(L("emoteCollection.addToList")) end
    if favoritesMenuButton then favoritesMenuButton:SetText(L("emoteCollection.addToFavorites")) end
    if backMenuButton then backMenuButton:SetText(L("emoteCollection.back")) end
    if listChoices and refreshListDropdown then
        for wheelIndex = 1, 4 do
            listChoices[wheelIndex].label = ST.EmoteWheelName(wheelIndex)
        end
        refreshListDropdown(true)
    end
    if listStatus then listStatus:SetText(L("emoteCollection.dropHint")) end
    RefreshListColumn()
    RefreshCollection()
end
