local ST = SimpleTweaks

local function Tweak(key, category, page)
    return {
        key = key,
        category = category,
        label = "tweak." .. key,
        description = "description." .. key,
        page = page,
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
        Tweak("hunterRangeIndicator", "combat", "hunterRange"),
        Tweak("hideStanceBar", "interface"),
        Tweak("npcNameOnly", "interface"),
        Tweak("showFps", "interface"),
        Tweak("comboPoints", "combat"),
        Tweak("swingTimer", "combat", "swing"),
        Tweak("fiveSec", "combat", "fiveSec"),
        Tweak("farmHud", "world", "farmHud"),
        Tweak("instantLoot", "world", "loot"),
        Tweak("emoteWheel", "world", "emoteWheel"),
        Tweak("hideInterfaceScreenshot", "screenshot", "screenshot"),
        Tweak("suppressAddonToasts", "interface"),
        Tweak("questTrackerOutline", "interface"),
    },
}
