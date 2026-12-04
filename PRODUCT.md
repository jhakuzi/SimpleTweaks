# Product

<!-- impeccable:product-schema 1 -->

## Platform

In-game World of Warcraft: Forever addon. The addon runs in the client's Lua and FrameXML environment and targets interface `16001`.

## Users and purpose

WoW Forever players use SimpleTweaks to adjust individual parts of the existing game interface and play experience. They open settings through `/tweaks` or the addon compartment. Settings apply immediately where supported and persist in `SimpleTweaksDB`.

## Constraints

- The settings overhaul preserves gameplay behavior, callbacks, keybindings, slash commands, and existing saved data.
- Blizzard supplies the settings interface's templates, textures, fonts, and control behavior.
- German is the default language for the settings interface. English is optional for localized text.
- The main window contains settings pages for both timers, FarmHUD, instant loot, screenshots, and the emote wheel. The Vista history and copy utilities remain separate.
