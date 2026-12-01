-- Beute direkt bei LOOT_READY anfordern und bestätigte Beute kurz anzeigen.
local ST = SimpleTweaks
local frame = CreateFrame("Frame")
local enabled = false
local receiptEnabled = true
local sessionId = 0
local looting = false
local lootHandled = false
local lootFrame
local hookedLootFrame
local savedAlpha
local visibleAlpha = 1
local savedAnimations = {}
local receipt
local receiptItems = {}
local receiptTimer = 0
local receiptEditing = false
local receiptDragging = false
local receiptDefaultStrata
local receiptUntil
local moneySlotRequested = false
local currencySlotRequested = false
local lootMessagePatterns = {}
local RECEIPT_MESSAGE_FORMATS = {
    CHAT_MSG_LOOT = { "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_PUSHED_SELF_MULTIPLE", "LOOT_ITEM_SELF", "LOOT_ITEM_PUSHED_SELF" },
    CHAT_MSG_CURRENCY = { "CURRENCY_GAINED_MULTIPLE", "CURRENCY_GAINED" },
    CHAT_MSG_MONEY = { "YOU_LOOT_MONEY", "LOOT_MONEY_SPLIT" },
}
local MAX_RECEIPT_ITEMS = 30
local MAX_VISIBLE_ROWS = 8
local RECEIPT_DURATION = 4
local RECEIPT_CAPTURE_GRACE = 1.5
local RECEIPT_ROW_HEIGHT = 30
local RECEIPT_ROW_STEP = 34
local RECEIPT_PADDING = 10
-- Die oberen Panel-Atlanten enthalten die Titelleiste. Die gespiegelte Unterkante hat nur den Rahmen.
local RECEIPT_BORDER = {
    TopLeftCorner = { atlas = "UI-Frame-Metal-CornerBottomLeft", cropCorner = true, flipVertical = true },
    TopRightCorner = { atlas = "UI-Frame-Metal-CornerBottomRight", cropCorner = true, flipVertical = true },
    TopEdge = { atlas = "_UI-Frame-Metal-EdgeBottom", flipVertical = true },
    BottomLeftCorner = { atlas = "UI-Frame-Metal-CornerBottomLeft", cropCorner = true },
    BottomRightCorner = { atlas = "UI-Frame-Metal-CornerBottomRight", cropCorner = true },
    BottomEdge = { atlas = "_UI-Frame-Metal-EdgeBottom" },
    LeftEdge = { atlas = "!UI-Frame-Metal-EdgeLeft" },
    RightEdge = { atlas = "!UI-Frame-Metal-EdgeRight" },
}

local function IsEditModeActive()
    local manager = EditModeManagerFrame
    return manager and manager.IsEditModeActive and manager:IsEditModeActive() or false
end

local function ApplyReceiptPosition(panel)
    panel:ClearAllPoints()
    local position = SimpleTweaksDB and SimpleTweaksDB.lootReceiptPosition
    local width, height = UIParent:GetWidth(), UIParent:GetHeight()
    local x = type(position) == "table" and tonumber(position.x)
    local y = type(position) == "table" and tonumber(position.y)
    if not x or not y or width <= 0 or height <= 0 then
        x, y = 0, 190
    else
        x, y = x * width, y * height
    end
    panel:SetPoint("BOTTOM", UIParent, "BOTTOM", x, y)
end

local function SaveReceiptPosition(panel)
    if not SimpleTweaksDB then
        return
    end
    local centerX = panel:GetCenter()
    local bottom = panel:GetBottom()
    local parentWidth, parentHeight = UIParent:GetWidth(), UIParent:GetHeight()
    if not centerX or not bottom or parentWidth <= 0 or parentHeight <= 0 then
        return
    end
    SimpleTweaksDB.lootReceiptPosition = {
        x = (centerX - UIParent:GetCenter()) / parentWidth,
        y = (bottom - UIParent:GetBottom()) / parentHeight,
    }
    if panel.SetUserPlaced then
        panel:SetUserPlaced(false)
    end
    ApplyReceiptPosition(panel)
end

local function StopReceiptDrag()
    if not receiptDragging then
        return
    end
    receipt:StopMovingOrSizing()
    receiptDragging = false
    SaveReceiptPosition(receipt)
end

local function ApplyReceiptBorder(panel)
    if not NineSliceUtil or not C_Texture or not C_Texture.GetAtlasInfo then
        return
    end
    local atlases = {}
    for _, piece in pairs(RECEIPT_BORDER) do
        local atlas = atlases[piece.atlas] or C_Texture.GetAtlasInfo(piece.atlas)
        if not atlas or (piece.cropCorner and not (atlas.file or atlas.filename)) then
            return
        end
        atlases[piece.atlas] = atlas
    end
    local left = atlases[RECEIPT_BORDER.LeftEdge.atlas].width
    local right = atlases[RECEIPT_BORDER.RightEdge.atlas].width
    local edgeHeight = atlases[RECEIPT_BORDER.BottomEdge.atlas].height
    local layout = {}
    for name, piece in pairs(RECEIPT_BORDER) do
        layout[name] = piece
    end
    layout.setupPieceVisualsFunction = function(_, texture, _, style)
        local atlas = atlases[style.atlas]
        if style.cropCorner then
            -- Nur das Ende mit der Ecke behalten. Der Mittelteil kommt aus der Seitenkante.
            local height = math.min(atlas.height, edgeHeight + RECEIPT_PADDING)
            local bottom = atlas.bottomTexCoord
            local top = bottom - (bottom - atlas.topTexCoord) * height / atlas.height
            texture:SetTexture(atlas.file or atlas.filename)
            if style.flipVertical then
                top, bottom = bottom, top
            end
            texture:SetTexCoord(atlas.leftTexCoord, atlas.rightTexCoord, top, bottom)
            texture:SetSize(atlas.width, height)
        else
            texture:SetHorizTile(atlas.tilesHorizontally or false)
            texture:SetVertTile(atlas.tilesVertically or false)
            texture:SetTexCoord(0, 1, style.flipVertical and 1 or 0, style.flipVertical and 0 or 1)
            texture:SetAtlas(style.atlas, true)
        end
    end
    NineSliceUtil.ApplyLayout(panel, layout)

    local background = panel:CreateTexture(nil, "BACKGROUND")
    background:SetPoint("LEFT", panel.LeftEdge, "RIGHT", -2, 0)
    background:SetPoint("RIGHT", panel.RightEdge, "LEFT", 2, 0)
    background:SetPoint("TOP", panel.TopEdge, "BOTTOM", 0, 2)
    background:SetPoint("BOTTOM", panel.BottomEdge, "TOP", 0, -2)
    background:SetColorTexture(0.06, 0.045, 0.03, 0.65)
    return left, right, edgeHeight
end

local function SizeReceipt(panel, rowCount)
    local contentHeight = RECEIPT_ROW_HEIGHT + (rowCount - 1) * RECEIPT_ROW_STEP
    panel:SetHeight(contentHeight + 2 * panel.contentInsetY)
end

local function CreateReceipt()
    local panel = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    local left, right, edgeHeight = ApplyReceiptBorder(panel)
    if not left then
        panel:SetBackdrop({
            bgFile = "Interface/Tooltips/UI-Tooltip-Background",
            edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
            tile = true,
            tileSize = 16,
            edgeSize = 12,
            insets = { left = 4, right = 4, top = 4, bottom = 4 },
        })
        panel:SetBackdropColor(0.06, 0.045, 0.03, 0.65)
        panel:SetBackdropBorderColor(0.78, 0.58, 0.28, 0.95)
        left, right, edgeHeight = 8, 8, 8
    end
    panel:SetWidth(264)
    ApplyReceiptPosition(panel)
    panel:SetClampedToScreen(true)
    panel:EnableMouse(false)
    panel:SetMovable(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", function(self)
        if not receiptEditing or not IsEditModeActive() or (InCombatLockdown and InCombatLockdown()) then
            return
        end
        receiptDragging = true
        self:StartMoving()
    end)
    panel:SetScript("OnDragStop", StopReceiptDrag)
    panel.contentInsetY = edgeHeight + RECEIPT_PADDING
    panel.content = CreateFrame("Frame", nil, panel)
    panel.content:SetPoint("TOPLEFT", panel, "TOPLEFT", left + RECEIPT_PADDING, -panel.contentInsetY)
    panel.content:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -right - RECEIPT_PADDING, panel.contentInsetY)
    panel.rows = {}
    for index = 1, MAX_VISIBLE_ROWS + 1 do
        local row = CreateFrame("Frame", nil, panel.content)
        local offset = -(index - 1) * RECEIPT_ROW_STEP
        row:SetHeight(RECEIPT_ROW_HEIGHT)
        row:SetPoint("TOPLEFT", panel.content, "TOPLEFT", 0, offset)
        row:SetPoint("TOPRIGHT", panel.content, "TOPRIGHT", 0, offset)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(28, 28)
        row.icon:SetPoint("LEFT")
        row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        row.text:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
        row.text:SetPoint("RIGHT", row, "RIGHT")
        row.text:SetJustifyH("LEFT")
        row.text:SetWordWrap(false)
        panel.rows[index] = row
    end
    SizeReceipt(panel, 1)
    receiptDefaultStrata = panel:GetFrameStrata()
    panel:Hide()
    return panel
end

local function UpdateReceipt()
    if receiptEditing then
        return
    end
    if not receiptEnabled or #receiptItems == 0 then
        if receipt then
            receipt:Hide()
        end
        return
    end
    if not receipt then
        receipt = CreateReceipt()
    end
    local count = math.min(#receiptItems, MAX_VISIBLE_ROWS)
    local visibleRows = count + (#receiptItems > MAX_VISIBLE_ROWS and 1 or 0)
    for index = 1, MAX_VISIBLE_ROWS + 1 do
        local row = receipt.rows[index]
        if index <= count then
            local item = receiptItems[index]
            if item.icon then
                row.icon:SetTexture(item.icon)
                row.icon:Show()
            else
                row.icon:Hide()
            end
            local label = item.key:match("^money:") and item.name or ("+" .. item.quantity .. "  " .. item.name)
            row.text:SetText(label)
            row:Show()
        elseif index == MAX_VISIBLE_ROWS + 1 and #receiptItems > MAX_VISIBLE_ROWS then
            row.icon:Hide()
            row.text:SetText("+" .. (#receiptItems - MAX_VISIBLE_ROWS) .. " weitere")
            row:Show()
        else
            row:Hide()
        end
    end
    SizeReceipt(receipt, visibleRows)
    receipt:Show()
end

local function SetReceiptEditMode(editing)
    editing = editing and enabled and receiptEnabled
    if editing == receiptEditing then
        return
    end
    receiptEditing = editing
    if not editing then
        StopReceiptDrag()
        receipt:EnableMouse(false)
        receipt:SetFrameStrata(receiptDefaultStrata)
        UpdateReceipt()
        return
    end
    if not receipt then
        receipt = CreateReceipt()
    end
    receipt:EnableMouse(true)
    receipt:SetFrameStrata("TOOLTIP")
    receipt.rows[1].icon:Hide()
    receipt.rows[1].text:SetText("Ziehen zum Verschieben")
    receipt.rows[1]:Show()
    for index = 2, MAX_VISIBLE_ROWS + 1 do
        receipt.rows[index]:Hide()
    end
    SizeReceipt(receipt, 1)
    receipt:Show()
end

local function AddReceiptItem(itemName, quantity)
    if type(itemName) ~= "string" or itemName == "" then
        return
    end
    quantity = tonumber(quantity) or 1
    local itemKey = itemName:match("|H([^|]+)|h") or itemName
    local displayName = itemName:match("|c%x%x%x%x%x%x%x%x|H.-|h%[.-%]|h|r")
        or itemName:match("%[.-%]")
        or itemName
    itemName = itemName:match("%[(.-)%]") or itemName:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    for _, item in ipairs(receiptItems) do
        if item.key == itemKey then
            item.quantity = item.quantity + quantity
            UpdateReceipt()
            return
        end
    end
    if #receiptItems >= MAX_RECEIPT_ITEMS then
        return
    end
    local icon
    local itemId = tonumber(itemKey:match("^item:(%d+)"))
    local getItemInfoInstant = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    if itemId and type(getItemInfoInstant) == "function" then
        local ok, _, _, _, _, itemIcon = pcall(getItemInfoInstant, itemId)
        if ok then
            icon = itemIcon
        end
    end
    local currencyId = tonumber(itemKey:match("^currency:(%d+)"))
    if currencyId and C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo then
        local ok, info = pcall(C_CurrencyInfo.GetCurrencyInfo, currencyId)
        if ok and info then
            icon = info.iconFileID
        end
    end
    receiptItems[#receiptItems + 1] = {
        key = itemKey,
        name = displayName,
        icon = icon,
        quantity = quantity,
    }
    UpdateReceipt()
end

local function PatternFromFormat(format)
    if type(format) ~= "string" or format == "" then
        return nil
    end
    local pieces = { "^" }
    local index = 1
    local captureIndex = 0
    local itemCapture
    local quantityCapture
    while index <= #format do
        local character = format:sub(index, index)
        if character == "%" then
            local position, placeholder = format:sub(index):match("^%%(%d+)%$([sd])")
            placeholder = placeholder or format:sub(index + 1, index + 1)
            if placeholder == "s" or placeholder == "d" then
                captureIndex = captureIndex + 1
                if placeholder == "s" then
                    pieces[#pieces + 1] = "(.+)"
                    itemCapture = itemCapture or captureIndex
                else
                    pieces[#pieces + 1] = "(%d+)"
                    quantityCapture = quantityCapture or captureIndex
                end
                index = index + (position and #position + 3 or 2)
            else
                pieces[#pieces + 1] = "%%"
                index = index + (placeholder == "%" and 2 or 1)
            end
        else
            if character:find("[%(%)%.%%%+%-%*%?%[%]%^%$]") then
                pieces[#pieces + 1] = "%" .. character
            else
                pieces[#pieces + 1] = character
            end
            index = index + 1
        end
    end
    pieces[#pieces + 1] = "$"
    return table.concat(pieces), itemCapture, quantityCapture
end

local function GetLootMessagePatterns(event)
    if lootMessagePatterns[event] then
        return lootMessagePatterns[event]
    end
    local patterns = {}
    for _, name in ipairs(RECEIPT_MESSAGE_FORMATS[event]) do
        local format = _G[name]
        local pattern, itemCapture, quantityCapture = PatternFromFormat(format)
        if pattern then
            patterns[#patterns + 1] = {
                pattern = pattern,
                itemCapture = itemCapture,
                quantityCapture = quantityCapture,
            }
        end
    end
    lootMessagePatterns[event] = patterns
    return patterns
end

local function ParseReceiptMessage(event, message)
    if type(message) ~= "string" or (issecretvalue and issecretvalue(message)) then
        return
    end
    for _, format in ipairs(GetLootMessagePatterns(event)) do
        local captures = { message:match(format.pattern) }
        local itemName = captures[format.itemCapture]
        if itemName then
            local quantity = captures[format.quantityCapture]
            if quantity then
                return itemName, tonumber(quantity) or 1
            end
            return itemName, 1
        end
    end
end

local function ExtendReceipt()
    receiptTimer = receiptTimer + 1
    local currentTimer = receiptTimer
    C_Timer.After(RECEIPT_DURATION, function()
        if currentTimer == receiptTimer then
            receiptItems = {}
            UpdateReceipt()
        end
    end)
end

local function AddReceiptMoney(message)
    if #receiptItems >= MAX_RECEIPT_ITEMS then
        return
    end
    receiptItems[#receiptItems + 1] = {
        key = "money:" .. tostring(#receiptItems + 1),
        name = message,
        quantity = 1,
    }
    UpdateReceipt()
    ExtendReceipt()
end

local function SetLootWindowHidden(hidden, showForManual)
    if not lootFrame then
        return
    end

    if hidden then
        if savedAlpha == nil then
            savedAlpha = lootFrame:GetAlpha()
            -- Beide Blizzard-Animationen setzen die Deckkraft selbst.
            for _, animationGroup in ipairs({ lootFrame.ShowAnim, lootFrame.HideAnim }) do
                if animationGroup and animationGroup.GetAnimations then
                    for _, animation in ipairs({ animationGroup:GetAnimations() }) do
                        if animation.GetFromAlpha and animation.GetToAlpha then
                            savedAnimations[#savedAnimations + 1] = {
                                animation = animation,
                                from = animation:GetFromAlpha(),
                                to = animation:GetToAlpha(),
                            }
                            if animationGroup == lootFrame.ShowAnim then
                                visibleAlpha = animation:GetFromAlpha()
                            end
                            animation:SetFromAlpha(0)
                            animation:SetToAlpha(0)
                        end
                    end
                end
            end
        end
        lootFrame:SetAlpha(0)
    elseif savedAlpha ~= nil then
        for _, saved in ipairs(savedAnimations) do
            saved.animation:SetFromAlpha(saved.from)
            saved.animation:SetToAlpha(saved.to)
        end
        savedAnimations = {}
        lootFrame:SetAlpha(showForManual and visibleAlpha or savedAlpha)
        savedAlpha = nil
    end
end

local function FinishSession(showLootWindow)
    local wasLooting = looting
    sessionId = sessionId + 1
    looting = false
    if showLootWindow then
        receiptUntil = nil
        SetLootWindowHidden(false, true)
    elseif wasLooting then
        -- Manche Beutemeldungen treffen erst nach LOOT_CLOSED ein.
        receiptUntil = GetTime() + RECEIPT_CAPTURE_GRACE
    end
end

local function BeginSession()
    sessionId = sessionId + 1
    looting = true
    lootFrame = LootFrame
    if lootFrame and lootFrame ~= hookedLootFrame then
        hookedLootFrame = lootFrame
        lootFrame:HookScript("OnHide", function()
            if not looting then
                SetLootWindowHidden(false)
            end
        end)
    end
    SetLootWindowHidden(true)
    local currentSession = sessionId
    C_Timer.After(2, function()
        if looting and sessionId == currentSession then
            FinishSession(true)
        end
    end)
end

local function OnLootReady()
    if not enabled or lootHandled then
        return
    end
    if IsModifiedClick("AUTOLOOTTOGGLE") then
        FinishSession(true)
        lootHandled = true
        return
    end

    local ok, slotCount = pcall(GetNumLootItems)
    if not ok or type(slotCount) ~= "number" or slotCount < 1 then
        receiptUntil = nil
        SetLootWindowHidden(false, true)
        return
    end

    BeginSession()
    receiptUntil = math.huge
    moneySlotRequested = false
    currencySlotRequested = false
    lootHandled = true
    -- Auch bei aktivem WoW-Autoloot sofort anfordern, bevor der Client regulär plündert.
    local attempted = false
    for slot = slotCount, 1, -1 do
        local slotOk, slotType, locked = pcall(function()
            local _, _, _, _, _, isLocked = GetLootSlotInfo(slot)
            return GetLootSlotType(slot), isLocked
        end)
        if not slotOk then
            FinishSession(true)
            return
        end
        if not locked and slotType ~= Enum.LootSlotType.None then
            if slotType == Enum.LootSlotType.Money then
                moneySlotRequested = true
            elseif slotType == Enum.LootSlotType.Currency then
                currencySlotRequested = true
            end
            local lootOk = pcall(LootSlot, slot)
            if not lootOk then
                FinishSession(true)
                return
            end
            attempted = true
            if not looting then
                return
            end
        end
    end

    if not attempted then
        FinishSession(true)
    end
end

frame:SetScript("OnEvent", function(_, event, ...)
    if event == "LOOT_READY" then
        OnLootReady()
    elseif event == "LOOT_CLOSED" then
        FinishSession(false)
        lootHandled = false
        if savedAlpha ~= nil then
            -- Normalerweise räumt OnHide auf. Das Fenster kann bereits geschlossen sein.
            local closedSession = sessionId
            C_Timer.After(0.2, function()
                if not looting and sessionId == closedSession then
                    SetLootWindowHidden(false)
                end
            end)
        end
    elseif event == "LOOT_BIND_CONFIRM" then
        if looting then
            FinishSession(true)
        end
    elseif event == "UI_ERROR_MESSAGE" then
        local _, errorMessage = ...
        if looting and errorMessage == ERR_INV_FULL then
            FinishSession(true)
        end
    elseif receiptEnabled and receiptUntil and GetTime() <= receiptUntil then
        if event == "CHAT_MSG_LOOT" or (event == "CHAT_MSG_CURRENCY" and currencySlotRequested) then
            local itemName, quantity = ParseReceiptMessage(event, ...)
            if itemName then
                AddReceiptItem(itemName, quantity)
                ExtendReceipt()
            end
        elseif event == "CHAT_MSG_MONEY" and moneySlotRequested then
            local moneyMessage = ParseReceiptMessage(event, ...)
            if moneyMessage then
                AddReceiptMoney(moneyMessage)
            end
        end
    end
end)

local function RegisterLootEvents(shouldRegister)
    local events = {
        "LOOT_READY", "LOOT_CLOSED", "LOOT_BIND_CONFIRM", "UI_ERROR_MESSAGE",
        "CHAT_MSG_LOOT", "CHAT_MSG_CURRENCY", "CHAT_MSG_MONEY",
    }
    for _, event in ipairs(events) do
        if shouldRegister then
            frame:RegisterEvent(event)
        else
            frame:UnregisterEvent(event)
        end
    end
end

function ST.SetInstantLootEnabled(shouldEnable)
    enabled = shouldEnable and true or false
    if enabled then
        RegisterLootEvents(true)
        SetReceiptEditMode(IsEditModeActive())
    else
        lootHandled = false
        receiptTimer = receiptTimer + 1
        receiptItems = {}
        SetReceiptEditMode(false)
        UpdateReceipt()
        FinishSession(true)
        RegisterLootEvents(false)
    end
end

function ST.SetLootReceiptEnabled(shouldEnable)
    receiptEnabled = shouldEnable and true or false
    if not receiptEnabled then
        receiptTimer = receiptTimer + 1
        receiptItems = {}
        SetReceiptEditMode(false)
    else
        SetReceiptEditMode(IsEditModeActive())
    end
    UpdateReceipt()
end

if EventRegistry and EventRegistry.RegisterCallback then
    EventRegistry:RegisterCallback("EditMode.Enter", function()
        SetReceiptEditMode(true)
    end, frame)
    EventRegistry:RegisterCallback("EditMode.Exit", function()
        SetReceiptEditMode(false)
    end, frame)
end
