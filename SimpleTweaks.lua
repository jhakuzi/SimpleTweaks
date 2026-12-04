-- Kern: gemeinsame Helfer. Die einzelnen Funktionen liegen in eigenen Dateien.
local addonName = ...
SimpleTweaks = SimpleTweaks or {}
local ST = SimpleTweaks

ST.addonName = addonName
ST.optionChecks = {}
ST.activeNameplateUnits = {}
ST.nameplateByUnit = {}
ST.DEFAULTS = {
    uiLanguage = "deDE",
    optionsWidth = 780,
    optionsHeight = 540,
    disableMapFade = true,
    hideMacroNames = true,
    hunterRangeIndicator = false,
    hunterRangeIndicatorPosition = "leftOfHealthBar",
    hideStanceBar = false,
    npcNameOnly = false,
    showFps = false,
    instantLoot = false,
    lootReceiptEnabled = true,
    comboPoints = false,
    farmHud = false,
    farmHudShowMinimapButton = true,
    farmHudSize = 440,
    farmHudRotate = false,
    farmHudQuestBlobs = true,
    hideInterfaceScreenshot = false,
    fvCaptureEnabled = false,
    suppressAddonToasts = false,
    questTrackerOutline = false,
    emoteWheel = false,
    emoteWheelCount = 3,
    emoteWheelNamesOnly = false,
    emoteWheelHideListIcons = false,
    emoteWheelHideButtonTooltip = false,
    emoteWheelFavorites = false,
    emoteWheelShowButton = true,
    emoteWheelStyle = "wheel",
    emoteWheelX = 340,
    emoteWheelY = 40,
    swingTimer = false,
    swingTimerAnchorPlayer = false,
    swingTimerFontSize = 18,
    swingTimerDecimals = 1,
    swingTimerColorR = 1,
    swingTimerColorG = 0.86,
    swingTimerColorB = 0.55,
    swingTimerStyle = "text",
    swingTimerPie = "drain",
    swingTimerSpark = false,
    swingTimerCircleSize = 9,
    swingTimerCircleR = 1,
    swingTimerCircleG = 0.86,
    swingTimerCircleB = 0.55,
    swingTimerCircleA = 1,
    swingTimerBorderR = 0,
    swingTimerBorderG = 0,
    swingTimerBorderB = 0,
    swingTimerBorderA = 1,
    swingTimerLineA = 1,
    swingTimerLineThickness = 1,
    swingTimerBackR = 0.02,
    swingTimerBackG = 0.02,
    swingTimerBackB = 0.02,
    swingTimerBackA = 0.82,
    fiveSec = false,
    fiveSecFontSize = 18,
    fiveSecDecimals = 1,
    fiveSecColorR = 0.45,
    fiveSecColorG = 0.72,
    fiveSecColorB = 1,
    fiveSecStyle = "circle",
    fiveSecPie = "drain",
    fiveSecSpark = false,
    fiveSecCircleSize = 9,
    fiveSecCircleR = 0.45,
    fiveSecCircleG = 0.72,
    fiveSecCircleB = 1,
    fiveSecCircleA = 1,
    fiveSecBorderR = 0,
    fiveSecBorderG = 0,
    fiveSecBorderB = 0,
    fiveSecBorderA = 1,
    fiveSecLineA = 1,
    fiveSecLineThickness = 1,
    fiveSecBackR = 0.02,
    fiveSecBackG = 0.05,
    fiveSecBackB = 0.1,
    fiveSecBackA = 0.82,
}

function ST.Print(message)
    DEFAULT_CHAT_FRAME:AddMessage("|cffd6a45eSimpleTweaks:|r " .. message)
end

function ST.IsEnabled(setting)
    return SimpleTweaksDB ~= nil and SimpleTweaksDB[setting] ~= false
end

function ST.GetRangeIndicatorPosition()
    local position = SimpleTweaksDB and SimpleTweaksDB.hunterRangeIndicatorPosition
    if position == "aboveName" or position == "topLeft" then
        return position
    end
    return ST.DEFAULTS.hunterRangeIndicatorPosition
end

function ST.NormalizeEmoteWheelStyle(value)
    if value == "list" then
        return "list"
    end
    return "wheel"
end

function ST.GetEmoteWheelStyle()
    return ST.NormalizeEmoteWheelStyle(SimpleTweaksDB and SimpleTweaksDB.emoteWheelStyle)
end

function ST.SetEmoteWheelStyle(style)
    style = ST.NormalizeEmoteWheelStyle(style)
    if SimpleTweaksDB then
        SimpleTweaksDB.emoteWheelStyle = style
    end
    return style
end

function ST.NormalizeEmoteWheelCount(value)
    local count = tonumber(value)
    if count == 1 or count == 2 or count == 3 then
        return count
    end
    return 3
end

function ST.GetEmoteWheelCount()
    return ST.NormalizeEmoteWheelCount(SimpleTweaksDB and SimpleTweaksDB.emoteWheelCount)
end

function ST.EmoteWheelFavoritesEnabled()
    return SimpleTweaksDB and SimpleTweaksDB.emoteWheelFavorites == true or false
end

function ST.EmoteWheelSlotCount(wheelIndex)
    wheelIndex = tonumber(wheelIndex)
    if wheelIndex == 1 or wheelIndex == 2 or wheelIndex == 3 or wheelIndex == 4 then
        return 20
    end
    return 12
end

function ST.EmotePageWheel(pageIndex)
    pageIndex = math.floor(tonumber(pageIndex) or 1)
    if ST.EmoteWheelFavoritesEnabled() then
        if pageIndex <= 1 then
            return 4
        end
        return pageIndex - 1
    end
    return pageIndex
end

local EMOTE_SLOT_COUNT = 12

local function EmoteDefinition(token, icon)
    return {
        id = token,
        token = token,
        icon = "Interface\\AddOns\\" .. ST.addonName .. "\\Media\\Emotes\\" .. icon .. ".tga",
    }
end

ST.EMOTE_WHEELS = {
    {
        name = "emoteWheel.name.1",
        emotes = {
            EmoteDefinition("WAVE", "wave"),
            EmoteDefinition("BOW", "bow"),
            EmoteDefinition("SALUTE", "salute"),
            EmoteDefinition("CHEER", "cheer"),
            EmoteDefinition("THANK", "agree"),
            EmoteDefinition("WELCOME", "greet"),
            EmoteDefinition("HELLO", "hello"),
            EmoteDefinition("BYE", "bye"),
            EmoteDefinition("FLIRT", "flirt"),
            EmoteDefinition("KISS", "kiss"),
            EmoteDefinition("HUG", "hug"),
            EmoteDefinition("DANCE", "dance"),
        },
    },
    {
        name = "emoteWheel.name.2",
        emotes = {
            EmoteDefinition("LAUGH", "laugh"),
            EmoteDefinition("ROFL", "guffaw"),
            EmoteDefinition("CRY", "cry"),
            EmoteDefinition("RUDE", "insult"),
            EmoteDefinition("ROAR", "angry"),
            EmoteDefinition("THREATEN", "threaten"),
            EmoteDefinition("FLEX", "flex"),
            EmoteDefinition("VICTORY", "victory"),
            EmoteDefinition("POINT", "pointup"),
            EmoteDefinition("SHRUG", "shrug"),
            EmoteDefinition("NOD", "agree"),
            EmoteDefinition("NO", "disagree"),
        },
    },
    {
        name = "emoteWheel.name.3",
        emotes = {
            EmoteDefinition("SIT", "sit"),
            EmoteDefinition("KNEEL", "kneel"),
            EmoteDefinition("SLEEP", "sleep"),
            EmoteDefinition("DRINK", "drink"),
            EmoteDefinition("EAT", "eat"),
            EmoteDefinition("YAWN", "sleepy"),
            EmoteDefinition("PRAY", "pray"),
            EmoteDefinition("TRAIN", "ding"),
            EmoteDefinition("CHARGE", "charge"),
            EmoteDefinition("APPLAUD", "applaud"),
            EmoteDefinition("SURRENDER", "surrender"),
            EmoteDefinition("WHISTLE", "breath"),
        },
    },
}

local emoteByKey

local function IndexEmotes()
    if emoteByKey then
        return
    end
    emoteByKey = {}
    local function Add(key, emote)
        if type(key) == "string" and key ~= "" and emoteByKey[key] == nil then
            emoteByKey[key] = emote
        end
    end
    -- Ids zuerst. Ein Token darf einen Alias mit demselben Namen nicht verdecken.
    for _, wheelData in ipairs(ST.EMOTE_WHEELS) do
        for _, emote in ipairs(wheelData.emotes) do
            Add(emote.id or emote.token, emote)
        end
    end
    for _, emote in ipairs(ST.EMOTE_CATALOG or {}) do
        Add(emote.id, emote)
    end
    for _, wheelData in ipairs(ST.EMOTE_WHEELS) do
        for _, emote in ipairs(wheelData.emotes) do
            Add(emote.token, emote)
        end
    end
    for _, emote in ipairs(ST.EMOTE_CATALOG or {}) do
        Add(emote.token, emote)
    end
end

function ST.EmoteByToken(token)
    IndexEmotes()
    return emoteByKey[token]
end

function ST.EmoteLabel(emote)
    return ST.GetUIString("emote." .. (emote.id or emote.token))
end

function ST.EmoteSlotAngle(index)
    return math.pi / 2 - (index - 0.5) * (2 * math.pi / EMOTE_SLOT_COUNT)
end

local function EmoteWheelIndex(wheelIndex)
    wheelIndex = tonumber(wheelIndex)
    if wheelIndex == 1 or wheelIndex == 2 or wheelIndex == 3 or wheelIndex == 4 then
        return wheelIndex
    end
end

local function StoredEmoteWheelTokens(wheelIndex)
    local defaults = ST.EMOTE_WHEELS[wheelIndex]
    local saved = SimpleTweaksDB and SimpleTweaksDB.emoteWheelLayout
    saved = type(saved) == "table" and saved[wheelIndex] or nil
    local tokens = {}
    for index = 1, ST.EmoteWheelSlotCount(wheelIndex) do
        local savedSlot
        if type(saved) == "table" then
            savedSlot = saved[index]
        end
        if savedSlot == false then
            tokens[index] = false
        elseif type(savedSlot) == "string" and ST.EmoteByToken(savedSlot) then
            tokens[index] = savedSlot
        else
            local emote = defaults and defaults.emotes[index]
            tokens[index] = emote and emote.token or nil
        end
    end
    return tokens
end

function ST.EmoteWheelTokens(wheelIndex)
    local stored = StoredEmoteWheelTokens(wheelIndex)
    local tokens = {}
    for index = 1, ST.EmoteWheelSlotCount(wheelIndex) do
        local token = stored[index]
        if type(token) == "string" then
            tokens[index] = token
        end
    end
    return tokens
end

local function StoreEmoteWheelTokens(wheelIndex, tokens)
    if not SimpleTweaksDB then
        return
    end
    local layout = SimpleTweaksDB.emoteWheelLayout
    if type(layout) ~= "table" then
        layout = {}
        SimpleTweaksDB.emoteWheelLayout = layout
    end
    layout[wheelIndex] = tokens
    if ST.RefreshEmoteWheel then
        ST.RefreshEmoteWheel()
    end
end

local function ValidEmoteWheel(wheelIndex, slot)
    wheelIndex = EmoteWheelIndex(wheelIndex)
    slot = tonumber(slot)
    if not wheelIndex or not slot or slot < 1 or slot > ST.EmoteWheelSlotCount(wheelIndex) then
        return nil
    end
    return wheelIndex, slot
end

-- Anzeigename nur für den Listeneintrag. Der Emote-Token bleibt der Befehl.
local function ClearStoredListLabel(wheelIndex, token)
    local emote = ST.EmoteByToken(token)
    local labels = SimpleTweaksDB and SimpleTweaksDB.emoteListLabels
    local byWheel = emote and type(labels) == "table" and labels[wheelIndex]
    if type(byWheel) == "table" then
        byWheel[emote.id] = nil
    end
end

local function LimitListLabel(value, maxChars)
    local count, index = 0, 1
    while index <= #value and count < maxChars do
        local byte = value:byte(index)
        local size = 1
        if byte >= 240 then
            size = 4
        elseif byte >= 224 then
            size = 3
        elseif byte >= 192 then
            size = 2
        end
        if index + size - 1 > #value then
            break
        end
        index = index + size
        count = count + 1
    end
    return value:sub(1, index - 1)
end

function ST.EmoteListLabel(wheelIndex, token)
    local emote = type(token) == "table" and token or ST.EmoteByToken(token)
    if type(emote) ~= "table" then
        return ""
    end
    wheelIndex = tonumber(wheelIndex)
    local labels = SimpleTweaksDB and SimpleTweaksDB.emoteListLabels
    local byWheel = wheelIndex and type(labels) == "table" and labels[wheelIndex]
    local custom = type(byWheel) == "table" and byWheel[emote.id]
    if type(custom) == "string" then
        custom = custom:match("^%s*(.-)%s*$")
        if custom and custom ~= "" then
            return custom
        end
    end
    return ST.EmoteLabel(emote)
end

function ST.SetEmoteListLabel(wheelIndex, token, name)
    wheelIndex = EmoteWheelIndex(wheelIndex)
    local emote = ST.EmoteByToken(token)
    if not wheelIndex or not emote or not SimpleTweaksDB then
        return
    end
    local labels = SimpleTweaksDB.emoteListLabels
    if type(labels) ~= "table" then
        labels = {}
        SimpleTweaksDB.emoteListLabels = labels
    end
    local byWheel = labels[wheelIndex]
    if type(byWheel) ~= "table" then
        byWheel = {}
        labels[wheelIndex] = byWheel
    end
    name = type(name) == "string" and (name:match("^%s*(.-)%s*$") or "") or ""
    name = LimitListLabel(name, 32)
    if name == "" or name == ST.EmoteLabel(emote) then
        byWheel[emote.id] = nil
    else
        byWheel[emote.id] = name
    end
    if ST.RefreshEmoteWheel then
        ST.RefreshEmoteWheel()
    end
end

function ST.SetEmoteWheelSlot(wheelIndex, slot, token)
    wheelIndex, slot = ValidEmoteWheel(wheelIndex, slot)
    if not wheelIndex or not ST.EmoteByToken(token) then
        return
    end
    local tokens = StoredEmoteWheelTokens(wheelIndex)
    local previous = tokens[slot]
    tokens[slot] = token
    StoreEmoteWheelTokens(wheelIndex, tokens)
    if type(previous) == "string" and previous ~= token then
        local oldEmote = ST.EmoteByToken(previous)
        local newEmote = ST.EmoteByToken(token)
        if oldEmote and (not newEmote or oldEmote.id ~= newEmote.id) then
            local stillThere = false
            for index = 1, ST.EmoteWheelSlotCount(wheelIndex) do
                local existing = ST.EmoteByToken(tokens[index])
                if existing and existing.id == oldEmote.id then
                    stillThere = true
                    break
                end
            end
            if not stillThere then
                ClearStoredListLabel(wheelIndex, oldEmote.id)
            end
        end
    end
end

function ST.ClearEmoteWheelSlot(wheelIndex, slot)
    wheelIndex, slot = ValidEmoteWheel(wheelIndex, slot)
    if not wheelIndex then
        return
    end
    local tokens = StoredEmoteWheelTokens(wheelIndex)
    local previous = tokens[slot]
    tokens[slot] = false
    StoreEmoteWheelTokens(wheelIndex, tokens)
    local oldEmote = type(previous) == "string" and ST.EmoteByToken(previous) or nil
    if not oldEmote then
        return
    end
    for index = 1, ST.EmoteWheelSlotCount(wheelIndex) do
        local existing = ST.EmoteByToken(tokens[index])
        if existing and existing.id == oldEmote.id then
            return
        end
    end
    ClearStoredListLabel(wheelIndex, oldEmote.id)
end

function ST.SwapEmoteWheelSlots(wheelIndex, firstSlot, secondSlot)
    local _
    wheelIndex, firstSlot = ValidEmoteWheel(wheelIndex, firstSlot)
    _, secondSlot = ValidEmoteWheel(wheelIndex, secondSlot)
    if not wheelIndex or not secondSlot or firstSlot == secondSlot then
        return
    end
    local tokens = StoredEmoteWheelTokens(wheelIndex)
    tokens[firstSlot], tokens[secondSlot] = tokens[secondSlot], tokens[firstSlot]
    StoreEmoteWheelTokens(wheelIndex, tokens)
end

function ST.MoveEmoteWheelSlot(wheelIndex, fromSlot, toSlot)
    if not SimpleTweaksDB then
        return false
    end
    wheelIndex = EmoteWheelIndex(wheelIndex)
    fromSlot = tonumber(fromSlot)
    toSlot = tonumber(toSlot)
    local capacity = wheelIndex and ST.EmoteWheelSlotCount(wheelIndex)
    if not capacity or not fromSlot or not toSlot
        or fromSlot % 1 ~= 0 or toSlot % 1 ~= 0
        or fromSlot < 1 or fromSlot > capacity or toSlot < 1 or toSlot > capacity
        or fromSlot == toSlot then
        return false
    end

    local tokens = StoredEmoteWheelTokens(wheelIndex)
    local source = tokens[fromSlot]
    if type(source) ~= "string" or not ST.EmoteByToken(source) then
        return false
    end

    local destination = tokens[toSlot]
    if type(destination) == "string" and ST.EmoteByToken(destination) then
        if fromSlot < toSlot then
            for slot = fromSlot, toSlot - 1 do
                tokens[slot] = tokens[slot + 1]
            end
        else
            for slot = fromSlot, toSlot + 1, -1 do
                tokens[slot] = tokens[slot - 1]
            end
        end
        tokens[toSlot] = source
    else
        tokens[toSlot] = source
        tokens[fromSlot] = false
    end

    StoreEmoteWheelTokens(wheelIndex, tokens)
    return true
end

function ST.InsertEmoteWheelSlot(wheelIndex, slot, emoteId)
    if not SimpleTweaksDB then return false, "invalid" end
    wheelIndex, slot = ValidEmoteWheel(wheelIndex, slot)
    local emote = ST.EmoteByToken(emoteId)
    if not wheelIndex or not slot or slot % 1 ~= 0 or not emote then return false, "invalid" end

    local tokens = StoredEmoteWheelTokens(wheelIndex)
    for index = 1, ST.EmoteWheelSlotCount(wheelIndex) do
        local existing = ST.EmoteByToken(tokens[index])
        if existing and existing.id == emote.id then return false, "duplicate" end
    end

    if type(tokens[slot]) ~= "string" or not ST.EmoteByToken(tokens[slot]) then
        tokens[slot] = emote.id
        StoreEmoteWheelTokens(wheelIndex, tokens)
        return true
    end

    local capacity = ST.EmoteWheelSlotCount(wheelIndex)
    local freeAfter
    for index = slot + 1, capacity do
        if type(tokens[index]) ~= "string" or not ST.EmoteByToken(tokens[index]) then
            freeAfter = index
            break
        end
    end
    if freeAfter then
        for index = freeAfter, slot + 1, -1 do
            tokens[index] = tokens[index - 1]
        end
    else
        local freeBefore
        for index = slot - 1, 1, -1 do
            if type(tokens[index]) ~= "string" or not ST.EmoteByToken(tokens[index]) then
                freeBefore = index
                break
            end
        end
        if not freeBefore then return false, "full" end
        for index = freeBefore, slot - 1 do
            tokens[index] = tokens[index + 1]
        end
    end
    tokens[slot] = emote.id
    StoreEmoteWheelTokens(wheelIndex, tokens)
    return true
end

function ST.EmoteWheelName(wheelIndex)
    local names = SimpleTweaksDB and SimpleTweaksDB.emoteWheelNames
    local custom = type(names) == "table" and names[wheelIndex]
    if type(custom) == "string" then
        custom = custom:match("^%s*(.-)%s*$")
        if custom and custom ~= "" then
            return custom
        end
    end
    local wheelData = ST.EMOTE_WHEELS[wheelIndex]
    if wheelData then
        return ST.GetUIString(wheelData.name)
    end
    if wheelIndex == 4 then
        return ST.GetUIString("emoteWheel.name.4")
    end
    return ""
end

function ST.SetEmoteWheelName(wheelIndex, name)
    wheelIndex = EmoteWheelIndex(wheelIndex)
    if not wheelIndex or not SimpleTweaksDB then
        return
    end
    local names = SimpleTweaksDB.emoteWheelNames
    if type(names) ~= "table" then
        names = {}
        SimpleTweaksDB.emoteWheelNames = names
    end
    name = type(name) == "string" and (name:match("^%s*(.-)%s*$") or "") or ""
    if #name > 24 then
        name = name:sub(1, 24)
    end
    local wheelData = ST.EMOTE_WHEELS[wheelIndex]
    local defaultName = wheelData and ST.GetUIString(wheelData.name) or (wheelIndex == 4 and ST.GetUIString("emoteWheel.name.4") or "")
    if name == "" or name == defaultName then
        names[wheelIndex] = nil
    else
        names[wheelIndex] = name
    end
    if ST.RefreshEmoteWheelLocale then
        ST.RefreshEmoteWheelLocale()
    end
end

function ST.ResetEmoteWheelLayout(wheelIndex)
    wheelIndex = EmoteWheelIndex(wheelIndex)
    if not wheelIndex or not SimpleTweaksDB then
        return
    end
    local layout = SimpleTweaksDB.emoteWheelLayout
    if type(layout) == "table" then
        layout[wheelIndex] = nil
    end
    local labels = SimpleTweaksDB.emoteListLabels
    if type(labels) == "table" then
        labels[wheelIndex] = nil
    end
    if ST.RefreshEmoteWheel then
        ST.RefreshEmoteWheel()
    end
end

function ST.NamePlateFor(unit)
    if type(C_NamePlate) ~= "table" or type(C_NamePlate.GetNamePlateForUnit) ~= "function" then
        return nil
    end
    local ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit)
    if not ok or not plate then
        return nil
    end
    return plate
end

function ST.PlainBoolean(value)
    if value == nil then
        return nil
    end
    if issecretvalue and issecretvalue(value) then
        return nil
    end
    return value and true or false
end
