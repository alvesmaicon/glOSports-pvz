# Plants vs. Zombies for goodluckOS

The engine of *Plants vs. Zombies: Game of the Year Edition* for goodluckOS's handhelds (32-bit ARM, GLES 2): [PvZ-PortMaster](https://github.com/nullptr97j/PvZ-PortMaster), the controller fork of [PvZ-Portable](https://github.com/wszqkzqk/PvZ-Portable), built for armhf with SDL3, SDL3_mixer and libopenmpt inside.

Work in progress: it builds and starts, and has not run on a console yet. There is no App Installer package.

The game is not here: it needs `main.pak` and the `properties/` folder from your own copy (Steam or EA).

## Building

```
./build.sh          # out/pvz/pvz-portable
./build.sh start    # runs it under qemu-arm for 20 s, with main.pak and properties/ in game/
```

It needs Docker. The versions it builds are pinned at the top of `build.sh`.

## License

LGPL-3.0-or-later, like the engine (`LICENSE`, `COPYING`). *Plants vs. Zombies* belongs to PopCap Games and Electronic Arts.
