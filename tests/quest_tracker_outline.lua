local frame = {}
function frame:RegisterEvent() end
function frame:SetScript(name, callback) self[name] = callback end
function CreateFrame() return setmetatable({}, { __index = frame }) end

local afterUpdate
function hooksecurefunc(target, method, callback)
    assert(target == ObjectiveTrackerFrame and method == "Update")
    afterUpdate = callback
end

local function fontString(face, size, flags)
    return {
        GetFont = function(self) return self.face, self.size, self.flags end,
        SetFont = function(self, newFace, newSize, newFlags)
            self.face, self.size, self.flags = newFace, newSize, newFlags
        end,
        face = face,
        size = size,
        flags = flags,
    }
end

local title = fontString("Quest.ttf", 14, nil)
local objective = fontString("Quest.ttf", 12, "MONOCHROME")
local unrelated = fontString("Other.ttf", 16, nil)
local block = {
    HeaderText = title,
    used = true,
    usedLines = { { Text = objective, used = true } },
}
QuestObjectiveTracker = {
    usedBlocks = { ObjectiveTrackerQuestPOIBlockTemplate = { [12] = block } },
}
ObjectiveTrackerFrame = { Update = function() end }
SimpleTweaks = { IsEnabled = function(key) return SimpleTweaksDB[key] == true end }
SimpleTweaksDB = { questTrackerOutline = false }

assert(loadfile("SimpleTweaksQuestOutline.lua"))()
assert(afterUpdate, "tracker update hook installed")
SimpleTweaksDB.questTrackerOutline = true
SimpleTweaks.SetQuestTrackerOutline(true)
assert(title.flags == "OUTLINE")
assert(objective.flags == "OUTLINE, MONOCHROME")
assert(unrelated.flags == nil, "unrelated text is untouched")

-- Tracker re-render: keep the original style info, while the hook reapplies outline.
title:SetFont("QuestUpdated.ttf", 15, nil)
objective:SetFont("QuestUpdated.ttf", 13, "MONOCHROME")
afterUpdate()
assert(title.flags == "OUTLINE" and title.size == 15)
assert(objective.flags == "OUTLINE, MONOCHROME" and objective.size == 13)

-- A line removed from the active quest block is restored before the pool reuses it.
block.used = false
afterUpdate()
assert(title.flags == nil and title.face == "QuestUpdated.ttf" and title.size == 15)
assert(objective.flags == "MONOCHROME" and objective.face == "QuestUpdated.ttf" and objective.size == 13)

block.used = true
SimpleTweaks.SetQuestTrackerOutline(true)
block.used = false
SimpleTweaksDB.questTrackerOutline = false
SimpleTweaks.SetQuestTrackerOutline(false)
assert(title.flags == nil and objective.flags == "MONOCHROME")
print("quest tracker outline applies, survives updates, and restores pooled text")
