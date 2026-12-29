# Bella's Chat Settings 3.4.3

`BellaChatSettings/` is the complete, installable addon source. Read the included README for install, update, migration and usage details. The Lua runtime, TOCs (including all supported client interface declarations), and TGA assets are unchanged from the last approved build. The source package includes a copy of the GNU General Public License v3; proposed license is GPL-3.0-only.

## Building and testing
From this directory, use `texlua tests/test.lua` (Lua 5.3-compatible LuaTeX interpreter). These synthetic tests cover addon initialization, native settings menu entry point, callbacks, profile migration, color and alpha changes, native Combat Log isolation, and cross-character profile behavior. They do not require a live game client. `zip -r BellaChatSettings-v3.4.3.zip BellaChatSettings` creates the install archive. Do not package test scripts or logo source in the install directory.

The distinct chat bubble `Icon.tga` is an editable, original raster asset. `BellaMoonStars.tga` is the existing approved suite emblem; the matching original PNG and editable project logo SVG are under `art/`. `python art/build_logo.py` renders the listing icon using Inkscape and Pillow. These tools are only required to regenerate the listing art, not to install the addon.

## Attribution and scope
Original Lua code and original suite art created for Bella's Forge, using Blizzard's public client UI API; no third-party library code, Blizzard source files, extracted game textures, or font files are distributed. The installed game supplies its own native UI templates, game fonts and API. Optional `BellaChatSetup` is the former version of this addon, not a third-party dependency. No account data, SavedVariables files, portraits, character names, or chat logs are included.
