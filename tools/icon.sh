# The app's launcher icon (240 x 160): PvZ-PortMaster's logo on a lawn's green. Run in the build image, with the engine's
# source in /work.
set -e
convert -size 240x160 gradient:'#7cc6f2'-'#3f9b2c' \
  \( /work/src/pvz/icon.png -trim +repage -resize 212x148 \) -gravity center -composite \
  -strip -depth 8 PNG24:/repo/app/icon.png
