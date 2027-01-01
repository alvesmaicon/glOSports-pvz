*Plants vs. Zombies: Game of the Year Edition* (2009) for goodluckOS, as an app for its App Installer or to install by hand. The zip is an engine, [PvZ-PortMaster](https://github.com/nullptr97j/PvZ-PortMaster), with nothing of the game in it: it plays your own copy, bought on [Steam](https://store.steampowered.com/app/3590/).

**New in this release:** the Zen Garden shows which buttons open the shop (X) and go back to the main menu, which the cursor can't reach, and its tutorial says to press X. Last Stand's Start Onslaught and the Tree of Wisdom's shop show theirs too. Start and Select now open the menu in the garden, where they did nothing, and the shovel's hint names the right button when goodluckOS's Confirm button is set to B. To update, install the new zip over the old one: the game's files and the saves stay.

**It is still an early release, so expect bugs.** It was played up to level 5-5 only, on a GA36-MB (Allwinner A33), where it runs at about 55 FPS, and on an R36S (RK3326); a player reported that it runs well on an A23 too. The rest of the adventure, the mini-games, the puzzles and survival have not been tried, nor has any other console. If something breaks, please open an issue with the level and the file `HOME/logs/pvz.log`.

### The game's files

You need `main.pak` and the `properties` folder from your copy of the GOTY Edition.

- **Windows:** in Steam, right-click the game, Manage, Browse local files. Both are in that folder. This port was not tested with the Windows files, but its engine supports them.
- **Mac:** in the same place, right-click `Plants vs. Zombies.app`, Show Package Contents, then `Contents/Resources`. This is the version it was tested with (1.0.41).

Steam has no Linux version of the game.

### Installing

1. **The game's files.** Copy `main.pak` and `properties`, side by side, to the console's HOME (over USB, or with the card in a card reader). Any folder will do, except `apps`; the whole game's folder works too.
2. **The app.** Copy `PlantsVsZombies-*.zip` to the `apps` folder of HOME and install it with the App Installer. Without the App Installer, see below.
3. **Open Plants vs. Zombies** in the launcher, among the games. The first time, a screen shows it copying the game to `HOME/pvz` (about 45 MB), or says what is missing. The files of step 1 can then be deleted, unless `HOME/pvz` is where you put them.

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
| B | Take the shovel (then A on a plant digs it up); in the Zen Garden, back to the main menu |
| L1, R1 | Previous and next seed packet, or Zen Garden tool |
| X | The Zen Garden's shop, Last Stand's Start Onslaught, Whack a Zombie's mallet, the Slot Machine's lever |
| Start, Select | Menu (pauses the level) |

With goodluckOS's Confirm button set to B, A and B trade places; the letters on the screen follow it.

During a level the cursor stays on the lawn, so the shovel and the seed packets are on the buttons. Saves are in `HOME/.config/pvz`: updates and uninstalls of the app keep them.

How to build it, and the credits: [README](https://github.com/alvesmaicon/glOSports-pvz#readme).
