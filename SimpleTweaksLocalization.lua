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
    loaded = { "Geladen. /tweaks öffnet die Einstellungen.", "Loaded. Use /tweaks to open settings." },

    ["slash.on"] = { "an", "on" },
    ["slash.off"] = { "aus", "off" },
    ["slash.disableMapFade"] = { "Karte nicht ausblenden: %s. /tweaks karte an|aus", "Keep the map visible: %s. /tweaks map on|off" },
    ["slash.hideMacroNames"] = { "Makronamen ausblenden: %s. /tweaks makros an|aus", "Hide macro names: %s. /tweaks macros on|off" },
    ["slash.swingTimer"] = { "Schwungtimer: %s. /tweaks schwung an|aus", "Swing timer: %s. /tweaks swing on|off" },
    ["slash.hideStanceBar"] = { "Haltungsanzeige ausblenden: %s. /tweaks haltung an|aus", "Hide the stance bar: %s. /tweaks stance on|off" },
    ["slash.npcNameOnly"] = { "Freundliche NSCs nur als Name: %s. /tweaks nsc an|aus", "Show only names for friendly NPCs: %s. /tweaks npc on|off" },
    ["slash.showFps"] = { "FPS-Anzeige: %s. /tweaks fps an|aus", "FPS display: %s. /tweaks fps on|off" },
    ["slash.comboPoints"] = { "Combo-Punkte: %s. /tweaks combo an|aus", "Combo points: %s. /tweaks combo on|off" },
    ["slash.fiveSec"] = { "5-Sekunden-Regel: %s. /tweaks regel an|aus", "Five-second rule: %s. /tweaks fsr on|off" },
    ["slash.emoteWheel"] = { "Emote-Rad: %s. /tweaks emote an|aus", "Emote wheel: %s. /tweaks emote on|off" },
    ["slash.usageKarte"] = { "Verwendung: /tweaks karte an|aus", "Usage: /tweaks karte an|aus" },
    ["slash.usageMakros"] = { "Verwendung: /tweaks makros an|aus", "Usage: /tweaks makros an|aus" },

    ["page.screenshot"] = { "Screenshots und Forever Vistas", "Screenshots and Forever Vistas" },
    ["section.preview"] = { "Live-Vorschau", "Live preview" },
    ["section.circle"] = { "Kreisanzeige", "Circle display" },
    ["section.colors"] = { "Farben und Deckkraft", "Colors and opacity" },
    ["section.line"] = { "Radiuslinie", "Radius line" },
    ["section.position"] = { "Position", "Position" },
    ["section.nameplate"] = { "Namensplakette", "Nameplate" },
    ["section.minimap"] = { "Minimap-Projektion", "Minimap projection" },
    ["section.loot"] = { "Beuteanzeige", "Loot display" },
    ["section.binding"] = { "Tastenbelegung", "Key binding" },
    ["section.quality"] = { "Bildqualität", "Image quality" },
    ["section.vistas"] = { "Forever Vistas", "Forever Vistas" },
    ["section.emoteWheel"] = { "Räder", "Wheels" },
    ["section.emoteLists"] = { "Listen", "Lists" },
    ["section.emoteWheelEdit"] = { "Rad anpassen", "Edit wheel" },
    ["section.emoteListEdit"] = { "Liste anpassen", "Edit list" },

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
    ["control.position"] = { "Position", "Position" },
    ["control.rangeLeftOfHealthBar"] = { "Links vom Lebensbalken", "Left of Health Bar" },
    ["control.rangeAboveName"] = { "Über dem Namen", "Above Name" },
    ["control.rangeTopLeft"] = { "Oben links", "Top Left" },
    ["control.farmHudShowMinimapButton"] = { "Minimap-Knopf anzeigen", "Show Minimap Button" },
    ["control.rotate"] = { "Karte mit Blickrichtung drehen", "Rotate the map with your facing" },
    ["control.questAreas"] = { "Blaue Questbereiche anzeigen", "Show blue quest areas" },
    ["control.small"] = { "Klein", "Small" },
    ["control.medium"] = { "Mittel", "Medium" },
    ["control.large"] = { "Groß", "Large" },
    ["control.lootReceipt"] = { "Lootfenster anzeigen", "Show loot receipt" },
    ["control.emoteWheelStyle"] = { "Stil", "Style" },
    ["control.emoteWheelStyleWheel"] = { "Rad", "Wheel" },
    ["control.emoteWheelStyleList"] = { "Liste", "List" },
    ["control.emoteWheels"] = { "Anzahl Räder", "Number of wheels" },
    ["control.emoteLists"] = { "Anzahl Listen", "Number of lists" },
    ["control.emoteWheel1"] = { "1 Rad", "1 wheel" },
    ["control.emoteWheel2"] = { "2 Räder", "2 wheels" },
    ["control.emoteWheel3"] = { "3 Räder", "3 wheels" },
    ["control.emoteList1"] = { "1 Liste", "1 list" },
    ["control.emoteList2"] = { "2 Listen", "2 lists" },
    ["control.emoteList3"] = { "3 Listen", "3 lists" },
    ["control.emoteWheelReset"] = { "Position zurücksetzen", "Reset position" },
    ["control.emoteWheelNamesOnly"] = { "Nur den Namen anzeigen", "Show only the name" },
    ["control.emoteWheelShowButton"] = { "Klick-Button anzeigen", "Show click button" },
    ["control.emoteWheelEdit"] = { "Dieses Rad", "This wheel" },
    ["control.emoteListEdit"] = { "Diese Liste", "This list" },
    ["control.emoteWheelName"] = { "Name", "Name" },
    ["control.emoteWheelEmote"] = { "Emote", "Emote" },
    ["control.emoteWheelResetLayout"] = { "Rad zurücksetzen", "Reset wheel" },
    ["control.emoteListResetLayout"] = { "Liste zurücksetzen", "Reset list" },
    ["control.capture"] = { "Forever Vistas Capture aktivieren", "Enable Forever Vistas Capture" },
    ["control.optimize"] = { "Screenshot-Qualität optimieren", "Optimize screenshot quality" },
    ["control.revert"] = { "Originale Einstellungen wiederherstellen", "Restore original settings" },
    ["control.binding"] = { "Tastenkürzel: %s", "Shortcut: %s" },
    ["binding.unbound"] = { "Nicht belegt", "Unbound" },
    ["binding.conflict"] = { "Taste bereits belegt. Andere Taste wählen oder Esc drücken.", "Key already in use. Choose another key or press Esc." },
    ["binding.saveFailed"] = { "Speichern fehlgeschlagen. Andere Taste wählen oder Esc drücken.", "Could not save. Choose another key or press Esc." },
    ["binding.restoreFailed"] = { "Wiederherstellen fehlgeschlagen. WoW-Tastenbelegung prüfen.", "Could not restore the shortcut. Check the WoW key bindings." },
    ["binding.combat"] = { "Tastenkürzel nach dem Kampf ändern", "Change the shortcut after combat" },
    ["binding.listening"] = { "Taste drücken oder mit Esc abbrechen", "Press a key or Esc to cancel" },
    ["binding.screenshot"] = { "Screenshot mit SimpleTweaks", "Take screenshot with SimpleTweaks" },
    ["binding.farmHud"] = { "FarmHUD-Projektion umschalten", "Toggle FarmHUD projection" },
    ["binding.emoteWheel"] = { "Emote-Rad halten", "Hold emote wheel" },

    ["farmHud.show"] = { "FarmHUD anzeigen", "Show FarmHUD" },
    ["farmHud.reset"] = { "Minimap zurücksetzen", "Restore the minimap" },
    ["farmHud.drag"] = { "Mit der rechten Maustaste ziehen.", "Right-click and drag to move." },
    ["loot.more"] = { "+%d weitere", "+%d more" },
    ["loot.move"] = { "Ziehen zum Verschieben", "Drag to move" },
    ["vistas.unknownLocation"] = { "Unbekannter Ort", "Unknown location" },
    ["vistas.empty"] = { "Noch keine Vistas aufgenommen.", "No Vistas captured yet." },
    ["vistas.historyCopy"] = { "Aufnahme auswählen und Strg+C drücken:", "Select a capture and press Ctrl+C:" },
    ["vistas.copyTitle"] = { "Vista-Code kopieren", "Copy Vista code" },
    ["vistas.copy"] = { "Strg+C drücken, um den Code zu kopieren:", "Press Ctrl+C to copy the code:" },

    ["screenshot.unavailable"] = { "Screenshot-Einstellungen sind nicht verfügbar.", "Screenshot settings are unavailable." },
    ["screenshot.invalidBackup"] = { "Die gespeicherten Screenshot-Einstellungen sind ungültig.", "The saved screenshot settings are invalid." },
    ["screenshot.readFailed"] = { "Screenshot-Format und Qualität konnten nicht gelesen werden.", "Could not read the screenshot format and quality." },
    ["screenshot.optimized"] = { "Screenshot-Qualität auf JPEG mit Qualität 10 optimiert.", "Screenshot format set to JPEG at quality 10." },
    ["screenshot.optimizeReverted"] = {
        "Screenshot-Qualität konnte nicht geändert werden. Die vorherigen Einstellungen wurden wiederhergestellt.",
        "Could not change screenshot quality. Restored the previous settings.",
    },
    ["screenshot.optimizePartial"] = {
        "Die Änderung war unvollständig. Die ursprünglichen Werte können über Einstellungen wiederhergestellt werden.",
        "The change was incomplete. You can restore the original values in settings.",
    },
    ["screenshot.noBackup"] = { "Es sind keine ursprünglichen Screenshot-Einstellungen gespeichert.", "There are no original screenshot settings to restore." },
    ["screenshot.restoreReadFailed"] = {
        "Screenshot-Einstellungen konnten nicht gelesen werden. Die gespeicherten Werte bleiben erhalten.",
        "Could not read the screenshot settings. The saved values are still available.",
    },
    ["screenshot.restored"] = { "Screenshot-Format und Qualität wurden wiederhergestellt.", "Restored the original screenshot format and quality." },
    ["screenshot.restoreReverted"] = {
        "Die ursprünglichen Screenshot-Einstellungen konnten nicht wiederhergestellt werden. Die aktuellen Werte wurden zurückgesetzt.",
        "Could not restore the original screenshot settings. Reset to the previous values.",
    },
    ["screenshot.restorePartial"] = {
        "Die Wiederherstellung war unvollständig. Die gespeicherten Originalwerte bleiben für einen erneuten Versuch erhalten.",
        "The restore was incomplete. The saved values are still available if you try again.",
    },
    ["screenshot.captureFailedWithHistory"] = {
        "Screenshot fehlgeschlagen. Der Aufnahmeort bleibt im Verlauf gespeichert.",
        "Screenshot failed. The capture location is still available in Vista history.",
    },
    ["screenshot.captureFailed"] = {
        "Screenshot fehlgeschlagen. Die Oberfläche wurde wiederhergestellt.",
        "Screenshot failed. Restored the game interface.",
    },
    ["screenshot.captureBusy"] = { "Ein Screenshot wird bereits aufgenommen.", "A screenshot is already in progress." },
    ["screenshot.captureUnsupported"] = {
        "Screenshots werden von diesem Client nicht unterstützt.",
        "This client does not support screenshots.",
    },
    ["screenshot.couldNotHideNames"] = {
        "Namen und Markierungen konnten nicht ausgeblendet werden. Screenshot abgebrochen.",
        "Screenshot canceled. Could not hide names and markers.",
    },
    ["screenshot.couldNotHideInterface"] = {
        "Die Spieloberfläche konnte nicht ausgeblendet werden. Screenshot abgebrochen.",
        "Screenshot canceled. Could not hide the game interface.",
    },
    ["screenshot.captureTimeoutWithHistory"] = {
        "Zeitüberschreitung beim Screenshot. Die Oberfläche wurde wiederhergestellt. Der Code bleibt im Aufnahmeverlauf verfügbar.",
        "Screenshot timed out. Restored the game interface. The code is still available in Vista history.",
    },
    ["screenshot.captureTimeout"] = {
        "Zeitüberschreitung beim Screenshot. Die Oberfläche wurde wiederhergestellt.",
        "Screenshot timed out. Restored the game interface.",
    },
    ["screenshot.captureSaved"] = { "Aufnahme gespeichert. Den Code findest du im Vista-Verlauf.", "Capture saved. You can find the code in Vista history." },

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
    ["tweak.emoteWheel"] = { "Emote-Rad", "Emote wheel" },

    ["description.disableMapFade"] = { "Die geöffnete Weltkarte bleibt auch beim Laufen sichtbar.", "Keep the open world map visible while you run." },
    ["description.hideMacroNames"] = { "Entfernt die Schrift auf Makrosymbolen der Blizzard-Leisten.", "Remove the text on macro icons in Blizzard action bars." },
    ["description.hunterRangeIndicator"] = { "Ein Farbpunkt am aktuellen Feindziel zeigt die Schussreichweite.", "A colored dot on your enemy target shows whether it is in range." },
    ["description.hideStanceBar"] = { "Verbirgt Blizzards Leiste für Haltungen und Gestalten.", "Hide Blizzard's stance and shapeshift bar." },
    ["description.npcNameOnly"] = { "Verbirgt Lebensbalken und Stufe bei freundlichen NSCs.", "Hide the health bar and level on friendly NPC nameplates." },
    ["description.showFps"] = { "Blendet Blizzards Bildratenzähler dauerhaft ein.", "Keep Blizzard's frame rate counter visible." },
    ["description.comboPoints"] = { "Zeigt deine Combopunkte als rote Kreise unter feindlichen Namensplaketten.", "Show your combo points as red circles below enemy nameplates." },
    ["description.swingTimer"] = { "Zeigt die Zeit bis zum nächsten automatischen Angriff.", "See the time until your next auto attack." },
    ["description.fiveSec"] = { "Zählt nach Manaverbrauch bis zur nächsten Geistregeneration.", "Count down to Spirit-based mana regeneration after spending mana." },
    ["description.farmHud"] = { "Schaltet die Minimap-Projektion per Tastenkürzel oder optionalem Knopf um.", "Toggle the minimap projection with a key binding or an optional button." },
    ["description.instantLoot"] = { "Sammelt verfügbare Beute ein, sobald WoW sie meldet.", "Collect available loot as soon as WoW reports it." },
    ["description.hideInterfaceScreenshot"] = { "Verbirgt die Oberfläche bei Aufnahmen mit der SimpleTweaks-Taste.", "Hide the interface when using the SimpleTweaks screenshot binding." },
    ["description.suppressAddonToasts"] = { "Blendet beim Einloggen oder Neuladen Chatmeldungen anderer Addons aus.", "Hide chat messages from other addons during login or reload." },
    ["description.questTrackerOutline"] = { "Umrandet Schrift im Questverfolger für bessere Lesbarkeit.", "Add a dark outline to text in the quest tracker." },
    ["description.emoteWheel"] = {
        "Ein Emote-Rad mit 12 Emotes.",
        "An emote wheel with 12 emotes.",
    },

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
    ["enabled.farmHud"] = { "FarmHUD-Projektion in den Einstellungen aktiviert.", "FarmHUD projection option enabled." },
    ["disabled.farmHud"] = { "FarmHUD-Projektion in den Einstellungen deaktiviert.", "FarmHUD projection option disabled." },
    ["enabled.farmHudShowMinimapButton"] = { "FarmHUD-Minimap-Knopf aktiviert.", "FarmHUD minimap button enabled." },
    ["disabled.farmHudShowMinimapButton"] = { "FarmHUD-Minimap-Knopf ausgeblendet.", "FarmHUD minimap button hidden." },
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
    ["enabled.lootReceiptEnabled"] = { "Lootfenster aktiviert.", "Loot receipt enabled." },
    ["disabled.lootReceiptEnabled"] = { "Lootfenster deaktiviert.", "Loot receipt disabled." },
    ["enabled.questTrackerOutline"] = { "Kontur für Questtexte aktiviert.", "Quest text outline enabled." },
    ["disabled.questTrackerOutline"] = { "Kontur für Questtexte deaktiviert.", "Quest text outline disabled." },
    ["enabled.suppressAddonToasts"] = {
        "Addon-Meldungen werden beim nächsten Einloggen oder Neuladen unterdrückt.",
        "Addon notifications will be suppressed next time you log in or reload.",
    },
    ["disabled.suppressAddonToasts"] = { "Addon-Meldungen beim Einloggen werden angezeigt.", "Addon notifications will be shown on login." },
    ["enabled.emoteWheel"] = { "Emote-Rad aktiviert.", "Emote wheel enabled." },
    ["disabled.emoteWheel"] = { "Emote-Rad deaktiviert.", "Emote wheel disabled." },
    ["enabled.emoteWheelNamesOnly"] = { "Nur der Emote-Name wird angezeigt.", "Only the emote name is shown." },
    ["disabled.emoteWheelNamesOnly"] = { "Emote-Name und Befehl werden angezeigt.", "The emote name and command are shown." },
    ["enabled.emoteWheelShowButton"] = { "Klick-Button angezeigt.", "Click button shown." },
    ["disabled.emoteWheelShowButton"] = { "Klick-Button ausgeblendet.", "Click button hidden." },

    ["emoteWheel.triggerTitle"] = { "Emote-Rad", "Emote wheel" },
    ["emoteWheel.open"] = { "Linksklick: öffnen oder schließen", "Left-click: open or close" },
    ["emoteWheel.scroll"] = { "Mausrad: zwischen den Rädern wechseln", "Mouse wheel: switch wheels" },
    ["emoteWheel.drag"] = { "Rechtsklick ziehen: verschieben", "Right-click and drag to move." },
    ["emoteWheel.current"] = { "Aktuelles Rad: %s", "Current wheel: %s" },
    ["emoteWheel.hold"] = {
        "Taste halten: Rad am Cursor, loslassen benutzt das Emote",
        "Hold the key: wheel at the cursor, release uses the emote",
    },
    ["emoteWheel.pageCount"] = { "%d / %d", "%d / %d" },
    ["emoteWheel.editHint"] = {
        "Klick auf eine Position öffnet die Liste und ersetzt das Emote.",
        "Click a slot to open the list and replace that emote.",
    },
    ["emoteWheel.listHint"] = {
        "Klick auf eine Zeile öffnet die Auswahl und ersetzt das Emote.",
        "Click a row to open the choices and replace that emote.",
    },
    ["emoteWheel.name.1"] = { "Sozial", "Social" },
    ["emoteWheel.name.2"] = { "Ausdruck", "Expression" },
    ["emoteWheel.name.3"] = { "Haltung", "Posture" },

    ["emote.WAVE"] = { "Winken", "Wave" },
    ["emote.BOW"] = { "Verbeugen", "Bow" },
    ["emote.SALUTE"] = { "Salutieren", "Salute" },
    ["emote.CHEER"] = { "Jubeln", "Cheer" },
    ["emote.THANK"] = { "Danken", "Thank" },
    ["emote.WELCOME"] = { "Willkommen", "Welcome" },
    ["emote.HELLO"] = { "Hallo", "Hello" },
    ["emote.BYE"] = { "Tschüss", "Bye" },
    ["emote.FLIRT"] = { "Flirten", "Flirt" },
    ["emote.KISS"] = { "Küssen", "Kiss" },
    ["emote.HUG"] = { "Umarmen", "Hug" },
    ["emote.DANCE"] = { "Tanzen", "Dance" },
    ["emote.LAUGH"] = { "Lachen", "Laugh" },
    ["emote.ROFL"] = { "Wälzen", "Rofl" },
    ["emote.CRY"] = { "Weinen", "Cry" },
    ["emote.RUDE"] = { "Unhöflich", "Rude" },
    ["emote.ROAR"] = { "Brüllen", "Roar" },
    ["emote.THREATEN"] = { "Drohen", "Threaten" },
    ["emote.FLEX"] = { "Muskeln", "Flex" },
    ["emote.VICTORY"] = { "Sieg", "Victory" },
    ["emote.POINT"] = { "Zeigen", "Point" },
    ["emote.SHRUG"] = { "Schultern", "Shrug" },
    ["emote.NOD"] = { "Nicken", "Nod" },
    ["emote.NO"] = { "Nein", "No" },
    ["emote.SIT"] = { "Sitzen", "Sit" },
    ["emote.KNEEL"] = { "Knien", "Kneel" },
    ["emote.SLEEP"] = { "Schlafen", "Sleep" },
    ["emote.DRINK"] = { "Trinken", "Drink" },
    ["emote.EAT"] = { "Essen", "Eat" },
    ["emote.YAWN"] = { "Gähnen", "Yawn" },
    ["emote.PRAY"] = { "Beten", "Pray" },
    ["emote.TRAIN"] = { "Zug", "Train" },
    ["emote.CHARGE"] = { "Sturm", "Charge" },
    ["emote.APPLAUD"] = { "Klatschen", "Applaud" },
    ["emote.SURRENDER"] = { "Ergeben", "Surrender" },
    ["emote.WHISTLE"] = { "Pfeifen", "Whistle" },
}

function ST.GetUIString(key, fallback)
    local entry = strings[key]
    if entry then
        return (locale == ENGLISH_LOCALE and entry[2]) or entry[1]
    end
    return fallback or key
end

local function RefreshBindingLabels()
    BINDING_NAME_SIMPLETWEAKS_CLEAN_SCREENSHOT = ST.GetUIString("binding.screenshot")
    BINDING_NAME_SIMPLETWEAKS_TOGGLE_FARMHUD = ST.GetUIString("binding.farmHud")
    BINDING_NAME_SIMPLETWEAKS_TOGGLE_EMOTE_WHEEL = ST.GetUIString("binding.emoteWheel")
end
BINDING_HEADER_SIMPLETWEAKS = "SimpleTweaks"
RefreshBindingLabels()

function ST.SetUILocale(requested)
    local selected = requested == ENGLISH_LOCALE and ENGLISH_LOCALE or DEFAULT_LOCALE
    if SimpleTweaksDB then
        SimpleTweaksDB.uiLanguage = selected
    end
    if selected ~= locale then
        locale = selected
        RefreshBindingLabels()
        if ST.RefreshOptionsLocale then ST.RefreshOptionsLocale() end
        if ST.RefreshFarmHudLocale then ST.RefreshFarmHudLocale() end
        if ST.RefreshLootLocale then ST.RefreshLootLocale() end
        if ST.RefreshVistaLocale then ST.RefreshVistaLocale() end
        if ST.RefreshEmoteWheelLocale then ST.RefreshEmoteWheelLocale() end
    end
    return locale
end

function ST.GetUILocale()
    return locale
end
