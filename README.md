# Plants vs. Zombies for goodluckOS

The engine of *Plants vs. Zombies: Game of the Year Edition* for goodluckOS's handhelds (32-bit ARM, GLES 2): [PvZ-PortMaster](https://github.com/nullptr97j/PvZ-PortMaster), the controller fork of [PvZ-Portable](https://github.com/wszqkzqk/PvZ-Portable), built for armhf with SDL3, SDL3_mixer and libopenmpt inside.

It runs at about 55 FPS on the GA36-MB (Allwinner A33) and runs on the R36S (RK3326) too, played up to level 2-9 so far. The zip and how to install it are in the [releases](https://github.com/alvesmaicon/glOSports-pvz/releases).

## The game's files

The game is not here: it needs `main.pak` and the `properties/` folder from your own copy of the GOTY Edition (Steam or EA), anywhere in HOME: the first start copies them to `HOME/pvz` (`app/pvz.sh`, with the screen in `native/setup.c` and the check of `main.pak` in `native/pakcheck.c`). It was tested with Steam's Mac version (1.0.41), which has both inside `Plants vs. Zombies.app/Contents/Resources`. In the Windows version they are in the game's folder; the engine supports it, but this port was not tested with it.

## Controls

| Button | Action |
| --- | --- |
| D-pad, stick | Move the cursor |
| A | Click, plant, collect |
| B | Take the shovel (then A on a plant digs it up); in the Zen Garden, back to the main menu |
| L1, R1 | Previous and next seed packet, or Zen Garden tool |
| X | The Zen Garden's shop, Last Stand's Start Onslaught, Whack a Zombie's mallet, the Slot Machine's lever |
| Start, Select | Menu (pauses the level) |

With goodluckOS's Confirm button set to B, A and B trade places; the letters on the screen follow it.

Saves are in `HOME/.config/pvz`, the log in `HOME/logs/pvz.log`.

## Building

```
./build.sh          # the engine, out/pvz/pvz-portable
./build.sh app      # the App Installer's zip, out/PlantsVsZombies-<version>.zip
./build.sh start    # runs it under qemu-arm up to the title screen, with main.pak and properties/ in game/
```

It needs Docker. The versions it builds are pinned at the top of `build.sh`; `patches/` has the changes to the engine.

## License

LGPL-3.0-or-later, like the engine (`LICENSE`, `COPYING`). The first start's font is Pixelify Sans (OFL, `licenses/`), and the icon is PvZ-PortMaster's logo. *Plants vs. Zombies* belongs to PopCap Games and Electronic Arts.
