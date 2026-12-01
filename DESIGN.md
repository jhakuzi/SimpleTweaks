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
| Native feedback and no added motion | A checkmark or the opening of a configuration panel already confirms the action. |

`SimpleTweaksUI.lua` uses `DefaultPanelTemplate` where available. Its `BackdropTemplate` fallback and the column insets use the built-in white texture and tooltip border. Close buttons use `UIPanelCloseButtonDefaultAnchors`. Rows use `UICheckButtonTemplate`, and navigation and settings use `GameMenuButtonTemplate` with `GameFontNormalSmall`. The selected category keeps the button's native highlight. All visuals come from the client.

## Phase 2 settings window

The 780 × 540 UI-unit window has a 170-unit sidebar. It opens on **Alle Tweaks** on the first visit. The sidebar lists the four categories and keeps the language selector at the bottom. The right pane keeps its heading and search field fixed and uses `UIPanelScrollFrameTemplate` for the list.

**Alle Tweaks** and search results group their rows under category headings. A single category uses the pane heading and shows only its own rows. Each row pairs a native checkbox and a short description, with an **Einstellungen** button at the right for the tweaks that have configuration popups.

The search field uses `SearchBoxTemplate` and preserves its native clear button. `InputBoxTemplate` is the fallback. Search checks the localized name and description in every category. It trims surrounding whitespace and ignores letter case, including German umlauts. Clearing the query restores the selected category and its previous scroll position. Choosing a different category clears the query and starts that category at the top. A localized message appears when nothing matches.

### Architecture

| File | Responsibility |
| --- | --- |
| `SimpleTweaksLocalization.lua` | German and English strings, active locale, and preference changes. |
| `SimpleTweaksUI.lua` | Native frame, input, scroll, dropdown, button, and checkbox constructors. Callers own most layout and events. |
| `SimpleTweaksRegistry.lua` | Ordered categories and tweak entries with a label, description, and optional configuration page. |
| `SimpleTweaksOptions.lua` | Search and category state, generated rows, existing configuration popups, slash routing, and toggle dispatch. |
| `SimpleTweaks.lua` and `SimpleTweaksEvents.lua` | Saved defaults and locale initialization when the addon's saved variables load. |

### Registry

Categories have an `id` and a localization `label` key. A tweak entry has its existing `SimpleTweaksDB` `key`, a `category` ID, localized `label` and `description` keys, and an optional `page` ID. Category order comes from the registry, as does the order of the tweaks within a category. The renderer creates the row frames once and recomputes their positions and scroll range from the visible list. Adding a tweak to the list requires a registry entry and its translations. The renderer has no per-tweak coordinates.

Page IDs point to the existing swing timer, five-second rule, FarmHUD, instant loot, and screenshot configuration popups. Controls found only inside these popups continue to use their existing setting keys and handlers.

### Localization

Choose **Deutsch** or **English** at the bottom of the sidebar. The Classic `WowStyle1DropdownTemplate` supplies the menu. If the client exposes only `UIDropDownMenuTemplate` and its APIs, the selector uses those. If neither dropdown is available, a native button cycles the available choices.

The selector writes `SimpleTweaksDB.uiLanguage`. German (`deDE`) is the default on every client and the fallback for invalid saved values. The open main window updates in place, including the heading, row descriptions, settings buttons, search matches, and empty state. A language change keeps the selected category and search text.

`GetUIString` falls back to German when the English entry is absent. Fully unknown keys return an explicit caller-supplied fallback or the key itself. Option-change feedback follows the selected language. Configuration popup text, binding display names, slash help, and messages from individual gameplay modules retain their existing copy.

### Behavior to preserve

- The addon compartment and `/tweaks` open the current settings window. Existing slash subcommands and their accepted arguments stay as they were.
- A toggle writes the existing key and invokes its existing callback. The registry does not own defaults, migrations, or gameplay state.
- The timer previews, FarmHUD controls, loot receipt control, and screenshot settings keep their current popup behavior and lifecycle.
- The screenshot binding keeps the same WoW action ID, conflict checks, combat restriction, alternate shortcuts, and rollback path. The current binding IDs and saved position, timer, and capture data formats stay in place.

## Phase 3 and client checks

Phase 3 can move the configuration pages into the content pane. Keep a direct route back to the enclosing category. Move each page separately and preserve its preview and key-capture cleanup when the page is left.

In WoW Forever, check that labels and descriptions fit at different UI scales, that the scroll child clips and responds to the wheel and scrollbar, and that the language menu opens above the panel. Check both locales, the search clear button and Escape, all five popup layers, and screenshot key capture in and out of combat. The Lua regression covers the script wiring and saves, category and search states, row placement, and scrollbar offsets. It does not render FrameXML.
