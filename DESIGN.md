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
| Regular row spacing | Let players follow a label to its checkbox or settings button without scanning through new group headers in Phase 1. |
| Native feedback and no added motion | A checkmark or the opening of a configuration panel already confirms the action. |

`SimpleTweaksUI.lua` uses `DefaultPanelTemplate` where available. Its retained `BackdropTemplate` fallback uses the built-in white texture and tooltip border, with a `GameFontNormalLarge` title. Close buttons use `UIPanelCloseButtonDefaultAnchors`, checkboxes use `UICheckButtonTemplate`, and settings and choice buttons use `GameMenuButtonTemplate` with `GameFontNormalSmall`. The client supplies all visuals.

## Phase 1

The original options file positioned each main checkbox and configuration button independently. It also held panel construction, the settings-to-feature dispatcher, slash parsing, and all configuration popups. The Phase 1 split gives the main window a data source while keeping the existing popup lifecycle and feature calls.

| File | Responsibility |
| --- | --- |
| `SimpleTweaksLocalization.lua` | German and English strings for categories, main labels, settings buttons, and option-change feedback. German is the default and translation fallback. |
| `SimpleTweaksUI.lua` | Native frame, title, close button, button, and checkbox constructors. Callers own layout and events. |
| `SimpleTweaksRegistry.lua` | Ordered categories and main toggle entries. |
| `SimpleTweaksOptions.lua` | Legacy window and popup renderer, slash routing, and the existing saved-setting and callback dispatch. |
| `SimpleTweaks.lua` and `SimpleTweaksEvents.lua` | Existing defaults and initialization. |

### Registry

Categories have an `id` and a localization `label` key. Each main toggle entry has its existing `SimpleTweaksDB` `key`, a `category` ID, a localization `label` key, and an optional `page` ID. The entry order is the order in the existing window. An optional `legacyColumn = 2` places the final quest-outline checkbox next to addon notifications on the same row. The renderer computes positions from the row index and anchors a page button to its toggle. The future grouped renderer can ignore `legacyColumn`.

Page IDs point to the existing swing timer, five-second rule, FarmHUD, instant loot, and screenshot configuration popups. Controls found only inside these popups continue to use their existing setting keys and handlers.

### Localization

The default is `deDE` on every client. To opt in for the current session, run `/run SimpleTweaks.SetUILocale("enUS")`, then open `/tweaks`. The main window updates its translated labels each time it opens. The option-change messages use the active language immediately. Use `"deDE"` to switch back. Reloading returns to German. The selection writes no saved variable and adds no slash command.

`GetUIString` falls back to German when the English entry is absent. Fully unknown keys return an explicit caller-supplied fallback or the key itself. Configuration popup text, binding display names, slash help, and messages from individual gameplay modules remain German during Phase 1.

### Behavior to preserve

- The addon compartment and `/tweaks` open the current settings window. Existing slash subcommands and their accepted arguments stay as they were.
- A toggle writes the existing key and invokes its existing callback. The registry does not own defaults, migrations, or gameplay state.
- The timer previews, FarmHUD controls, loot receipt control, and screenshot settings keep their current popup behavior and lifecycle.
- The screenshot binding keeps the same WoW action ID, conflict checks, combat restriction, alternate shortcuts, and rollback path. The current binding IDs and saved position, timer, and capture data formats stay in place.

## Next interface

Use the registry's categories in a Blizzard-native sidebar. The content pane will show a scrollable list of toggles for the selected category. Use the existing `InputBoxTemplate` for the text field above the list and check `UIPanelScrollFrameTemplate` as a candidate for the content pane. Both need in-client layout and input testing. The edit box filters localized labels through the same registry. Search results should keep the selected category visible, and clearing the search should restore the prior list and scroll position. Show a short empty state when no tweaks match.

Selecting a tweak's settings should open its page in the content pane. Keep a clear way back to the enclosing category. Move each page separately and preserve its preview and key-capture cleanup when the page is left. Check both locales at low UI scale in the client before replacing the current window.
