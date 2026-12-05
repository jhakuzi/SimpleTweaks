# Changelog

## 1.5.2 - 2026-12-05

- Die Tweaks-Liste im Einstellungsfenster scrollt mit der bronzenen Leiste.
- Zurück, Einstellungen, Auswahl- und Aktionsbuttons sowie die Forever-Vistas-Aufnahmen sind ruhige dunkelbraune Buttons. Die Kategorien links bleiben die roten Menübuttons.
- Die Emote-Liste im Spiel behält den klassischen WoW-Rahmen mit eigener Titelleiste, Icons und goldener Zeilenmarkierung.

## 1.5.1 - 2026-12-04

- Die Emote-Liste im Spiel nutzt wieder den klassischen WoW-Fensterstil. Die Emote-Sammlung in den Einstellungen behält ihr neues Design.
- Leere und kurze Listen behalten einen intakten Rahmen.

## 1.5.0 - 2026-12-04

### Emote-Sammlung

- Emotes suchen, nach Kategorie filtern und per Drag-and-drop zuweisen.
- Das Sammlungsfenster lässt sich verschieben und in der Größe ändern. Die alte Slot-Auswahl im Hauptfenster entfällt.
- Listen unterstützen bis zu 20 Einträge. Per Rechtsklick lässt sich ein einzelnes Emote entfernen, ohne die restliche Liste zu leeren.
- Weniger Layoutarbeit beim Ziehen, Scrollen und Ändern der Fenstergröße.

## 1.4.2 - 2026-12-04

### Features

- Emote wheel settings can add a favorites list. It stays first, holds up to twenty emotes, and the wheel shows the first twelve. The favorites button sits with the other lists. The settings list marks each row, and an empty favorites list grows one row at a time.
- Right-click removes an emote from a settings list. The other rows stay where they are.
- The settings list no longer shows the click hint under the rows.
- An empty in-game emote list stays tall enough for its frame.

## 1.4.1 - 2026-12-04

### Fixes

- The emote choice list stays in front of the settings window. A slot near the bottom of the screen opens the list upward, and the rows are filled the first time the list opens.
- The choice list shows twelve rows.

### Features

- Emote wheel settings can hide the icons in the in-game emote list, leaving only the names.
- Emote wheel settings can hide the tooltip on the on-screen button.
- Clicking outside the emote list closes it without using an emote.

## 1.4.0 - 2026-12-04

### Features

- Added an emote wheel with three fixed wheels of twelve emotes. The mouse wheel or the hub arrows switch wheels. Settings keep the first wheel, the first two, or all three, and can reset the trigger position.
- Each emote uses its own silhouette icon. The wheel is drawn from the high-resolution disc, rim, divider, hub, and chevron textures. The bound key opens the wheel at the cursor while held; releasing it uses the emote under the cursor, or cancels on the hub.
- The wheel is smaller, and each emote sits in the gap between the spokes.
- Emote wheel settings include a preview. Click a slot, then another, to swap them, or pick a different emote for the selected slot. A checkbox shows only the emote name instead of the name and slash command.
- The slot list includes every Forever emote and stays in a short panel. Its scrollbar can be dragged, and an emote without an icon leaves that slot empty.

### Fixes

- Run the periodic interface refresh only while hunter range, NPC names, the FPS counter, or combo points need it.

### Verification

- Added Lua regression coverage for wheel count, mouse-wheel paging, emote activation, dragging, locale, Escape, hold-to-cast at the cursor, the scrollable emote list, and dragging its scrollbar.

## 1.3.3 - 2026-12-02

### Features

- Show the ten most recent Forever Vistas captures directly in the screenshot settings, with selection and copying available in the main window.

### Fixes

- Keep the Vista code field aligned with the capture list and improve window resizing and mouse-release handling.

### Verification

- Expanded Lua regression coverage for capture history, localization, and resizing at window limits.

## 1.3.2 - 2026-12-02

### Features

- Added a FarmHUD minimap button. Left-click toggles the projection, right-drag stores a separate position on the minimap rim and while the HUD is open, and the button can be hidden in the FarmHUD settings.
- Added hunter range-indicator positions: left of the health bar, above the name, and the top-left corner. The nameplate positions sit in free space around drawn icons and text.
- Escape closes the top SimpleTweaks window, with an open Vista window before settings. A focused text field, the color picker, and screenshot binding capture keep the key.

### Fixes

- Handle that Escape press on a SimpleTweaks keyboard listener so Forever does not block the addon for using Blizzard's secure Escape handler.

### Verification

- Added Lua regression coverage for the FarmHUD button, hunter range placement, and Escape close order including focus, the color picker, binding capture, and combat.

## 1.3.1 - 2026-12-02

### Fixes

- Fixed action bars intermittently disappearing in combat by leaving Blizzard's secure stance-bar visibility and action-bar layout management intact.
- Deferred stance-bar and macro-label changes during combat and replaced their 200 ms polling with action-bar, shapeshift, Edit Mode, and post-combat updates.
- Restored only alpha and macro-label state changed by SimpleTweaks, so disabled features no longer alter unrelated Blizzard frame state.

### Verification

- Added Lua regression coverage for combat deferral, native visibility preservation, independent enabled and disabled states, action-page changes, shapeshifting, Edit Mode, and polling removal.

## 1.3.0 - 2026-12-01

### UI/UX overhaul

- Rebuilt the settings window as a native WoW Forever two-column panel with category navigation, search, localized descriptions, scrolling content, and persistent window dimensions.
- Added dedicated integrated settings pages for the swing timer, five-second rule, FarmHUD, instant loot, screenshots, and Forever Vistas controls.
- Added German and English UI localization, including addon messages, slash-command help, key binding labels, loot receipt text, FarmHUD tooltips, and Vista utilities.
- Replaced hardcoded settings-row placement with a declarative tweak registry and reusable native Blizzard UI components.
- Added native resize support with responsive wrapping, scroll ranges, and settings layouts that preserve Blizzard control sizing.
- Hardened the six timer color selectors for modern and legacy WoW color picker APIs, preserving RGBA values, live previews, confirmation, cancellation, and page cleanup.
- Preserved existing gameplay behavior, saved settings, callbacks, key bindings, slash commands, Edit Mode support, and WoW Forever compatibility.

### Verification

- Expanded Lua regression coverage for the settings registry, navigation, localization, integrated pages, color picker compatibility, responsive layout, resizing, and interaction lifecycle.
