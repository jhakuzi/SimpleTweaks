local ST = SimpleTweaks

local DEFAULT_LOCALE = ST.DEFAULTS.uiLanguage
local ENGLISH_LOCALE = "enUS"
local locale = DEFAULT_LOCALE
local strings = {
    settings = { "Einstellungen", "Settings" },
    optionChanged = { "Einstellung geändert.", "Setting changed." },
    language = { "Sprache", "Language" },
    search = { "Suchen", "Search" },
    searchPlaceholder = { "Alle Tweaks durchsuchen", "Search all tweaks" },
    searchResults = { "Suchergebnisse", "Search results" },
    searchEmpty = { "Keine passenden Tweaks. Versuche einen anderen Suchbegriff.", "No matching tweaks. Try another search term." },
    categoryEmpty = { "In dieser Kategorie gibt es keine Tweaks.", "There are no tweaks in this category." },
    back = { "Zurück", "Back" },

    ["page.screenshot"] = { "Screenshots und Forever Vistas", "Screenshots and Forever Vistas" },
    ["section.preview"] = { "Live-Vorschau", "Live preview" },
    ["section.circle"] = { "Kreisanzeige", "Circle display" },
    ["section.colors"] = { "Farben und Deckkraft", "Colors and opacity" },
    ["section.line"] = { "Radiuslinie", "Radius line" },
    ["section.position"] = { "Position", "Position" },
    ["section.minimap"] = { "Minimap-Projektion", "Minimap projection" },
    ["section.loot"] = { "Beuteanzeige", "Loot display" },
    ["section.binding"] = { "Tastenbelegung", "Key binding" },
    ["section.quality"] = { "Bildqualität", "Image quality" },
    ["section.vistas"] = { "Forever Vistas", "Forever Vistas" },

    ["control.size"] = { "Größe", "Size" },
    ["control.direction"] = { "Füllrichtung", "Fill direction" },
    ["control.draining"] = { "Abnehmend", "Draining" },
    ["control.filling"] = { "Zunehmend", "Filling" },
    ["control.spark"] = { "Funke", "Spark" },
    ["control.fillColor"] = { "Füllfarbe und Deckkraft", "Fill color and opacity" },
    ["control.borderColor"] = { "Randfarbe und Deckkraft", "Border color and opacity" },
    ["control.backgroundColor"] = { "Hintergrundfarbe und Deckkraft", "Background color and opacity" },
    ["control.borderThickness"] = { "Randdicke", "Border thickness" },
    ["control.lineOpacity"] = { "Deckkraft der Linie", "Line opacity" },
    ["control.lineThickness"] = { "Liniendicke", "Line thickness" },
    ["control.playerAnchor"] = { "Am Levelkreis des Spielerfensters verankern", "Anchor to the player frame's level circle" },
    ["control.rotate"] = { "Karte mit Blickrichtung drehen", "Rotate the map with your facing" },
    ["control.questAreas"] = { "Blaue Questbereiche anzeigen", "Show blue quest areas" },
    ["control.small"] = { "Klein", "Small" },
    ["control.medium"] = { "Mittel", "Medium" },
    ["control.large"] = { "Groß", "Large" },
    ["control.lootReceipt"] = { "Lootfenster anzeigen", "Show loot receipt" },
    ["control.capture"] = { "Forever Vistas Capture aktivieren", "Enable Forever Vistas Capture" },
    ["control.history"] = { "Letzte 5 Vistas öffnen", "Open last 5 Vistas" },
    ["control.optimize"] = { "Screenshot-Qualität optimieren", "Optimize screenshot quality" },
    ["control.revert"] = { "Originale Einstellungen wiederherstellen", "Restore original settings" },
    ["control.binding"] = { "Tastenkürzel: %s", "Shortcut: %s" },
    ["binding.unbound"] = { "Nicht belegt", "Unbound" },
    ["binding.conflict"] = { "Taste bereits belegt. Andere Taste wählen oder Esc drücken.", "Key already in use. Choose another key or press Esc." },
    ["binding.saveFailed"] = { "Speichern fehlgeschlagen. Andere Taste wählen oder Esc drücken.", "Could not save. Choose another key or press Esc." },
    ["binding.restoreFailed"] = { "Wiederherstellen fehlgeschlagen. WoW-Tastenbelegung prüfen.", "Could not restore the shortcut. Check the WoW key bindings." },
    ["binding.combat"] = { "Tastenkürzel nach dem Kampf ändern", "Change the shortcut after combat" },
    ["binding.listening"] = { "Taste drücken oder mit Esc abbrechen", "Press a key or Esc to cancel" },

    ["category.all"] = { "Alle Tweaks", "All tweaks" },
    ["category.interface"] = { "Oberfläche", "Interface" },
    ["category.combat"] = { "Kampf", "Combat" },
    ["category.world"] = { "Welt & Komfort", "World & convenience" },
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

    ["description.disableMapFade"] = { "Die geöffnete Weltkarte bleibt auch beim Laufen sichtbar.", "Keep the open world map visible while you run." },
    ["description.hideMacroNames"] = { "Entfernt die Schrift auf Makrosymbolen der Blizzard-Leisten.", "Remove the text on macro icons in Blizzard action bars." },
    ["description.hunterRangeIndicator"] = { "Ein Farbpunkt am aktuellen Feindziel zeigt die Schussreichweite.", "A colored dot on your enemy target shows whether it is in range." },
    ["description.hideStanceBar"] = { "Verbirgt Blizzards Leiste für Haltungen und Gestalten.", "Hide Blizzard's stance and shapeshift bar." },
    ["description.npcNameOnly"] = { "Verbirgt Lebensbalken und Stufe bei freundlichen NSCs.", "Hide the health bar and level on friendly NPC nameplates." },
    ["description.showFps"] = { "Blendet Blizzards Bildratenzähler dauerhaft ein.", "Keep Blizzard's frame rate counter visible." },
    ["description.comboPoints"] = { "Zeigt deine Combopunkte als rote Kreise unter feindlichen Namensplaketten.", "Show your combo points as red circles below enemy nameplates." },
    ["description.swingTimer"] = { "Zeigt die Zeit bis zum nächsten automatischen Angriff.", "See the time until your next auto attack." },
    ["description.fiveSec"] = { "Zählt nach Manaverbrauch bis zur nächsten Geistregeneration.", "Count down to Spirit-based mana regeneration after spending mana." },
    ["description.farmHud"] = { "Ein Minimap-Knopf schaltet die Projektion in der Bildschirmmitte um.", "A minimap button toggles the projection at the center of the screen." },
    ["description.instantLoot"] = { "Sammelt verfügbare Beute ein, sobald WoW sie meldet.", "Collect available loot as soon as WoW reports it." },
    ["description.hideInterfaceScreenshot"] = { "Verbirgt die Oberfläche bei Aufnahmen mit der SimpleTweaks-Taste.", "Hide the interface when using the SimpleTweaks screenshot binding." },
    ["description.suppressAddonToasts"] = { "Blendet beim Einloggen oder Neuladen Chatmeldungen anderer Addons aus.", "Hide chat messages from other addons during login or reload." },
    ["description.questTrackerOutline"] = { "Umrandet Schrift im Questverfolger für bessere Lesbarkeit.", "Add a dark outline to text in the quest tracker." },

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
    local selected = requested == ENGLISH_LOCALE and ENGLISH_LOCALE or DEFAULT_LOCALE
    if SimpleTweaksDB then
        SimpleTweaksDB.uiLanguage = selected
    end
    if selected ~= locale then
        locale = selected
        if ST.RefreshOptionsLocale then ST.RefreshOptionsLocale() end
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
