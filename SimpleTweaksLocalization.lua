local ST = SimpleTweaks

local DEFAULT_LOCALE = "deDE"
local ENGLISH_LOCALE = "enUS"
local locale = DEFAULT_LOCALE
local strings = {
    settings = { "Einstellungen", "Settings" },
    optionChanged = { "Einstellung geändert.", "Setting changed." },

    ["category.interface"] = { "Oberfläche", "Interface" },
    ["category.combat"] = { "Kampf", "Combat" },
    ["category.world"] = { "Welt und Beute", "World and loot" },
    ["category.screenshot"] = { "Screenshots", "Screenshots" },

    ["tweak.disableMapFade"] = { "Karte beim Bewegen nicht ausblenden", "Keep the map visible while moving" },
    ["tweak.hideMacroNames"] = { "Makronamen auf Aktionsleisten ausblenden", "Hide macro names on action bars" },
    ["tweak.hunterRangeIndicator"] = { "Jäger Reichweitenindikator", "Hunter range indicator" },
    ["tweak.hideStanceBar"] = { "Haltungsanzeige ausblenden", "Hide stance bar" },
    ["tweak.npcNameOnly"] = { "Bei freundlichen NSCs nur Namen anzeigen", "Show only names for friendly NPCs" },
    ["tweak.showFps"] = { "FPS-Anzeige unten rechts", "Show FPS in the bottom right" },
    ["tweak.comboPoints"] = { "Combo-Punkte unter feindlichen Namensplaketten", "Show combo points below enemy nameplates" },
    ["tweak.swingTimer"] = { "Schwungtimer", "Swing timer" },
    ["tweak.fiveSec"] = { "5-Sekunden-Regel", "Five-second rule" },
    ["tweak.farmHud"] = { "FarmHUD", "FarmHUD" },
    ["tweak.instantLoot"] = { "Sofort plündern", "Instant loot" },
    ["tweak.hideInterfaceScreenshot"] = { "Interface ausblenden bei Screenshot", "Hide the interface for screenshots" },
    ["tweak.suppressAddonToasts"] = { "Addon Toasts unterdrücken", "Suppress addon notifications" },
    ["tweak.questTrackerOutline"] = { "Schwarze Kontur für Questtexte", "Outline quest text in black" },

    ["enabled.disableMapFade"] = { "Karten-Ausblenden deaktiviert.", "Map fading disabled." },
    ["disabled.disableMapFade"] = { "Karten-Ausblenden wiederhergestellt.", "Map fading restored." },
    ["enabled.hideMacroNames"] = { "Makronamen ausgeblendet.", "Macro names hidden." },
    ["disabled.hideMacroNames"] = { "Makronamen wiederhergestellt.", "Macro names restored." },
    ["enabled.hideStanceBar"] = { "Haltungsanzeige ausgeblendet.", "Stance bar hidden." },
    ["disabled.hideStanceBar"] = { "Haltungsanzeige wiederhergestellt.", "Stance bar restored." },
    ["enabled.npcNameOnly"] = { "Freundliche NSCs zeigen nur den Namen.", "Friendly NPCs show only their names." },
    ["disabled.npcNameOnly"] = { "NSC-Namensplaketten wiederhergestellt.", "NPC nameplates restored." },
    ["enabled.showFps"] = { "FPS-Anzeige aktiviert.", "FPS display enabled." },
    ["disabled.showFps"] = { "FPS-Anzeige ausgeblendet.", "FPS display hidden." },
    ["enabled.comboPoints"] = { "Combo-Punkte aktiviert.", "Combo points enabled." },
    ["disabled.comboPoints"] = { "Combo-Punkte ausgeblendet.", "Combo points hidden." },
    ["enabled.hunterRangeIndicator"] = { "Jäger-Reichweitenindikator aktiviert.", "Hunter range indicator enabled." },
    ["disabled.hunterRangeIndicator"] = { "Jäger-Reichweitenindikator deaktiviert.", "Hunter range indicator disabled." },
    ["enabled.farmHud"] = { "FarmHUD-Button eingeblendet.", "FarmHUD button shown." },
    ["disabled.farmHud"] = { "FarmHUD-Button ausgeblendet.", "FarmHUD button hidden." },
    ["enabled.farmHudRotate"] = { "FarmHUD-Kartendrehung aktiviert.", "FarmHUD map rotation enabled." },
    ["disabled.farmHudRotate"] = { "FarmHUD-Kartendrehung deaktiviert.", "FarmHUD map rotation disabled." },
    ["enabled.farmHudQuestBlobs"] = { "FarmHUD folgt bei Questbereichen der WoW-Einstellung.", "FarmHUD uses the WoW setting for quest areas." },
    ["disabled.farmHudQuestBlobs"] = { "Questbereiche während der Projektion ausgeblendet.", "Quest areas hidden while FarmHUD is projected." },
    ["enabled.swingTimer"] = { "Schwungtimer aktiviert.", "Swing timer enabled." },
    ["disabled.swingTimer"] = { "Schwungtimer deaktiviert.", "Swing timer disabled." },
    ["enabled.fiveSec"] = { "5-Sekunden-Regel aktiviert.", "Five-second rule enabled." },
    ["disabled.fiveSec"] = { "5-Sekunden-Regel ausgeblendet.", "Five-second rule display hidden." },
    ["enabled.hideInterfaceScreenshot"] = { "Screenshot ohne Interface aktiviert.", "Interface-free screenshots enabled." },
    ["disabled.hideInterfaceScreenshot"] = { "Screenshot ohne Interface deaktiviert.", "Interface-free screenshots disabled." },
    ["enabled.fvCaptureEnabled"] = { "FV Capture aktiviert.", "FV Capture enabled." },
    ["disabled.fvCaptureEnabled"] = { "FV Capture deaktiviert.", "FV Capture disabled." },
    ["enabled.instantLoot"] = { "Sofortiges Plündern aktiviert.", "Instant loot enabled." },
    ["disabled.instantLoot"] = { "Sofortiges Plündern deaktiviert.", "Instant loot disabled." },
    ["enabled.questTrackerOutline"] = { "Kontur für Questtexte aktiviert.", "Quest text outline enabled." },
    ["disabled.questTrackerOutline"] = { "Kontur für Questtexte deaktiviert.", "Quest text outline disabled." },
    ["enabled.suppressAddonToasts"] = {
        "Addon-Meldungen werden beim nächsten Einloggen oder Neuladen unterdrückt.",
        "Addon notifications will be suppressed next time you log in or reload.",
    },
    ["disabled.suppressAddonToasts"] = { "Addon-Meldungen beim Einloggen werden angezeigt.", "Addon notifications will be shown on login." },
}

function ST.SetUILocale(requested)
    if requested == ENGLISH_LOCALE then
        locale = ENGLISH_LOCALE
    else
        locale = DEFAULT_LOCALE
    end
    return locale
end

function ST.GetUILocale()
    return locale
end

function ST.GetUIString(key, fallback)
    local entry = strings[key]
    if entry then
        return (locale == ENGLISH_LOCALE and entry[2]) or entry[1]
    end
    return fallback or key
end
