local created = {}
local widgetMethods = {}

function widgetMethods:SetText(text) self.text = text end
function widgetMethods:Show()
    self.shown = true
    if self.SetAlpha then
        self:SetAlpha(1)
    end
end
function widgetMethods:Hide() self.shown = false end
function widgetMethods:IsShown() return self.shown and true or false end
function widgetMethods:SetAlpha(alpha) self.alpha = alpha end
function widgetMethods:GetAlpha() return self.alpha end
function widgetMethods:SetScript(name, fn) self.scripts[name] = fn end
function widgetMethods:HookScript(name, fn)
    local previous = self.scripts[name]
    self.scripts[name] = function(...)
        if previous then previous(...) end
        return fn(...)
    end
end
function widgetMethods:CreateFontString() return NewWidget() end
function widgetMethods:CreateTexture() return NewWidget() end
function widgetMethods:GetWidth() return 1000 end
function widgetMethods:GetHeight() return 1000 end
function widgetMethods:GetCenter() return 500 end
function widgetMethods:GetBottom() return 0 end
function widgetMethods:GetFrameStrata() return "MEDIUM" end
function widgetMethods:IsMouseEnabled() return self.mouseEnabled and true or false end
function widgetMethods:IsMouseWheelEnabled() return self.mouseWheelEnabled and true or false end
function widgetMethods:EnableMouse(enabled) self.mouseEnabled = enabled and true or false end
function widgetMethods:EnableMouseWheel(enabled) self.mouseWheelEnabled = enabled and true or false end

local noop = function() end
local noopMethods = {
    ClearAllPoints = true, RegisterEvent = true, RegisterForDrag = true, SetBackdrop = true,
    SetBackdropBorderColor = true, SetBackdropColor = true, SetClampedToScreen = true,
    SetFrameStrata = true, SetHeight = true, SetJustifyH = true, SetMovable = true,
    SetPoint = true, SetSize = true, SetTexCoord = true, SetTexture = true, SetWidth = true,
    SetWordWrap = true, UnregisterEvent = true,
}

function NewWidget()
    local widget = {
        scripts = {},
        shown = false,
        alpha = 1,
        mouseEnabled = true,
        mouseWheelEnabled = true,
    }
    return setmetatable(widget, {
        __index = function(_, key)
            if widgetMethods[key] then
                return widgetMethods[key]
            end
            if noopMethods[key] then
                return noop
            end
        end,
    })
end

function CreateFrame()
    local widget = NewWidget()
    created[#created + 1] = widget
    return widget
end

function hooksecurefunc(target, method, callback)
    local original = target[method]
    target[method] = function(self, ...)
        if original then
            original(self, ...)
        end
        return callback(self, ...)
    end
end

local timers = {}
C_Timer = {
    After = function(delay, fn)
        timers[#timers + 1] = { delay = delay, fn = fn }
    end,
}
function GetTime() return 1000 end

UIParent = NewWidget()
EventRegistry = { RegisterCallback = function() end }
Enum = { LootSlotType = { None = 0, Item = 1, Money = 2, Currency = 3 } }
ERR_INV_FULL = "INVENTAR VOLL"
GOLD_AMOUNT = "%d Gold"
SILVER_AMOUNT = "%d Silber"
COPPER_AMOUNT = "%d Kupfer"
GOLD_AMOUNT_SYMBOL = "g"
SILVER_AMOUNT_SYMBOL = "s"
COPPER_AMOUNT_SYMBOL = "k"
YOU_LOOT_MONEY = "Ihr plündert %s."
LOOT_MONEY_SPLIT = "Euer Anteil an der Beute ist %s."
LOOT_ITEM_SELF = "Ihr erhaltet Beute: %s."
LOOT_ITEM_SELF_MULTIPLE = "Ihr erhaltet Beute: %sx%d."
LOOT_ITEM_PUSHED_SELF = "Ihr erhaltet einen Gegenstand: %s."
LOOT_ITEM_PUSHED_SELF_MULTIPLE = "Ihr erhaltet Gegenstände: %sx%d."

local autoloot = false
function IsModifiedClick(name) return name == "AUTOLOOTTOGGLE" and autoloot end

local slots = { { kind = "money" } }
function GetNumLootItems() return #slots end
function GetLootSlotType(slot)
    if slots[slot].kind == "money" then return Enum.LootSlotType.Money end
    if slots[slot].kind == "item" then return Enum.LootSlotType.Item end
    return Enum.LootSlotType.None
end
function GetLootSlotInfo() return nil, nil, nil, nil, nil, false end
function LootSlot() end

local showAnim = {
    played = 0,
    anim = {
        from = 0,
        to = 1,
        GetFromAlpha = function(self) return self.from end,
        GetToAlpha = function(self) return self.to end,
        SetFromAlpha = function(self, value) self.from = value end,
        SetToAlpha = function(self, value) self.to = value end,
    },
}
function showAnim:GetAnimations() return self.anim end
function showAnim:Stop() self.stopped = true end
function showAnim:Play()
    self.played = self.played + 1
    self.stopped = false
    LootFrame:SetAlpha(1)
end

local slotButton = NewWidget()
LootFrame = NewWidget()
LootFrame.ShowAnim = showAnim
function LootFrame:GetChildren() return slotButton end

SimpleTweaks = { GetUIString = function(key) return key end }

assert(loadfile("SimpleTweaksLoot.lua"))()
local eventFrame = created[1]
local function Fire(event, ...)
    eventFrame.scripts.OnEvent(eventFrame, event, ...)
end

local function Receipt()
    for index = 1, #created do
        if created[index].rows then
            return created[index]
        end
    end
end

local function ShownRows(panel)
    local count = 0
    for index = 1, #panel.rows do
        if panel.rows[index]:IsShown() then
            count = count + 1
        end
    end
    return count
end

local function Link(itemId, uniqueId, name)
    return "|cffffffff|Hitem:" .. itemId .. "::::::::80:" .. uniqueId .. ":::::|h[" .. name .. "]|h|r"
end

SimpleTweaks.SetInstantLootEnabled(true)

-- Interaktionstaste öffnet das Beutefenster erneut, während schon geplündert wird.
LootFrame:SetAlpha(1)
assert(LootFrame:GetAlpha() == 0, "SetAlpha while instant loot stays hidden")
assert(LootFrame.mouseWheelEnabled == false and slotButton.mouseWheelEnabled == false, "mouse wheel must pass through the hidden loot frame")

Fire("LOOT_READY")
LootFrame:Show()
assert(LootFrame:IsShown() and LootFrame:GetAlpha() == 0, "Show during loot stays invisible")
LootFrame.ShowAnim:Play()
assert(LootFrame:GetAlpha() == 0 and LootFrame.ShowAnim.stopped, "replayed show animation stays invisible")
LootFrame.alpha = 1
LootFrame.scripts.OnUpdate(LootFrame)
assert(LootFrame:GetAlpha() == 0, "alpha written by the animation is forced back to 0")

Fire("CHAT_MSG_MONEY", "Ihr plündert 5 Gold.")
Fire("CHAT_MSG_LOOT", "Ihr erhaltet Beute: " .. Link(2589, 0, "Leinenstoff") .. ".")
Fire("LOOT_CLOSED")
LootFrame:SetAlpha(1)
assert(LootFrame:GetAlpha() == 0, "closing one corpse must not reveal the next")

Fire("LOOT_READY")
Fire("CHAT_MSG_MONEY", "Ihr plündert |cffffffff3|r|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t |cffffffff50|r|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t.")
Fire("CHAT_MSG_LOOT", "Ihr erhaltet Beute: " .. Link(2589, 7, "Leinenstoff") .. ".")
Fire("CHAT_MSG_LOOT", "Ihr erhaltet Beute: " .. Link(2592, 1, "Wollstoff") .. ".")

local receipt = Receipt()
assert(ShownRows(receipt) == 3, "same gold and items from two corpses share one row each")
assert(receipt.rows[1].text.text == "8 Gold 50 Silber", receipt.rows[1].text.text)
assert(receipt.rows[2].text.text:match("^2  ") and receipt.rows[2].text.text:find("Leinenstoff", 1, true))
assert(receipt.rows[3].text.text:match("^1  ") and receipt.rows[3].text.text:find("Wollstoff", 1, true))

-- Volle Taschen: das normale Fenster muss bedienbar sein.
Fire("LOOT_CLOSED")
Fire("LOOT_READY")
Fire("UI_ERROR_MESSAGE", 1, ERR_INV_FULL)
assert(LootFrame:GetAlpha() == 1, "bag full shows the Blizzard window")
assert(LootFrame.mouseWheelEnabled == true and slotButton.mouseWheelEnabled == true)
LootFrame:SetAlpha(1)
assert(LootFrame:GetAlpha() == 1, "manual loot window accepts a visible alpha")

Fire("LOOT_CLOSED")
LootFrame.alpha = 1
LootFrame.scripts.OnUpdate(LootFrame)
assert(LootFrame:GetAlpha() == 0, "the next loot is hidden again after the manual window closes")

-- Liegen gebliebene Beute nach dem Sicherheitszeitlimit.
Fire("LOOT_READY")
for index = 1, #timers do
    if timers[index].delay == 2 then
        timers[index].fn()
    end
end
assert(LootFrame:GetAlpha() == 1, "leftover loot shows the Blizzard window")

Fire("LOOT_CLOSED")
autoloot = true
Fire("LOOT_READY")
assert(LootFrame:GetAlpha() == 1, "autoloot modifier keeps WoW's own loot behavior")
autoloot = false
Fire("LOOT_CLOSED")

SimpleTweaks.SetInstantLootEnabled(false)
assert(LootFrame:GetAlpha() == 1 and LootFrame.mouseWheelEnabled == true, "disabling instant loot restores the Blizzard window")
LootFrame:SetAlpha(1)
assert(LootFrame:GetAlpha() == 1, "the alpha hook is gone after disabling")

print("instant loot suppresses the Blizzard window and stacks repeated loot")
