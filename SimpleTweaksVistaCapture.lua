-- Vista location codes, recent captures, and copy windows adapted from Forever Vistas Capture.
local ST = SimpleTweaks
local L = ST.GetUIString
local historyWindow
local copyWindow
local historyRows = {}
local historyEdit
local copyEdit
local historyEmptyLabel
local historyInstruction
local copyHeading
local copyInstruction
local vistaUIInitialized = false
local initializeVistaUI
local historyPositionInitialized = false
local copyRequestId = 0
local copyCode

local function finite(value)
    return type(value) == "number" and value == value and value > -math.huge and value < math.huge
end

local function validMapID(value)
    return finite(value) and value >= 0 and value <= 2147483647 and value == math.floor(value)
end

function ST.CleanVistaCapture(capture)
    if type(capture) ~= "table" then
        return nil
    end
    local cleaned = {
        zone = type(capture.zone) == "string" and capture.zone:sub(1, 120) or "",
        timestamp = finite(capture.timestamp) and capture.timestamp >= 0 and capture.timestamp <= 253402300799 and capture.timestamp or nil,
    }
    if validMapID(capture.mapID) and finite(capture.x) and finite(capture.y)
        and capture.x >= 0 and capture.x <= 100 and capture.y >= 0 and capture.y <= 100 then
        cleaned.mapID, cleaned.x, cleaned.y = capture.mapID, capture.x, capture.y
        return cleaned
    end

    local indoor = capture.kind == "DUNGEON" or capture.kind == "RAID"
    local validName = type(capture.name) == "string" and #capture.name <= 120 and not capture.name:find("[%c]")
    if indoor and validMapID(capture.instanceID) and capture.instanceID > 0 then
        cleaned.kind, cleaned.instanceID = capture.kind, capture.instanceID
        if validName then
            cleaned.name = capture.name
        end
        return cleaned
    end
    if (indoor or capture.kind == "UNKNOWN") and validName then
        cleaned.kind, cleaned.name = capture.kind, capture.name
        return cleaned
    end
    return nil
end

function ST.EncodeVistaCapture(capture)
    capture = ST.CleanVistaCapture(capture)
    if not capture then
        return nil
    end
    if capture.mapID then
        return string.format("FV2:%d:%.2f:%.2f", capture.mapID, capture.x, capture.y)
    end
    if capture.instanceID then
        return string.format("FV4:%s:%d", capture.kind, capture.instanceID)
    end
    local encoded = capture.name:gsub("([^%w%-_%.~])", function(character)
        return string.format("%%%02X", string.byte(character))
    end)
    return "FV3:" .. capture.kind .. ":" .. encoded
end

local function currentZoneName()
    if type(GetRealZoneText) == "function" then
        local ok, name = pcall(GetRealZoneText)
        if ok and type(name) == "string" and name ~= "" then
            return name:sub(1, 120)
        end
    end
    if type(GetSubZoneText) == "function" then
        local ok, name = pcall(GetSubZoneText)
        if ok and type(name) == "string" and name ~= "" then
            return name:sub(1, 120)
        end
    end
    return ""
end

local function zoneMap(mapID, zone)
    if type(C_Map) ~= "table" or type(C_Map.GetMapInfo) ~= "function" then
        return nil
    end
    local ok, info = pcall(C_Map.GetMapInfo, mapID)
    if not ok or type(info) ~= "table" then
        return nil
    end
    local zoneType = Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    local continentType = Enum and Enum.UIMapType and Enum.UIMapType.Continent or 2
    if info.mapType == zoneType then
        return mapID
    end
    if info.mapType ~= continentType or type(zone) ~= "string" or zone == ""
        or type(C_Map.GetMapChildrenInfo) ~= "function" then
        return nil
    end
    local got, children = pcall(C_Map.GetMapChildrenInfo, mapID, zoneType, false)
    if not got or type(children) ~= "table" then
        return nil
    end
    local found
    for _, child in ipairs(children) do
        if type(child) == "table" and child.mapType == zoneType and child.name == zone and validMapID(child.mapID) then
            if found then
                return nil
            end
            found = child.mapID
        end
    end
    return found
end

local function playerMapLocation(zone)
    if type(C_Map) ~= "table" or type(C_Map.GetBestMapForUnit) ~= "function"
        or type(C_Map.GetPlayerMapPosition) ~= "function" then
        return nil
    end
    local ok, id = pcall(C_Map.GetBestMapForUnit, "player")
    if not ok or not validMapID(id) then
        return nil
    end
    id = zoneMap(id, zone)
    if not id then
        return nil
    end
    local got, position = pcall(C_Map.GetPlayerMapPosition, id, "player")
    if not got or not position then
        return nil
    end
    local haveXY, x, y = pcall(function()
        return position:GetXY()
    end)
    if not haveXY or not finite(x) or not finite(y) then
        return nil
    end
    return ST.CleanVistaCapture({mapID = id, x = x * 100, y = y * 100, zone = zone})
end

function ST.GetVistaCaptureLocation()
    local zone = currentZoneName()
    if type(GetInstanceInfo) == "function" then
        local ok, instance, instanceType, _, _, _, _, _, instanceID = pcall(GetInstanceInfo)
        if ok and (instanceType == "party" or instanceType == "raid") then
            local kind = instanceType == "party" and "DUNGEON" or "RAID"
            if type(instance) == "string" and instance ~= "" then
                instance = instance:gsub("[%c]", ""):sub(1, 120)
            else
                instance = nil
            end
            local capture = ST.CleanVistaCapture({kind = kind, name = instance, instanceID = instanceID, zone = zone})
            if capture then
                return capture
            end
        end
    end
    local capture = playerMapLocation(zone)
    if capture then
        return capture
    end
    return ST.CleanVistaCapture({kind = "UNKNOWN", name = "", zone = zone})
end

local function getHistory()
    if type(SimpleTweaksDB) ~= "table" then
        return nil
    end
    if type(SimpleTweaksDB.vistaHistory) ~= "table" then
        SimpleTweaksDB.vistaHistory = {}
    end
    return SimpleTweaksDB.vistaHistory
end

function ST.AddVistaCapture(capture)
    local history = getHistory()
    capture = ST.CleanVistaCapture(capture)
    if not history or not capture then
        return false
    end
    table.insert(history, 1, capture)
    while #history > 5 do
        table.remove(history)
    end
    ST.RefreshVistaHistory()
    return true
end

local function locationLabel(capture)
    local name = capture.name and capture.name ~= "" and capture.name
        or (capture.zone ~= "" and capture.zone or L("vistas.unknownLocation"))
    if capture.x and capture.y then
        name = string.format("%s  |  %.2f, %.2f", name, capture.x, capture.y)
    end
    if capture.timestamp then
        local ok, timestamp = pcall(date, "%x %H:%M", capture.timestamp)
        if ok and timestamp then
            name = name .. "  |  " .. timestamp
        end
    end
    return name
end

local function setHistoryPosition(x, y)
    historyWindow:ClearAllPoints()
    historyWindow:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
    historyPositionInitialized = true
end

local function createWindow(title, width, height)
    local template = BackdropTemplateMixin and "BackdropTemplate" or nil
    local frame = CreateFrame("Frame", nil, UIParent, template)
    if ST.UI and ST.UI.RegisterEscapeClose then
        ST.UI.RegisterEscapeClose(frame)
    end
    frame:SetSize(width, height)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("FULLSCREEN")
    frame:HookScript("OnShow", frame.Raise)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = false,
        edgeSize = 32,
        insets = {left = 8, right = 8, top = 8, bottom = 8},
    })
    frame:SetBackdropColor(0.06, 0.045, 0.03, 1)
    frame:SetBackdropBorderColor(0.78, 0.61, 0.38, 1)
    local heading = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    heading:SetPoint("TOP", 0, -14)
    heading:SetText(title)
    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
    close:SetScript("OnClick", function()
        frame:Hide()
    end)
    return frame, heading
end

function ST.RefreshVistaHistory()
    if not historyRows then
        return
    end
    local history = getHistory() or {}
    local hasCaptures = false
    for index, row in ipairs(historyRows) do
        local capture = history[index]
        if capture then
            hasCaptures = true
            row:SetText(locationLabel(capture))
            row:Show()
        else
            row:Hide()
        end
    end
    if historyEmptyLabel then
        if hasCaptures then
            historyEmptyLabel:Hide()
        else
            historyEmptyLabel:Show()
        end
    end
end

function ST.RefreshVistaLocale()
    if not vistaUIInitialized then return end
    historyEmptyLabel:SetText(L("vistas.empty"))
    historyInstruction:SetText(L("vistas.historyCopy"))
    copyHeading:SetText(L("vistas.copyTitle"))
    copyInstruction:SetText(L("vistas.copy"))
    ST.RefreshVistaHistory()
end

function ST.OpenVistaHistory(settingsWindow)
    if not vistaUIInitialized then
        initializeVistaUI()
    end
    ST.RefreshVistaHistory()
    historyEdit:SetText("")
    if not historyPositionInitialized and settingsWindow then
        local right, bottom = settingsWindow:GetRight(), settingsWindow:GetBottom()
        if right and bottom then
            setHistoryPosition(right - UIParent:GetLeft() + 8, bottom - UIParent:GetBottom())
        end
    end
    historyWindow:Show()
end

function ST.ShowVistaCaptureCode(capture)
    if not vistaUIInitialized then
        initializeVistaUI()
    end
    local code = ST.EncodeVistaCapture(capture)
    if not code then
        return
    end
    copyRequestId = copyRequestId + 1
    copyCode = code
    copyEdit:SetText(code)
    copyWindow:Show()
    copyEdit:SetFocus()
    copyEdit:HighlightText()
end

function ST.HideVistaCaptureCode()
    if copyWindow then
        copyWindow:Hide()
    end
end

local function showHistoryCode(index)
    local history = getHistory() or {}
    local capture = history[index]
    local code = capture and ST.EncodeVistaCapture(capture)
    if not code then
        return
    end
    historyEdit:SetText(code)
    historyEdit:SetFocus()
    historyEdit:HighlightText()
end

initializeVistaUI = function()
    if vistaUIInitialized then
        return
    end
    historyWindow = createWindow("Forever Vistas", 520, 312)
    historyWindow:SetClampedToScreen(true)
    local savedHistoryPosition = SimpleTweaksDB and SimpleTweaksDB.vistaHistoryPosition
    if type(savedHistoryPosition) == "table" and finite(savedHistoryPosition.x) and finite(savedHistoryPosition.y) then
        setHistoryPosition(savedHistoryPosition.x, savedHistoryPosition.y)
    end
    historyWindow:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local left, bottom = self:GetLeft(), self:GetBottom()
        if left and bottom and SimpleTweaksDB then
            SimpleTweaksDB.vistaHistoryPosition = { x = left - UIParent:GetLeft(), y = bottom - UIParent:GetBottom() }
            historyPositionInitialized = true
        end
    end)
    historyRows = {}
    for index = 1, 5 do
        local rowIndex = index
        local row = CreateFrame("Button", nil, historyWindow, "UIPanelButtonTemplate")
        row:SetSize(476, 24)
        row:SetPoint("TOPLEFT", 20, -38 - (index - 1) * 27)
        row:SetScript("OnClick", function()
            showHistoryCode(rowIndex)
        end)
        historyRows[index] = row
    end
    historyEmptyLabel = historyWindow:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    historyEmptyLabel:SetPoint("CENTER", 0, 14)
    historyInstruction = historyWindow:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    historyInstruction:SetPoint("BOTTOMLEFT", 20, 44)
    historyEdit = CreateFrame("EditBox", nil, historyWindow, "InputBoxTemplate")
    historyEdit:SetHeight(24)
    historyEdit:SetPoint("BOTTOMLEFT", 20, 16)
    historyEdit:SetPoint("BOTTOMRIGHT", -20, 16)
    historyEdit:SetAutoFocus(false)
    historyEdit:SetScript("OnEscapePressed", historyEdit.ClearFocus)
    historyWindow:Hide()

    copyWindow, copyHeading = createWindow(L("vistas.copyTitle"), 410, 112)
    copyInstruction = copyWindow:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    copyInstruction:SetPoint("TOPLEFT", 20, -37)
    copyEdit = CreateFrame("EditBox", nil, copyWindow, "InputBoxTemplate")
    copyEdit:SetSize(370, 24)
    copyEdit:SetPoint("BOTTOMLEFT", 20, 17)
    copyEdit:SetAutoFocus(false)
    copyEdit:SetScript("OnEscapePressed", function()
        copyWindow:Hide()
    end)
    copyEdit:SetScript("OnKeyDown", function(_, key)
        if key ~= "C" or not copyWindow:IsShown() or not copyEdit:HasFocus()
            or not copyCode or copyEdit:GetText() ~= copyCode
            or not IsControlKeyDown() or IsShiftKeyDown() or IsAltKeyDown() then
            return
        end
        copyEdit:HighlightText()
        local requestId = copyRequestId
        -- Das Eingabefeld muss sichtbar bleiben, bis WoW Strg+C verarbeitet hat.
        C_Timer.After(0, function()
            if requestId == copyRequestId and copyWindow:IsShown() then
                copyWindow:Hide()
            end
        end)
    end)
    copyWindow:SetScript("OnHide", function()
        copyRequestId = copyRequestId + 1
        copyCode = nil
        copyEdit:ClearFocus()
    end)
    copyWindow:Hide()
    vistaUIInitialized = true
    ST.RefreshVistaLocale()
end

local function loadVistaHistory()
    local history = getHistory()
    if not history then
        return
    end
    local indexes = {}
    for index in pairs(history) do
        if type(index) == "number" and index >= 1 and index == math.floor(index) then
            indexes[#indexes + 1] = index
        end
    end
    table.sort(indexes)
    local cleaned = {}
    for _, index in ipairs(indexes) do
        local capture = ST.CleanVistaCapture(history[index])
        if capture then
            cleaned[#cleaned + 1] = capture
            if #cleaned == 5 then
                break
            end
        end
    end
    SimpleTweaksDB.vistaHistory = cleaned
    ST.RefreshVistaHistory()
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        loadVistaHistory()
    end
end)
