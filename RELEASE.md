*Plants vs. Zombies: Game of the Year Edition* (2009) for goodluckOS, as an app for its App Installer or to install by hand. The zip is an engine, [PvZ-PortMaster](https://github.com/nullptr97j/PvZ-PortMaster), with nothing of the game in it: it plays your own copy, bought on [Steam](https://store.steampowered.com/app/3590/).

**This is a first release, so expect bugs.** It was played up to level 1-8 only, on a GA36-MB (Allwinner A33), where it runs at about 55 FPS. The rest of the adventure, the mini-games, the puzzles and survival have not been tried, nor has any other console. If something breaks, please open an issue with the level and the file `HOME/logs/pvz.log`.

### The game's files

You need `main.pak` and the `properties` folder from your copy of the GOTY Edition.

- **Windows:** in Steam, right-click the game, Manage, Browse local files. Both are in that folder. This port was not tested with the Windows files, but its engine supports them.
- **Mac:** in the same place, right-click `Plants vs. Zombies.app`, Show Package Contents, then `Contents/Resources`. This is the version it was tested with (1.0.41).

Steam has no Linux version of the game.

### Installing

1. **The game's files.** Create a folder named `pvz` in the console's HOME (over USB, or with the card in a card reader) and copy `main.pak` and `properties` into it, so that there is `HOME/pvz/main.pak` and `HOME/pvz/properties`.
2. **The app.** Copy `PlantsVsZombies-*.zip` to the `apps` folder of HOME and install it with the App Installer. Without the App Installer, see below.
3. **Open Plants vs. Zombies** in the launcher, among the games. If it goes straight back to the launcher, the files of step 1 are not in the right place.

**Without the App Installer** (goodluckOS 0.1.0 has none): unzip `PlantsVsZombies-*.zip` into the `apps` folder of HOME, so that there is `HOME/apps/PlantsVsZombies/pvz.sh` (some unzip tools add a folder named after the zip in between: move `PlantsVsZombies` up if so). Open `HOME/apps.puppy` in a plain text editor, add these lines at the end, save it and restart the console, since the launcher reads that file when it starts.

```ini
[ENTRY]
CATEGORY=Games
NAME=Plants vs. Zombies
COMMAND=cd /home/player/apps/PlantsVsZombies && exec sh pvz.sh
ICON=/home/player/apps/PlantsVsZombies/icon.png
```

### Playing

| Button | Action |
| --- | --- |
| D-pad, stick | Move the cursor |
| A | Click, plant, collect |
| B | Take the shovel (then A on a plant digs it up) |
| L1, R1 | Previous and next seed packet |
| X | Whack a Zombie's mallet, the Slot Machine's lever |
| Start, Select | Menu (pauses the level) |

During a level the cursor stays on the lawn, so the shovel and the seed packets are on the buttons. Saves are in `HOME/.config/pvz`: updates and uninstalls of the app keep them.

How to build it, and the credits: [README](https://github.com/alvesmaicon/glOSports-pvz#readme).
