# Cleaner Hotbar - source

Dark glass HUD for Minecraft 1.21.11: hotbar, selected slot, offhand slot, XP bar,
jump bar, hearts, food, armor and air bubbles. Made to match
[Cleaner Menus](https://github.com/sheffi2/Cleaner-menus-texture-pack).

Every texture is drawn from code, so no Minecraft files are needed or included.

## Files

- `build.ps1` draws the hotbar, selection, offhand, XP, jump and locator bar sprites and writes `pack.mcmeta`.
- `icons.ps1` draws the hearts, food, armor and air icons.
- `icon.ps1` draws `icon.png` and `pack.png`.

## Building

Windows PowerShell 5.1 is enough; nothing else needs to be installed.

    powershell -ExecutionPolicy Bypass -File build.ps1 -Out .\pack
    powershell -ExecutionPolicy Bypass -File icons.ps1 -Out .\pack
    powershell -ExecutionPolicy Bypass -File icon.ps1 -Out .\pack

Delete `pack\icon.png`, then zip the contents of `pack` (so `pack.mcmeta` is at the top of the zip).

## License

MIT
