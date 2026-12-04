# SimpleTweaks

Ein kleines Addon für World of Warcraft: Forever mit einem bronzefarbenen Einstellungsfenster. Es bietet:

- Die Weltkarte beim Bewegen sichtbar halten.
- Makronamen auf den Blizzard-Aktionsleisten ausblenden.
- Die Haltungsanzeige ausblenden.
- Bei freundlichen NSCs Lebensbalken und Stufenanzeige ausblenden. Der Name bleibt der von Blizzard. Spieler, Feinde und neutrale Einheiten bleiben unverändert.
- Einen Reichweitenpunkt am aktuellen Ziel für Jäger anzeigen.
- Einen dauerhaften FPS-Zähler unten rechts anzeigen, den normalen von Blizzard. Im deutschen Client steht dort FPS statt BPS.
- Combo-Punkte unter der feindlichen Namensplakette als rote Kreise mit 1px schwarzem Rand anzeigen.
- FarmHUD zeigt die Minimap-Markierungen ohne Gelände in der Bildschirmmitte.
- Einen Schwungtimer als Kreis.
- Die 5-Sekunden-Regel als Kreis: nach einem Zauber, der Mana kostet, zählt er 5 Sekunden herunter, bis die Spirit-Regeneration wieder einsetzt. Manafreie Zauber lösen sie nicht aus.
- Ein Emote-Rad mit drei festen Rädern zu je zwölf Emotes. Das Mausrad wechselt das Rad. Die gebundene Taste hält das Rad am Cursor offen.

Die Karten- und Makro-Funktionen sind standardmäßig aktiv. Haltungsanzeige, NSC-Namen, FPS-Anzeige, Combo-Punkte, Reichweitenindikator, FarmHUD, Schwungtimer, 5-Sekunden-Regel, sofortiges Plündern und das Emote-Rad sind standardmäßig ausgeschaltet. Einstellungen werden gespeichert.

## Install

Kopiere den Ordner `SimpleTweaks` in `World of Warcraft/_forever_/Interface/AddOns`. Starte das Spiel neu oder verwende `/reload`.

Die TOC-Datei richtet sich an WoW Forever Interface `16001`.

Die Funktionen liegen in eigenen Dateien: `SimpleTweaksMap`, `SimpleTweaksMacros`, `SimpleTweaksStance`, `SimpleTweaksFps`, `SimpleTweaksRange`, `SimpleTweaksNpc`, `SimpleTweaksCombo`, `SimpleTweaksSwing`, `SimpleTweaksFiveSec`, `SimpleTweaksLoot`, `SimpleTweaksFarmHud`, `SimpleTweaksEmoteWheel` und `SimpleTweaksOptions`. `SimpleTweaks.lua` hält nur die gemeinsamen Helfer, `SimpleTweaksEvents.lua` die Ereignisse.

## Use

Öffne das Einstellungsfenster über das Addon-Kompartiment oben rechts oder mit `/tweaks`.

Ziehe am Griff unten rechts, um das Einstellungsfenster zu vergrößern oder zu verkleinern. Es startet bei 780 × 540 UI-Einheiten und speichert deine Fenstergröße. Die Seitenleiste bleibt gleich breit, der Inhalt passt sich der Breite an.

- `/tweaks karte an|aus` schaltet das Ausblenden der Karte um.
- `/tweaks makros an|aus` schaltet das Ausblenden der Makronamen um.
- `/tweaks haltung an|aus` schaltet das Ausblenden der Haltungsanzeige um.
- `/tweaks nsc an|aus` blendet bei freundlichen NSCs Lebensbalken und Stufenanzeige aus.
- `/tweaks fps an|aus` schaltet die FPS-Anzeige unten rechts um. Die Einstellung bleibt nach `/reload` und erneutem Einloggen erhalten.
- `/tweaks combo an|aus` zeigt Combo-Punkte als rote Kreise unter der feindlichen Namensplakette.
- Die Checkbox **FarmHUD** blendet den Umschalter ein oder aus. Ein Linksklick auf den Umschalter verschiebt die Minimap in die Bildschirmmitte und der nächste Linksklick bringt sie zurück. Die aktiven Kräuter-, Erz- und Questmarkierungen bleiben sichtbar. Außerhalb des Umschalters gehen Klicks und das Mausrad durch das HUD hindurch. Mit **Einstellungen** lässt sich die Größe wählen. Ein Wechsel im Kampf wird bis zum Kampfende vorgemerkt.
- Mit der rechten Maustaste lässt sich der FarmHUD-Umschalter am normalen Minimap-Rand entlangziehen und bei aktiver Projektion frei platzieren. Beide Positionen werden separat gespeichert.
- In den FarmHUD-Einstellungen kann der Spielerpfeil oben bleiben, während sich die Karte mit der Blickrichtung dreht. Beim Schließen des HUDs wird die vorherige Minimap-Ausrichtung wiederhergestellt.
- Die Option **Blaue Questbereiche anzeigen** folgt während der Projektion der WoW-Einstellung **Questziele anzeigen**. Wenn sie ausgeschaltet ist, deaktiviert FarmHUD diese Einstellung. Das betrifft Questbereiche auf Minimap und Weltkarte sowie Questmarkierungen im Zielverfolger. Beim Zurücksetzen stellt FarmHUD den vorherigen Wert wieder her. In den WoW-Tastenbelegungen kannst du **FarmHUD-Projektion umschalten** belegen. Die Taste funktioniert auch bei ausgeblendetem FarmHUD-Schalter.
- `/tweaks schwung an|aus` schaltet den Schwungtimer um.
- `/tweaks regel an|aus` schaltet die 5-Sekunden-Regel um.
- Die Checkbox **Emote-Rad** zeigt einen runden Schalter. Ein Linksklick öffnet zwölf Emotes in den Zwischenräumen der Speichen. Das Mausrad oder die Pfeile wechseln zwischen den Rädern Sozial, Ausdruck und Haltung. Mit der rechten Maustaste lässt sich der Schalter verschieben. Unter **Einstellungen** wählst du 1, 2 oder 3 Räder, setzt die Position zurück und belegst die Taste direkt. Die Vorschau tauscht Emotes per Klick. Ein Klick auf einen Platz öffnet die Forever-Liste in einem kurzen Fenster; den Scrollbalken ziehst du mit der Maus. **Nur den Namen anzeigen** blendet den Befehl unter dem Namen aus. **Icons ausblenden** macht die gehaltene Liste zu reinem Text. **Favoriten verwenden** stellt eine Favoritenliste an die erste Stelle; der Schalter sitzt neben den anderen Listen. In den Einstellungen markiert ein Punkt jede Zeile. Eine leere Favoritenliste zeigt zuerst einen Punkt und wächst mit jedem Eintrag bis zwanzig. Rechtsklick auf eine Zeile entfernt das Emote. Das Rad zeigt davon die ersten zwölf. **Button-Tooltip ausblenden** schaltet den Tooltip über dem Bildschirm-Button aus. Ein Klick neben die geöffnete Liste schließt sie. **Emote-Rad halten** öffnet das kleinere Rad am Cursor; Loslassen über einem Emote führt es aus, Loslassen in der Mitte bricht ab. `/tweaks emote an|aus` schaltet das Rad ein oder aus.
- Die Checkbox **Sofort plündern** fordert alle verfügbaren Beuteplätze an, sobald WoW die Beute meldet. Über **Einstellungen** lässt sich das kurze Lootfenster mit Item-Symbolen ein- und ausblenden. Das Beutefenster bleibt beim Einsammeln ausgeblendet. Bei vollen Taschen, einer nötigen Bindungsbestätigung oder liegen gebliebener Beute erscheint das normale Fenster. Mit der WoW-Umschalttaste für **Automatisch plündern** gilt für diesen Versuch das normale WoW-Verhalten.
- Nach dem Sofortplündern zeigt **Geplündert** die eingesammelte Beute unten in der Bildschirmmitte. Die Übersicht blendet sich vier Sekunden nach der letzten Beutemeldung aus und fasst gleiche Gegenstände aus mehreren schnellen Plündervorgängen zusammen.
- Bei aktivem **Sofort plündern** und eingeschaltetem Lootfenster kannst du **Geplündert** im WoW-Bearbeitungsmodus mit der linken Maustaste verschieben. SimpleTweaks speichert die Position beim Loslassen.
- Wenn **Forever Vistas Capture aktivieren** eingeschaltet ist, setzt **Screenshot mit SimpleTweaks** den Ortscode als Data-Matrix- oder QR-Marker in die untere rechte Bildecke. Forever Vistas kann den Code beim Hochladen aus dem Bild lesen. Falls SimpleTweaks keinen Marker anzeigen kann, öffnet es nach erfolgreicher Aufnahme das Kopierfenster. Die zehn letzten Aufnahmen und ihre kopierbaren Ortscodes findest du direkt unter den Forever-Vistas-Einstellungen.
- **Einstellungen** öffnet die zugehörige Seite im rechten Bereich des Hauptfensters. Mit **Zurück** kehrst du zur vorherigen Liste zurück. Auf den Seiten für Schwungtimer und 5-Sekunden-Regel steht die Live-Vorschau oben.
- In den Schwungtimer-Einstellungen richtet **Am Levelkreis des Spielerfensters verankern** den Timer mittig auf dem Levelkreis aus. Die Kreisgröße bleibt frei einstellbar. Beim Ausschalten kehrt der Timer zu seiner gespeicherten freien Position zurück.
- Im Bearbeitungsmodus erscheinen nur die aktivierten Timer.
- Das Einstellungsfenster übernimmt Änderungen sofort. Deutsch ist voreingestellt. Unten in der Seitenleiste kannst du Englisch wählen. Die Sprache wechselt sofort auch für Addon-Meldungen und `/tweaks`-Hilfe und bleibt nach `/reload` erhalten.
- Die Farbwahlfelder beider Timer öffnen WoWs Farbauswahl. Farbe und Deckkraft ändern sich direkt in der Live-Vorschau. Mit **Abbrechen** stellst du die Werte von vor der Auswahl wieder her.
- **Schwungtimer** zeigt einen Kreis bis zum nächsten eigenen Nahkampfschlag oder Fernkampfangriff. Eine Linie auf dem Radius dreht sich um die Mitte: **Abnehmend** leert den Kreis, **Zunehmend** füllt ihn. Die Füllung läuft dabei von halber Deckkraft bis ganz deckend; diese Deckkraft wird mit der eigenen Füllfarbe multipliziert. Füllfarbe, Rand und Hintergrund haben je eine Farbe mit eigener Deckkraft. **Randdicke** steuert den Rand. **Deckkraft der Linie** und **Liniendicke** ändern die Radiuslinie. **Funke** ist ein eigener Glanzpunkt am Ende dieser Linie und ändert die Linie nicht. Die Standardgröße entspricht dem Reichweitenpunkt. Ohne laufenden Angriff bleibt die Anzeige verborgen. Im Bearbeitungsmodus (Esc) lässt sich der Kreis verschieben; sein Mittelpunkt ist der Anker und bleibt beim Schließen an derselben Stelle. Die Position wird pro Layout gespeichert.
- **Jäger Reichweitenindikator** zeigt nur am aktuellen feindlichen Ziel einen gefüllten Kreis links neben dem Lebensbalken: Rot außerhalb der Reichweite, Orange in Nahkampfreichweite und Grün in Auto-Schuss-Reichweite. Nahkampf wird mit einem 5-Yard-Gegenstandsreichweitentest geprüft, da Raptor Strike auf WoW Forever keine verlässliche Reichweitenabfrage liefert. Wenn der Client keinen eindeutigen Wert liefert, bleibt der Punkt verborgen.
