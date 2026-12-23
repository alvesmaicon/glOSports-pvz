#!/usr/bin/env bash
# Plants vs. Zombies for goodluckOS, without the game: PvZ-PortMaster's engine for armhf.
#   ./build.sh               the engine, out/pvz/pvz-portable
#   ./build.sh app           the App Installer's zip, out/PlantsVsZombies-<version>.zip (APP_VERSION, or git's)
#   ./build.sh start         runs it under qemu-arm on Xvfb up to its title screen, with game/ (main.pak,
#                            properties/); log and screenshot in out/start
# Runs in the glosports-pvz image (Dockerfile); sources and build trees stay in the pvz-work volume.
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
IMAGE=glosports-pvz

if [ ! -f /.dockerenv ]; then
    docker image inspect $IMAGE >/dev/null 2>&1 || docker build -t $IMAGE "$HERE"
    # the image has no git identity for this folder
    export APP_VERSION=${APP_VERSION:-$(git -C "$HERE" describe --tags --always --dirty)}
    exec docker run --rm -i -v "$HERE:/repo" -v pvz-work:/work -e APP_VERSION $IMAGE /repo/build.sh "$@"
fi

SRC=/work/src
BLD=/work/build
PFX=/work/prefix
OUT=/repo/out
P=$OUT/pvz
ARMFLAGS="-O2 -march=armv7-a -mtune=cortex-a7 -mfpu=neon-vfpv4 -mfloat-abi=hard"
PVZ=0aace1ee3b08e4ff04b4894ceec5e15f0c81b7b7
SDL=3.4.22
SDL_SHA=60311d7eb782ba4db8dcf29c01c25e04071973a464a31dd96016dcdbe3ec9427
MIXER=3.2.6
MIXER_SHA=21ae2d101350e0aae075383c01a51aa5a66f18bf87181fd83df1707926b50569
OPENMPT=0.8.11
OPENMPT_SHA=ae4066f3b1d2d1dd7989d6cefd94a01a3b4c4ef486a534e4bdb3a70eaad755ca

# A source tarball with a pinned hash, unpacked once into $SRC/<name>
tarball() {
    [ -d "$SRC/$1" ] && return
    curl -fsSL -o "$SRC/$1.tar.gz" "$2"
    echo "$3  $SRC/$1.tar.gz" | sha256sum -c --quiet
    mkdir "$SRC/$1.new"
    tar -xzf "$SRC/$1.tar.gz" -C "$SRC/$1.new" --strip-components=1
    mv "$SRC/$1.new" "$SRC/$1"
    rm "$SRC/$1.tar.gz"
}

toolchain() {
    cat > "$BLD/armhf.cmake" <<'EOT'
set(CMAKE_SYSTEM_NAME Linux)
set(CMAKE_SYSTEM_PROCESSOR arm)
set(CMAKE_C_COMPILER arm-linux-gnueabihf-gcc)
set(CMAKE_CXX_COMPILER arm-linux-gnueabihf-g++)
set(CMAKE_LIBRARY_ARCHITECTURE arm-linux-gnueabihf)
set(CMAKE_FIND_ROOT_PATH /usr/arm-linux-gnueabihf)
set(ENV{PKG_CONFIG_LIBDIR} /usr/lib/arm-linux-gnueabihf/pkgconfig:/usr/share/pkgconfig)
EOT
}

cm() {
    local name=$1
    shift
    cmake -S "$SRC/$name" -B "$BLD/$name" -G Ninja -DCMAKE_TOOLCHAIN_FILE="$BLD/armhf.cmake" \
        -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_FLAGS="$ARMFLAGS" -DCMAKE_CXX_FLAGS="$ARMFLAGS" \
        -DCMAKE_PREFIX_PATH="$PFX" -DCMAKE_INSTALL_PREFIX="$PFX" "$@" > "$BLD/$name.cmake.log" 2>&1
}

# SDL3 for the console's screen (KMS), ALSA and udev, and X11 for the runs here; the console's libraries open at run time
build_sdl() {
    [ -f "$PFX/sdl-$SDL" ] && return
    tarball sdl https://github.com/libsdl-org/SDL/releases/download/release-$SDL/SDL3-$SDL.tar.gz $SDL_SHA
    cm sdl -DSDL_SHARED=OFF -DSDL_STATIC=ON -DSDL_TESTS=OFF -DSDL_EXAMPLES=OFF -DSDL_WAYLAND=OFF -DSDL_KMSDRM=ON \
        -DSDL_PIPEWIRE=OFF -DSDL_PULSEAUDIO=OFF -DSDL_JACK=OFF -DSDL_SNDIO=OFF -DSDL_VULKAN=OFF -DSDL_CAMERA=OFF \
        -DSDL_X11_XTEST=OFF -DSDL_X11_XSCRNSAVER=OFF
    ninja -C "$BLD/sdl" install > "$BLD/sdl.log" 2>&1
    touch "$PFX/sdl-$SDL"
}

# SDL3_mixer with its own Ogg and MP3 decoders
build_mixer() {
    [ -f "$PFX/mixer-$MIXER" ] && return
    tarball mixer https://github.com/libsdl-org/SDL_mixer/releases/download/release-$MIXER/SDL3_mixer-$MIXER.tar.gz $MIXER_SHA
    cm mixer -DBUILD_SHARED_LIBS=OFF -DSDLMIXER_VENDORED=OFF -DSDLMIXER_TESTS=OFF -DSDLMIXER_EXAMPLES=OFF \
        -DSDLMIXER_FLAC=OFF -DSDLMIXER_GME=OFF -DSDLMIXER_MOD=OFF -DSDLMIXER_MP3_MPG123=OFF -DSDLMIXER_MIDI=OFF \
        -DSDLMIXER_OPUS=OFF -DSDLMIXER_VORBIS_VORBISFILE=OFF -DSDLMIXER_WAVPACK=OFF
    ninja -C "$BLD/mixer" install > "$BLD/mixer.log" 2>&1
    touch "$PFX/mixer-$MIXER"
}

# libopenmpt for the .mo3 music; only its makefile package carries the MP3 and Vorbis decoders the samples need
build_openmpt() {
    [ -f "$PFX/openmpt-$OPENMPT-makefile" ] && return
    tarball openmpt-mk "https://lib.openmpt.org/files/libopenmpt/src/libopenmpt-$OPENMPT+release.makefile.tar.gz" $OPENMPT_SHA
    make -C "$SRC/openmpt-mk" -j3 CONFIG=gcc TOOLCHAIN_PREFIX=arm-linux-gnueabihf- \
        CC=arm-linux-gnueabihf-gcc CXX=arm-linux-gnueabihf-g++ LD=arm-linux-gnueabihf-g++ AR=arm-linux-gnueabihf-ar \
        CFLAGS="$ARMFLAGS" CXXFLAGS="$ARMFLAGS" SHARED_LIB=0 STATIC_LIB=1 EXAMPLES=0 OPENMPT123=0 TEST=0 \
        NO_ZLIB=1 NO_MPG123=1 NO_OGG=1 NO_VORBIS=1 NO_VORBISFILE=1 NO_PORTAUDIO=1 NO_PORTAUDIOCPP=1 \
        NO_PULSEAUDIO=1 NO_SDL2=1 NO_FLAC=1 NO_SNDFILE=1 bin/libopenmpt.a > "$BLD/openmpt.log" 2>&1
    mkdir -p "$PFX/lib" "$PFX/include/libopenmpt"
    # SDL3_mixer carries stb_vorbis too: rename libopenmpt's copy
    arm-linux-gnueabihf-nm -g --defined-only "$SRC/openmpt-mk/bin/libopenmpt.a" 2>/dev/null |
        awk '$3 ~ /^stb_vorbis_/ { print $3, "openmpt_" $3 }' | sort -u > "$BLD/openmpt.syms"
    arm-linux-gnueabihf-objcopy --redefine-syms="$BLD/openmpt.syms" "$SRC/openmpt-mk/bin/libopenmpt.a" "$PFX/lib/libopenmpt.a"
    cp "$SRC"/openmpt-mk/libopenmpt/*.h "$PFX/include/libopenmpt/"
    touch "$PFX/openmpt-$OPENMPT-makefile"
}

# The engine at its pinned commit with patches/ on top, touched only when either changes
fetch_pvz() {
    local want
    want="$PVZ $(cat /repo/patches/*.patch | sha256sum)"
    [ "$(cat "$SRC/pvz.stamp" 2>/dev/null)" = "$want" ] && return
    [ -d "$SRC/pvz/.git" ] || git init -q "$SRC/pvz"
    git -C "$SRC/pvz" cat-file -e $PVZ 2>/dev/null ||
        git -C "$SRC/pvz" fetch -q --depth 1 https://github.com/nullptr97j/PvZ-PortMaster $PVZ
    git -C "$SRC/pvz" checkout -q -f $PVZ
    git -C "$SRC/pvz" apply /repo/patches/*.patch
    echo "$want" > "$SRC/pvz.stamp"
}

build_pvz() {
    cm pvz -DLOW_MEMORY=ON -DOPENMPT_LIBRARY="$PFX/lib/libopenmpt.a" -DOPENMPT_INCLUDE_DIR="$PFX/include" \
        -DCMAKE_INTERPROCEDURAL_OPTIMIZATION=ON \
        -DCMAKE_EXE_LINKER_FLAGS="-static-libstdc++ -static-libgcc -Wl,--gc-sections"
    ninja -C "$BLD/pvz" > "$BLD/pvz.log" 2>&1
    arm-linux-gnueabihf-strip -o "$P/pvz-portable" "$BLD/pvz/pvz-portable"
}

game() {
    local sdl mpt pvz failed=
    mkdir -p "$SRC" "$BLD" "$PFX" "$P"
    toolchain
    (build_sdl; build_mixer) & sdl=$!
    build_openmpt & mpt=$!
    fetch_pvz & pvz=$!
    wait $sdl || failed="$failed sdl/mixer"
    wait $mpt || failed="$failed openmpt"
    wait $pvz || failed="$failed pvz-source"
    [ -z "$failed" ] || { echo "failed:$failed" >&2; tail -n 25 "$BLD"/*.log >&2; exit 1; }
    build_pvz & pvz=$!
    wait $pvz || { grep -nE 'error|Error|undefined' "$BLD/pvz.cmake.log" "$BLD/pvz.log" | head -40 >&2; exit 1; }
    file "$P/pvz-portable"
    ls -l "$P/pvz-portable"
    arm-linux-gnueabihf-readelf -d "$P/pvz-portable" | grep NEEDED
    echo "newest glibc: $(arm-linux-gnueabihf-objdump -T "$P/pvz-portable" | grep -oE 'GLIBC_[0-9.]+' | sort -uV | tail -1)"
}

# The App Installer's zip: the engine and app/, with the licenses of what it carries, and nothing of the game
app() {
    local a=$OUT/app/PlantsVsZombies zip=$OUT/PlantsVsZombies-$APP_VERSION.zip
    game
    rm -rf "$a"
    mkdir -p "$a/licenses"
    cp -r /repo/app/. "$a/"
    cp "$P/pvz-portable" "$a/"
    # the first start's screen, on the console's own SDL2, and the check of the player's main.pak
    arm-linux-gnueabihf-gcc $ARMFLAGS -Wall -D_REENTRANT $(arm-linux-gnueabihf-pkg-config --cflags sdl2) \
        /repo/native/setup.c -o "$a/setup" -lSDL2 -lSDL2_ttf -s
    arm-linux-gnueabihf-gcc $ARMFLAGS -Wall -Wextra /repo/native/pakcheck.c -o "$a/pakcheck" -s
    cp /repo/licenses/OFL.PixelifySans.txt "$a/licenses/"
    sed -i "s/@VERSION@/$APP_VERSION/" "$a/app.puppy"
    cp /repo/LICENSE "$a/licenses/LGPL-3.0.txt"
    cp /repo/COPYING "$a/licenses/GPL-3.0.txt"
    cp "$SRC/pvz/src/SexyAppFramework/LICENSE" "$a/licenses/PopCapFramework.txt"
    cp "$SRC/sdl/LICENSE.txt" "$a/licenses/SDL3.txt"
    cp "$SRC/mixer/LICENSE.txt" "$a/licenses/SDL3_mixer.txt"
    cp "$SRC/openmpt-mk/LICENSE" "$a/licenses/libopenmpt.txt"
    {
        echo "pvz-portable is PvZ-PortMaster $PVZ with the patches of glOSports-pvz:"
        echo "https://github.com/nullptr97j/PvZ-PortMaster/tree/$PVZ"
        echo "It carries SDL $SDL, SDL_mixer $MIXER and libopenmpt $OPENMPT, unmodified."
    } > "$a/licenses/SOURCES.txt"
    rm -f "$zip"
    (cd "$OUT/app" && zip -q -r -9 "$zip" PlantsVsZombies)
    ls -l "$zip"
}

start() {
    local o=$OUT/start xvfb game res=/repo/game
    [ -f $res/main.pak ] || res=$P
    rm -rf "$o"
    mkdir -p "$o/save"
    Xvfb :9 -screen 0 640x480x24 -nolisten tcp 2>/dev/null &
    xvfb=$!
    sleep 1
    (DISPLAY=:9 SDL_VIDEODRIVER=x11 SDL_AUDIODRIVER=dummy IS_PORTMASTER=1 QEMU_LD_PREFIX=/ \
        exec qemu-arm "$P/pvz-portable" -resdir=$res -savedir="$o/save" > "$o/game.log" 2>&1) &
    game=$!
    # no window manager here to make it full screen: size the window like the console's screen
    for _ in $(seq 40); do
        kill -0 $game 2>/dev/null && ! grep -q 'Resource Loading Time' "$o/game.log" && sleep 1
    done
    DISPLAY=:9 xdotool search --onlyvisible --name . windowmove 0 0 windowsize 640 480 || true
    sleep 3
    DISPLAY=:9 import -window root "$o/screen.png"
    if kill -9 $game 2>/dev/null; then echo "still running"; else wait $game || echo "exit code $?"; fi
    kill $xvfb
    tail -n 30 "$o/game.log"
}

case "${1:-game}" in
    game) game ;;
    app) app ;;
    start) start ;;
    *) sed -n '2,8p' "$0"; exit 1 ;;
esac
