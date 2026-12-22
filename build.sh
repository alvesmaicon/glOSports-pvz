#!/usr/bin/env bash
# Plants vs. Zombies for goodluckOS, without the game: PvZ-PortMaster's engine for armhf.
#   ./build.sh               the engine, out/pvz/pvz-portable
#   ./build.sh start         runs it under qemu-arm on Xvfb for 20 s with game/ (main.pak, properties/), or with
#                            no data; log and screenshot in out/start
# Runs in the glosports-pvz image (Dockerfile); sources and build trees stay in the pvz-work volume.
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
IMAGE=glosports-pvz

if [ ! -f /.dockerenv ]; then
    docker image inspect $IMAGE >/dev/null 2>&1 || docker build -t $IMAGE "$HERE"
    exec docker run --rm -i -v "$HERE:/repo" -v pvz-work:/work $IMAGE /repo/build.sh "$@"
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
OPENMPT_SHA=8cb9e1952fa7dc362a31cce97a6c4586de22edf042de427121a8d4919d77e724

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

# libopenmpt for the .mo3 music, with its own MP3, Vorbis and zlib code
build_openmpt() {
    [ -f "$PFX/openmpt-$OPENMPT" ] && return
    tarball openmpt "https://lib.openmpt.org/files/libopenmpt/src/libopenmpt-$OPENMPT+release.autotools.tar.gz" $OPENMPT_SHA
    (cd "$SRC/openmpt" && ./configure --host=arm-linux-gnueabihf --prefix="$PFX" \
        --disable-shared --enable-static --disable-openmpt123 --disable-examples --disable-tests --disable-doxygen-doc \
        --without-zlib --without-mpg123 --without-ogg --without-vorbis --without-vorbisfile --without-portaudio \
        --without-portaudiocpp --without-sndfile --without-flac --without-pulseaudio --without-sdl2 \
        CFLAGS="$ARMFLAGS" CXXFLAGS="$ARMFLAGS" && make -j3 install) > "$BLD/openmpt.log" 2>&1
    touch "$PFX/openmpt-$OPENMPT"
}

fetch_pvz() {
    [ -d "$SRC/pvz/.git" ] || git init -q "$SRC/pvz"
    git -C "$SRC/pvz" cat-file -e $PVZ 2>/dev/null ||
        git -C "$SRC/pvz" fetch -q --depth 1 https://github.com/nullptr97j/PvZ-PortMaster $PVZ
    git -C "$SRC/pvz" checkout -q $PVZ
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
    for _ in $(seq 20); do kill -0 $game 2>/dev/null && sleep 1; done
    DISPLAY=:9 import -window root "$o/screen.png"
    if kill -9 $game 2>/dev/null; then echo "still running after 20 s"; else wait $game || echo "exit code $?"; fi
    kill $xvfb
    tail -n 30 "$o/game.log"
}

case "${1:-game}" in
    game) game ;;
    start) start ;;
    *) sed -n '2,7p' "$0"; exit 1 ;;
esac
