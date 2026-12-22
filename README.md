# Plants vs. Zombies for goodluckOS

The engine of *Plants vs. Zombies: Game of the Year Edition* for goodluckOS's handhelds (32-bit ARM, GLES 2): [PvZ-PortMaster](https://github.com/nullptr97j/PvZ-PortMaster), the controller fork of [PvZ-Portable](https://github.com/wszqkzqk/PvZ-Portable), built for armhf with SDL3, SDL3_mixer and libopenmpt inside.

Work in progress: under qemu-arm it plays the first level, with sound and saves. It has not run on a console yet.

## The game's files

The game is not here: it needs `main.pak` and the `properties/` folder from your own copy of the GOTY Edition (Steam or EA), in `HOME/pvz`. Steam's Mac version (1.0.41) works; both are inside `Plants vs. Zombies.app/Contents/Resources`.

Saves are in `HOME/.config/pvz`, the log in `HOME/logs/pvz.log`.

## Building

```
./build.sh          # the engine, out/pvz/pvz-portable
./build.sh app      # the App Installer's zip, out/PlantsVsZombies-<version>.zip
./build.sh start    # runs it under qemu-arm up to the title screen, with main.pak and properties/ in game/
```

It needs Docker. The versions it builds are pinned at the top of `build.sh`; `patches/` has the changes to the engine.

## License

LGPL-3.0-or-later, like the engine (`LICENSE`, `COPYING`). *Plants vs. Zombies* belongs to PopCap Games and Electronic Arts.
