-- Beute direkt bei LOOT_READY anfordern und bestätigte Beute kurz anzeigen.
local ST = SimpleTweaks
local L = ST.GetUIString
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
local suppressLootFrame = false
local forcingAlpha = false
local savedMouse = {}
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
local RECEIPT_PADDING_X = 18
local RECEIPT_PADDING_Y = 12
local RECEIPT_BACKDROP = {
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
    edgeSize = 18,
    tile = true,
    tileSize = 32,
    insets = { left = 6, right = 6, top = 6, bottom = 6 },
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

local function SizeReceipt(panel, rowCount)
    local contentHeight = RECEIPT_ROW_HEIGHT + (rowCount - 1) * RECEIPT_ROW_STEP
    panel:SetHeight(contentHeight + 2 * RECEIPT_PADDING_Y)
end

local function CreateReceipt()
    local panel = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    panel:SetWidth(264)
    SizeReceipt(panel, 1)
    panel:SetBackdrop(RECEIPT_BACKDROP)
    panel:SetBackdropColor(1, 1, 1, 0.65)
    panel:SetBackdropBorderColor(0.86, 0.72, 0.56, 1)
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
    panel.rows = {}
    for index = 1, MAX_VISIBLE_ROWS + 1 do
        local row = CreateFrame("Frame", nil, panel)
        local offset = -RECEIPT_PADDING_Y - (index - 1) * RECEIPT_ROW_STEP
        row:SetHeight(RECEIPT_ROW_HEIGHT)
        row:SetPoint("TOPLEFT", panel, "TOPLEFT", RECEIPT_PADDING_X, offset)
        row:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -RECEIPT_PADDING_X, offset)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(28, 28)
        row.icon:SetPoint("LEFT", row, "LEFT")
        row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        row.text:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
        row.text:SetPoint("RIGHT", row, "RIGHT")
        row.text:SetJustifyH("LEFT")
        row.text:SetWordWrap(false)
        panel.rows[index] = row
    end
    receiptDefaultStrata = panel:GetFrameStrata()
    panel:Hide()
    return panel
end

local function ReceiptOverflowText()
    return L("loot.more"):format(#receiptItems - MAX_VISIBLE_ROWS)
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
            local label = item.key:match("^money") and item.name or (item.quantity .. "  " .. item.name)
            row.text:SetText(label)
            row:Show()
        elseif index == MAX_VISIBLE_ROWS + 1 and #receiptItems > MAX_VISIBLE_ROWS then
            row.icon:Hide()
            row.text:SetText(ReceiptOverflowText())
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
    receipt.rows[1].text:SetText(L("loot.move"))
    receipt.rows[1]:Show()
    for index = 2, MAX_VISIBLE_ROWS + 1 do
        receipt.rows[index]:Hide()
    end
    SizeReceipt(receipt, 1)
    receipt:Show()
end

function ST.RefreshLootLocale()
    if not receipt or not receipt:IsShown() then return end
    if receiptEditing then
        receipt.rows[1].text:SetText(L("loot.move"))
    elseif #receiptItems > MAX_VISIBLE_ROWS then
        receipt.rows[MAX_VISIBLE_ROWS + 1].text:SetText(ReceiptOverflowText())
    end
end

local function StackKey(linkKey, plainName)
    local itemId = linkKey:match("^item:(%d+)")
    if itemId then
        -- Gleiche Gegenstände stapeln, auch wenn die Beutelinks sich in der eindeutigen ID unterscheiden.
        return "item:" .. itemId .. ":" .. plainName
    end
    local currencyId = linkKey:match("^currency:(%d+)")
    if currencyId then
        return "currency:" .. currencyId
    end
    return linkKey
end

local function AddReceiptItem(itemName, quantity)
    if type(itemName) ~= "string" or itemName == "" then
        return
    end
    quantity = tonumber(quantity) or 1
    local linkKey = itemName:match("|H([^|]+)|h") or itemName
    local displayName = itemName:match("|c%x%x%x%x%x%x%x%x|H.-|h%[.-%]|h|r")
        or itemName:match("%[.-%]")
        or itemName
    local plainName = itemName:match("%[(.-)%]") or itemName:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    local itemKey = StackKey(linkKey, plainName)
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

local COPPER_PER_SILVER = 100
local COPPER_PER_GOLD = 10000

local function StripThousands(text)
    return tonumber((text:gsub("[%s%.,]", "")))
end

local function AmountBeforeIcon(text, iconName)
    local total
    local startAt = 1
    while startAt <= #text do
        local iconStart, iconEnd = text:find("|T[^|]*" .. iconName .. "[^|]*|t", startAt)
        if not iconStart then
            break
        end
        local number = text:sub(1, iconStart - 1):match("(%d[%d%.,]*)%s*|?r?%s*$")
        local amount = number and StripThousands(number)
        if amount then
            total = (total or 0) + amount
        end
        startAt = iconEnd + 1
    end
    return total
end

local function AmountNearLabel(text, label)
    if type(label) ~= "string" or label == "" then
        return nil
    end
    local word = label:match("%%d%s*(.+)") or label:match("(.+)%s*%%d") or label
    word = word:gsub("^%s+", ""):gsub("%s+$", "")
    word = word:match("^|4([^:|;]+)") or word
    word = word:gsub("^%s+", ""):gsub("%s+$", "")
    if word == "" then
        return nil
    end
    local token = word:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
    local amount
    if word:match("^%a$") then
        amount = text:match("(%d[%d%.,]*)%s*" .. token .. "$")
            or text:match("(%d[%d%.,]*)%s*" .. token .. "[^%a]")
    else
        amount = text:match("(%d[%d%.,]*)%s*" .. token)
            or text:match(token .. "%s*(%d[%d%.,]*)")
    end
    return amount and StripThousands(amount)
end

local function MetalAmount(text, iconName, label, symbol)
    return AmountBeforeIcon(text, iconName)
        or AmountNearLabel(text, label)
        or AmountNearLabel(text, symbol)
end

local function MoneyToCopper(text)
    if type(text) ~= "string" or text == "" then
        return nil
    end
    local gold = MetalAmount(text, "UI%-GoldIcon", _G.GOLD_AMOUNT, _G.GOLD_AMOUNT_SYMBOL)
    local silver = MetalAmount(text, "UI%-SilverIcon", _G.SILVER_AMOUNT, _G.SILVER_AMOUNT_SYMBOL)
    local copper = MetalAmount(text, "UI%-CopperIcon", _G.COPPER_AMOUNT, _G.COPPER_AMOUNT_SYMBOL)
    if not gold and not silver and not copper then
        return nil
    end
    return (gold or 0) * COPPER_PER_GOLD + (silver or 0) * COPPER_PER_SILVER + (copper or 0)
end

local function FormatMoney(copper)
    if type(GetMoneyString) == "function" then
        local ok, formatted = pcall(GetMoneyString, copper)
        if ok and type(formatted) == "string" and formatted ~= "" then
            return formatted
        end
    end
    if type(GetCoinTextureString) == "function" then
        local ok, formatted = pcall(GetCoinTextureString, copper)
        if ok and type(formatted) == "string" and formatted ~= "" then
            return formatted
        end
    end
    local function piece(amount, label)
        if amount <= 0 then
            return nil
        end
        if type(label) == "string" and label:find("%d", 1, true) then
            return label:format(amount)
        end
        if type(label) == "string" and label ~= "" then
            return amount .. " " .. label
        end
    end
    local parts = {}
    local gold = piece(math.floor(copper / COPPER_PER_GOLD), _G.GOLD_AMOUNT or "Gold")
    local silver = piece(math.floor(copper / COPPER_PER_SILVER) % 100, _G.SILVER_AMOUNT or "Silver")
    local coins = piece(copper % 100, _G.COPPER_AMOUNT or "Copper")
    if gold then parts[#parts + 1] = gold end
    if silver then parts[#parts + 1] = silver end
    if coins then parts[#parts + 1] = coins end
    if #parts == 0 then
        return "0"
    end
    return table.concat(parts, " ")
end

local function AddMoneyRow(key, name, copper)
    for _, item in ipairs(receiptItems) do
        if item.key == key then
            if copper then
                item.copper = (item.copper or 0) + copper
                item.name = FormatMoney(item.copper)
            else
                item.quantity = item.quantity + 1
            end
            UpdateReceipt()
            ExtendReceipt()
            return
        end
    end
    if #receiptItems >= MAX_RECEIPT_ITEMS then
        return
    end
    receiptItems[#receiptItems + 1] = {
        key = key,
        name = name,
        icon = "Interface\\Icons\\INV_Misc_Coin_01",
        quantity = 1,
        copper = copper,
    }
    UpdateReceipt()
    ExtendReceipt()
end

local function AddReceiptMoney(message)
    local copper = MoneyToCopper(message)
    if copper and copper > 0 then
        AddMoneyRow("money", FormatMoney(copper), copper)
        return
    end
    if type(message) == "string" and message ~= "" then
        AddMoneyRow("money-text:" .. message, message)
    end
end

local function InteractiveFrames(frame)
    local frames = { frame }
    if type(frame.GetChildren) ~= "function" then
        return frames
    end
    local ok, children = pcall(function()
        return { frame:GetChildren() }
    end)
    if not ok or type(children) ~= "table" then
        return frames
    end
    for _, child in ipairs(children) do
        if child and child ~= frame and (type(child) == "table" or type(child) == "userdata") then
            frames[#frames + 1] = child
        end
    end
    return frames
end

local function ReadMouseFlag(target, method)
    if type(target[method]) ~= "function" then
        return nil
    end
    local ok, value = pcall(target[method], target)
    if not ok or value == nil then
        return nil
    end
    return value and true or false
end

local function SilencePointer(frame)
    for _, target in ipairs(InteractiveFrames(frame)) do
        if savedMouse[target] == nil then
            local mouse = ReadMouseFlag(target, "IsMouseEnabled")
            local wheel = ReadMouseFlag(target, "IsMouseWheelEnabled")
            savedMouse[target] = { mouse = mouse, wheel = wheel }
            if mouse ~= nil and target.EnableMouse then
                pcall(target.EnableMouse, target, false)
            end
            if wheel ~= nil and target.EnableMouseWheel then
                pcall(target.EnableMouseWheel, target, false)
            end
        end
    end
end

local function RestorePointer()
    for target, saved in pairs(savedMouse) do
        if saved.mouse ~= nil and target.EnableMouse then
            pcall(target.EnableMouse, target, saved.mouse)
        end
        if saved.wheel ~= nil and target.EnableMouseWheel then
            pcall(target.EnableMouseWheel, target, saved.wheel)
        end
    end
    savedMouse = {}
end

local function RememberAnimation(animation, animationGroup)
    for _, saved in ipairs(savedAnimations) do
        if saved.animation == animation then
            return
        end
    end
    local fromAlpha = animation:GetFromAlpha()
    local toAlpha = animation:GetToAlpha()
    savedAnimations[#savedAnimations + 1] = {
        animation = animation,
        from = fromAlpha,
        to = toAlpha,
    }
    if animationGroup == lootFrame.ShowAnim and type(toAlpha) == "number" and toAlpha > visibleAlpha then
        visibleAlpha = toAlpha
    end
end

local function SilenceAnimations(frame)
    -- ShowAnim setzt die Deckkraft selbst und spielt sie beim erneuten Öffnen wieder hoch.
    for _, animationGroup in ipairs({ frame.ShowAnim, frame.HideAnim }) do
        if animationGroup and animationGroup.GetAnimations then
            for _, animation in ipairs({ animationGroup:GetAnimations() }) do
                if animation.GetFromAlpha and animation.SetFromAlpha and animation.SetToAlpha then
                    RememberAnimation(animation, animationGroup)
                    animation:SetFromAlpha(0)
                    animation:SetToAlpha(0)
                end
            end
            if animationGroup == frame.ShowAnim and animationGroup.Stop then
                animationGroup:Stop()
            end
        end
    end
end

local HookShowAnimation

local function ForceLootFrameHidden(frame)
    if not suppressLootFrame or forcingAlpha then
        return
    end
    frame = frame or lootFrame
    if not frame then
        return
    end
    forcingAlpha = true
    pcall(function()
        lootFrame = frame
        if savedAlpha == nil and frame.GetAlpha then
            local alpha = frame:GetAlpha()
            if type(alpha) == "number" then
                savedAlpha = alpha
            end
        end
        SilenceAnimations(frame)
        SilencePointer(frame)
        HookShowAnimation(frame)
        if frame.SetAlpha then
            frame:SetAlpha(0)
        end
    end)
    forcingAlpha = false
end

local function ReleaseLootFrame(showForManual)
    suppressLootFrame = false
    if lootFrame then
        for _, saved in ipairs(savedAnimations) do
            if saved.animation.SetFromAlpha and saved.animation.SetToAlpha then
                saved.animation:SetFromAlpha(saved.from)
                saved.animation:SetToAlpha(saved.to)
            end
        end
    end
    savedAnimations = {}
    local alpha
    if showForManual then
        if type(savedAlpha) == "number" and savedAlpha > 0 then
            alpha = savedAlpha
        elseif visibleAlpha > 0 then
            alpha = visibleAlpha
        else
            alpha = 1
        end
    else
        alpha = savedAlpha
    end
    savedAlpha = nil
    RestorePointer()
    if alpha ~= nil and lootFrame and lootFrame.SetAlpha then
        forcingAlpha = true
        pcall(lootFrame.SetAlpha, lootFrame, alpha)
        forcingAlpha = false
    end
end

local hookedShowAnim

local function PostHook(target, method, callback)
    if not hooksecurefunc or type(target[method]) ~= "function" then
        return
    end
    pcall(hooksecurefunc, target, method, callback)
end

function HookShowAnimation(frame)
    local showAnim = frame and frame.ShowAnim
    if not showAnim or showAnim == hookedShowAnim then
        return
    end
    if type(showAnim.Play) ~= "function" then
        return
    end
    hookedShowAnim = showAnim
    PostHook(showAnim, "Play", function()
        if suppressLootFrame then
            ForceLootFrameHidden(frame)
        end
    end)
end

local function HookLootFrame(frame)
    if not frame or frame == hookedLootFrame then
        HookShowAnimation(frame)
        return
    end
    hookedLootFrame = frame
    if frame.HookScript then
        frame:HookScript("OnShow", function(self)
            if suppressLootFrame then
                ForceLootFrameHidden(self)
            end
        end)
        frame:HookScript("OnUpdate", function(self)
            if suppressLootFrame and self.GetAlpha and self:GetAlpha() ~= 0 then
                ForceLootFrameHidden(self)
            end
        end)
    end
    PostHook(frame, "SetAlpha", function(self, alpha)
        if forcingAlpha or not suppressLootFrame or alpha == 0 then
            return
        end
        ForceLootFrameHidden(self)
    end)
    PostHook(frame, "Show", function(self)
        if suppressLootFrame then
            ForceLootFrameHidden(self)
        end
    end)
    HookShowAnimation(frame)
end

local function ArmLootSuppression()
    if not enabled then
        return
    end
    suppressLootFrame = true
    lootFrame = lootFrame or LootFrame
    HookLootFrame(lootFrame or LootFrame)
end

local function FinishSession(showLootWindow)
    local wasLooting = looting
    sessionId = sessionId + 1
    looting = false
    if showLootWindow then
        receiptUntil = nil
        ReleaseLootFrame(true)
    else
        if wasLooting then
            -- Manche Beutemeldungen treffen erst nach LOOT_CLOSED ein.
            receiptUntil = GetTime() + RECEIPT_CAPTURE_GRACE
        end
        -- Nicht wieder einblenden: die Interaktionstaste öffnet das Fenster sonst zwischen zwei Leichen.
        ArmLootSuppression()
    end
end

local function BeginSession()
    sessionId = sessionId + 1
    looting = true
    lootFrame = LootFrame
    ArmLootSuppression()
    ForceLootFrameHidden(lootFrame)
    local currentSession = sessionId
    C_Timer.After(2, function()
        if looting and sessionId == currentSession then
            FinishSession(true)
        end
    end)
end

local function OnLootReady()
    if not enabled then
        return
    end
    if lootHandled then
        if suppressLootFrame then
            ForceLootFrameHidden(LootFrame)
        end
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
        ReleaseLootFrame(true)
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
        lootFrame = LootFrame
        ArmLootSuppression()
        if lootFrame and lootFrame.IsShown and lootFrame:IsShown() then
            ForceLootFrameHidden(lootFrame)
        end
        SetReceiptEditMode(IsEditModeActive())
    else
        lootHandled = false
        receiptTimer = receiptTimer + 1
        receiptItems = {}
        SetReceiptEditMode(false)
        UpdateReceipt()
        suppressLootFrame = false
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
