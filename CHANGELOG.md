# Changelog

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
