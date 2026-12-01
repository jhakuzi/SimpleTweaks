local ST = SimpleTweaks

local function Tweak(key, category, page, legacyColumn)
    return {
        key = key,
        category = category,
        label = "tweak." .. key,
        page = page,
        legacyColumn = legacyColumn,
    }
end

ST.TweakRegistry = {
    categories = {
        { id = "interface", label = "category.interface" },
        { id = "combat", label = "category.combat" },
        { id = "world", label = "category.world" },
        { id = "screenshot", label = "category.screenshot" },
    },
    entries = {
        Tweak("disableMapFade", "world"),
        Tweak("hideMacroNames", "interface"),
        Tweak("hunterRangeIndicator", "combat"),
        Tweak("hideStanceBar", "interface"),
        Tweak("npcNameOnly", "interface"),
        Tweak("showFps", "interface"),
        Tweak("comboPoints", "combat"),
        Tweak("swingTimer", "combat", "swing"),
        Tweak("fiveSec", "combat", "fiveSec"),
        Tweak("farmHud", "world", "farmHud"),
        Tweak("instantLoot", "world", "loot"),
        Tweak("hideInterfaceScreenshot", "screenshot", "screenshot"),
        Tweak("suppressAddonToasts", "interface"),
        Tweak("questTrackerOutline", "interface", nil, 2),
    },
}
