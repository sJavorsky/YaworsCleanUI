# Changelog

## 1.5.3 - 2026-12-26

### Added

- **Profiles**: save different settings under different names and choose one for each character, on the addon's main settings page. Your current settings become the Common profile, which every character uses until you switch it. You can create a profile from default values or a copy of another one, and rename, reset or delete it any time.

### Fixed

- Profile dropdowns no longer taint Blizzard's settings on load. The taint blocked mouse clicks on action bars and broke Edit Mode.
- Point class resources now use the player frame's new layout from patch 12.1.0. With the feature off, druid combo points and monk chi sat at the top of the screen instead of under the portrait.
- The Ebon Might bar now reads its value from Blizzard's own bar, because addons can't read the buff in combat. The bar dropped to 0 during fights.
- The Ebon Might bar's fancy texture now always uses Blizzard's high-resolution version. It looked pixelated before.
- Bar class resources now hide in vehicles that replace the player frame. They stayed on screen while Blizzard's own resources disappeared.

## 1.4.0 - 2026-11-17

### Added

- **WoW Forever**: the addon now loads on Forever with a smaller set of features: hide loot window, hide bag icons, Battle.net toast and cursor position. Cursor position uses one set of settings for every role there.

## 1.3.0 - 2026-11-09

### Added

- **Cursor position**: settings can now be separate for each role. A new dropdown at the top of the page switches between Common, with one set for every role, and Role specific, with separate settings for melee, range, tank and healer. The ring switches automatically with your specialization, and your current settings carry over to every role.

### Changed

- The cursor trackers and the point and bar class resources are now off by default for new installs and after pressing Defaults. Your saved settings stay as they are.

## 1.2.3 - 2026-11-01

### Changed

- New versions are now built and uploaded to CurseForge automatically. The addon itself is unchanged.
- Releases are now tagged automatically.

### Fixed

- A release bug kept version 1.2.1 from reaching CurseForge.

## 1.1.0 - 2026-10-31

### Added

- **Move UI elements**: a preview circle for placing the queue eye
- **Point and bar class resources**: an Enable switch on each page that turns all of its resources on or off at once
- **Cursor position**: a single-color ring as an alternative to the two-tone ring, with its own color and width
- **Cursor position**: the inner and outer trackers can each be turned off

### Changed

- **Player position**: the Manual offset checkbox is now a Position dropdown (Dynamic or Manual). Offset sliders only show in Manual mode. Your previous choice carries over.
- Previews are now buttons instead of checkboxes and turn off when you close the options
- Settings pages are tidier: class checkboxes, cross styling and ring sections are grouped under headers, and options for turned-off parts are hidden

## 1.0.0 - 2026-10-11

First public release.

### Added

- **Hide UI elements**: hide the loot window, bag icons and the player frame's group indicator
- **Move UI elements**: move the queue eye onto the minimap, and move the Battle.net toast anywhere with a placement preview
- **Filter chat**: mute the "You have learned/unlearned" spam when swapping talent loadouts
- **Point class resources**: move runes, combo points, essence, chi, soul shards, arcane charges and holy power to screen center, with shared offset and scale
- **Bar class resources**: custom center-screen bars for rage, energy, focus, fury, runic power, insanity, maelstrom, astral power, Ebon Might and Soul Fragments, with optional spec-flavored textures
- **Player position**: a cross marking your character at screen center that follows camera zoom, with optional combat-only mode
- **Cursor position**: a two-ring circle following the cursor, with radial trackers for spell casts and the global cooldown
