# SimpleTweaks settings design

Mode: Operate. ENERGY 1 / RHYTHM 1 / MOTION 1.

Players open settings during a game session to find a tweak, check or change its state, and return to play. The controls should feel at home next to WoW Forever's own panels.

## Native controls

| Choice | Reason |
| --- | --- |
| Dark brown panel and bronze edge | Match the incumbent SimpleTweaks window and keep its cream labels distinct from the playfield. |
| Gold title | Establish the panel's heading using the existing WoW title treatment. |
| Blizzard font objects | Use the client type and sizing that players already read in menus and dialogs. |
| Native buttons and checkboxes | Inherit the client's interaction states and keep a toggle visually distinct from opening a configuration page. |
| Tight label and description pairs, with space between categories | Keep the explanation with its checkbox. A wider gap and a gold heading mark the next group. |
| Two inset columns | Keep categories and language visible while the tweak list scrolls. A thin bronze border separates the two tasks. |
| Slim bronze scrollbar | Use the shared dark bronze track and brighter bronze thumb as the default for addon-owned scroll panes. Hide the stock arrows and hide the bar when all content fits. |
| Native feedback and no added motion | Checkmarks and page changes confirm actions. The timer preview uses the existing timer motion. |

`SimpleTweaksUI.lua` uses `DefaultPanelTemplate` where available for the settings windows and the in-game emote list. The list clamps its minimum height to the frame's `NineSlice` corner reach so the decorative corners never overlap on short or single-emote lists. It provides a `BackdropTemplate` fallback (`UI-Tooltip-Border`, `edgeSize = 12`) only when `DefaultPanelTemplate` is unavailable. Close buttons use `UIPanelCloseButtonDefaultAnchors`. Rows use `UICheckButtonTemplate`. The category sidebar uses `GameMenuButtonTemplate` with `GameFontNormalSmall`, and the selected category keeps that button's native highlight. Other addon-owned action and list buttons use the quiet button below. Checkboxes, dropdowns, close buttons, and resize grips keep their native controls.

Addon-owned scroll panes use the shared slim bronze scrollbar by default instead of the stock scrollbar. The settings list, the emote choice list, and all three emote-collection panes use it and hide the stock arrows. Collection rows that can be dragged use the same dark brown and bronze, drawn as quiet rows rather than menu buttons.

## Quiet button design

The Emote Collection is the visual reference for the following two variants. These are the target style for addon-owned action and list buttons throughout SimpleTweaks. The existing red `GameMenuButtonTemplate` buttons in the settings window's far-left category sidebar (including **Alle Tweaks**) are the explicit exception and retain their existing look and selected state.

| Variant | Appearance and use |
| --- | --- |
| Normal | A quiet, flat dark-brown button with no red fill or prominent border. Use the collection's background RGBA `0.10, 0.085, 0.065, 0.94` and subtle bronze hover `0.72, 0.56, 0.30, 0.14` as the reference. Keep labels readable using the existing client font objects. Suitable for actions and selectable rows; preserve the alignment appropriate to their context. No drag grip. |
| Draggable | The same quiet button, with the existing pixel-aligned, muted-gold six-dot grip on the left. Use `Media/drag_grip.tga`, the collection's grip tint `0.78, 0.68, 0.48, 0.9`, and the existing scaling and pixel-snapping logic. Reserve space between the grip and label. Show the grip only when the item is actually draggable. Preserve existing drag preview, drop feedback and interaction behavior. |

`UI.CreateQuietButton` and `UI.CreateDragGrip` in `SimpleTweaksUI.lua` are the shared implementation. The Emote Collection, settings actions, choice buttons, and Forever Vistas capture rows use them. The right-hand play chevron in catalog tiles is a separate action, not part of the generic button. The category sidebar remains the red menu-button exception. Capture rows and other selectable entries use the normal variant, left-aligned when they read as a list. Action buttons stay centered in their existing widths. The six-dot grip appears only on emote tiles, occupied list rows, and drag previews.

## Settings window

The window defaults to 780 × 540 UI units with a fixed 170-unit sidebar. It opens on **Alle Tweaks** on the first visit. The sidebar lists the four categories and keeps the language selector at the bottom. The right pane keeps its heading and search field fixed and scrolls its list on that bronze bar.

Drag the Blizzard chat resize grip at the bottom right to change the window size. The normal minimum is 700 × 400 UI units. The maximum follows `UIParent` with a 16-unit allowance for the screen edge and is further limited by the free space to the right and below the fixed top-left corner during a drag. If the screen is smaller than the normal minimum, the window fits to the available size. The preferred dimensions are saved as `SimpleTweaksDB.optionsWidth` and `optionsHeight` when the drag ends and applied again on open. The client supplies resize bounds through `SetResizeBounds`, or `SetMinResize` and `SetMaxResize` on older clients.

**Alle Tweaks** and search results group their rows under category headings. A single category uses the pane heading and shows only its own rows. Each row pairs a native checkbox and a short description, with an **Einstellungen** button at the right for tweaks with settings pages.

The search field uses `SearchBoxTemplate` and preserves its native clear button. `InputBoxTemplate` is the fallback. Search checks the localized name and description in every category. It trims surrounding whitespace and ignores letter case, including German umlauts. Clearing the query restores the selected category and its previous scroll position. Choosing a different category clears the query and starts that category at the top. A localized message appears when nothing matches.

## Integrated settings pages

The swing timer, five-second rule, FarmHUD, instant loot, screenshots, and emote wheel each have a settings page. A row’s settings button replaces the list in the right pane with that page. The sidebar stays visible, and the pane heading and quiet **Zurück** button stay fixed above the same scroll frame. The page starts at the top.

**Zurück** returns to the selected category with the exact search text and the previous scroll offset, clamped to the current scroll range. Clicking a sidebar category from a page clears the search and opens the chosen category at the top. Closing the window returns it to its previous list state for the next open.

Pages are built on first use and reused. On resize or language change, the layout measures wrapped text, repositions the rows, and recomputes the scroll range for the current viewport. Labels and controls share a grid that stacks on narrow views. Fonts, checkbox sizes, and timer preview geometry keep their native sizes. The timer builder places the live preview first, then groups circle, color and opacity, and radius-line controls. The swing timer also has a position section for its player-frame anchor.

All six timer swatches use the native color picker. The addon prefers `SetupColorPickerAndShow` and direct alpha when available. It uses `SetColorRGB` and the inverse opacity slider on older clients. While the picker is open, changes update the preview and the existing RGBA fields. Cancel restores the exact opening color and alpha. The picker is raised above settings when opened, and leaving a page dismisses it only if the page still owns the active callbacks.

The screenshot page has separate sections for the shortcut, image quality, and Forever Vistas. The ten latest captures appear below the Forever Vistas controls in the same scrolling page. Selecting a capture places its location code in the inline copy field; the successful-capture code utility remains available as a small standalone window.

The emote wheel page chooses the display style (wheel or list), how many of the three fixed wheels or lists stay available (one, two, or three), the hold key, trigger visibility and tooltip, and display toggles (names only, hide list icons, favorites), and opens the separate Emote Collection window for managing emote lists. The in-game list uses version 1. The wheel shows the first twelve of the chosen emotes. A click outside the open list closes it. The trigger uses the client minimap ring. The wheel uses the high-resolution disc, shade, divider, rim, hub, and chevron textures, tinted gold, plus one silhouette icon per emote. Icons sit between the spokes. The mouse wheel switches wheels. A left click on the trigger opens the wheel on that button. The bound key is held: the wheel appears at the cursor, and releasing the key uses the emote under the cursor. There is no theme editor.

### In-game emote list versions

The keybind and the in-game button open version 1. Version 2 is the thin tooltip window and is not what the game shows when `DefaultPanelTemplate` exists.

**Version 1, active.** The classic WoW panel from `DefaultPanelTemplate`, as in the Sozial screenshot: a heavy decorative frame with its own title bar. The gold title (`1, 0.82, 0.15`) sits in that bar, not as a line of text inside the list. The list area is the dark fill `0.06, 0.045, 0.03, 0.9`. Rows are 22 units tall and start 28 units down. Each row has a 16-unit icon and a left-aligned name. The row under the cursor takes a warm gold wash (`1, 0.82, 0.15, 0.28`). There is no divider under the title. Short and empty lists grow to the `NineSlice` corner reach, or to 120 units when those corners cannot be measured, so the frame corners do not overlap. **Icons ausblenden** removes the icons on this same frame.

**Version 2, not used while the native template exists.** A compact tooltip border (`UI-Tooltip-Border`, edge 12) with the title drawn inside the frame. `UI.CreatePanel` uses it only when creating `DefaultPanelTemplate` fails. That thin edge and an interior title are not the Sozial window.

The emote collection is a separate movable and resizable window in the same brown and bronze with symmetric outer (`14`) and inner (`10`) margins across all three panes. Dragging its frame moves it within the screen, and dragging its bottom-right Blizzard resize grip changes its size (minimum 700 × 420, saved as `SimpleTweaksDB.emoteCollectionWidth` and `emoteCollectionHeight`), reflowing columns, padding, search bar alignment, and clamped scroll offsets without clipping. Its search bar sits inside the catalog pane aligned to the exact horizontal bounds of the emote grid below it. Its category list, emote grid, and editable list each use the shared bronze bar and hide the stock arrows. A draggable emote or list row is a quiet button: dark brown fill, left-aligned name, and a faint bronze hover. Every draggable emote tile, occupied list row, and drag preview uses the same pixel-aligned six-dot grip in muted gold at the left. Dragging lifts a copy of that row to the cursor, with the same brown fill, six-dot grip, and bronze edge. Valid destinations take a light bronze wash. The row under the pointer takes a stronger gold wash. A duplicate, a full list, and the row being reordered stay unmarked. Right-clicking opens a compact context menu to add to a list or favorites, rename the list label, or remove only the clicked emote from the current list. **Liste leeren** uses the same quiet button and asks before it clears only the selected list.

`UI.CreateScrollBar` draws the bar. The track is 5 units wide in dark bronze (`0.22, 0.16, 0.09`). The thumb is the same width in brighter bronze (`0.82, 0.62, 0.28`), at least 24 units tall, and grows with the visible fraction of the list. A 12-unit hit target covers the thumb so it can be dragged. The mouse wheel moves one row. The bar hides when the content fits.

### Architecture

| File | Responsibility |
| --- | --- |
| `SimpleTweaksLocalization.lua` | German and English strings, active locale, and preference changes. |
| `SimpleTweaksUI.lua` | Native frame, resize grip, input, scroll, bronze scrollbar, dropdown, quiet button, drag grip, and checkbox constructors. Callers own most layout and events. |
| `SimpleTweaksRegistry.lua` | Ordered categories and tweak entries with a label, description, and optional configuration page. |
| `SimpleTweaksOptions.lua` | List and settings-page routes, sequential page layout, page entry and exit, slash routing, and toggle dispatch. |
| `SimpleTweaks.lua` and `SimpleTweaksEvents.lua` | Saved defaults and locale initialization when the addon's saved variables load. |

### Registry

Categories have an `id` and a localization `label` key. A tweak entry has its existing `SimpleTweaksDB` `key`, a `category` ID, localized `label` and `description` keys, and an optional `page` ID. Category order comes from the registry, as does the order of the tweaks within a category. The renderer creates the row frames once and recomputes their positions and scroll range from the visible list. Adding a tweak to the list requires a registry entry and its translations. The renderer has no per-tweak coordinates.

Page IDs point to the integrated page builders. Each builder receives a frame under the shared scroll child and defines entry behavior to refresh saved values. A builder can also define exit behavior for temporary UI state. Timer pages start and stop their existing preview on entry and exit. Leaving the screenshot page disables its key handler and unregisters its binding and combat event listeners. Timer pages close the native color picker on exit when they still own its active callbacks.

### Localization

Choose **Deutsch** or **English** at the bottom of the sidebar. The Classic `WowStyle1DropdownTemplate` supplies the menu. If the client exposes only `UIDropDownMenuTemplate` and its APIs, the selector uses those. If neither dropdown is available, a native button cycles the available choices.

The selector writes `SimpleTweaksDB.uiLanguage`. German (`deDE`) is the default on every client and the fallback for invalid saved values. The open window updates in place. The list recalculates search matches, while a settings page updates its heading, sections, labels, tooltips, and shortcut status without leaving that page. Switching languages keeps the selected category, search text, and active settings page.

`GetUIString` falls back to German when the English entry is absent. Fully unknown keys return an explicit caller-supplied fallback or the key itself. Slash help, addon messages, binding labels, FarmHUD tooltips, loot receipt labels, and the Vista history and copy windows follow the selected language. Blizzard supplies the native key names, item names, and color picker text in the client language.

### Behavior to preserve

- The addon compartment and `/tweaks` open the current settings window. Existing slash subcommands and their accepted arguments stay as they were.
- A toggle writes the existing key and invokes its existing callback. The registry does not own defaults, migrations, or gameplay state.
- Timer preview and Edit Mode placement continue to call the existing timer APIs. FarmHUD, the loot receipt, and the screenshot quality controls use their existing callbacks.
- The screenshot binding keeps the same WoW action ID, conflict checks, combat restriction, alternate shortcuts, and rollback path. The current binding IDs and saved position, timer, and capture data formats stay in place.

## Client checks

In WoW Forever, drag the resize grip at several UI scales and check text fit, mouse wheel and scrollbar input, and preview clipping in both languages. Confirm the category sidebar still uses the red menu buttons and their selected highlight, and that Zurück, Einstellungen, choice buttons, screenshot actions, and Vista capture rows use the quiet brown button with no drag grip. Confirm all six native swatches appear above the main window and that opacity, OK, and Cancel agree with the preview. In the emote collection, confirm the bronze track and thumb, drag the thumb, confirm uniform six-dot drag grips across tiles and list rows at multiple UI scales, check that a dragged emote stays at the cursor while only valid rows pick up the bronze wash, and confirm the compact context menu removes only the clicked emote from the active list. Check screenshot key capture in and out of combat and confirm that the timers and loot receipt still move in Edit Mode. The Lua regression exercises resize and saved dimensions, route restoration, wrapped layout, modern and legacy picker callbacks, localized controls and binding states, the bronze scrollbar, collection drag grips, drag preview and drop marks, compact context menu actions, and preview and key-capture cleanup. It does not render FrameXML.

