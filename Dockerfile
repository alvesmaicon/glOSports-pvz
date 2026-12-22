# The build image: Debian with the armhf cross compiler and the libraries SDL3 looks for (armhf), SDL2_ttf for the
# first start's screen, qemu-arm and Xvfb to run the game here. The same packages as glOSports-vanillaconquer: one layer.
FROM debian:trixie

RUN dpkg --add-architecture armhf && apt-get update && apt-get install -y --no-install-recommends \
    crossbuild-essential-armhf pkg-config git ca-certificates curl file zip unzip cmake ninja-build \
    qemu-user xvfb imagemagick xdotool \
    libsdl2-dev:armhf libsdl2-ttf-dev:armhf libasound2-dev:armhf libmbedtls-dev:armhf \
    && rm -rf /var/lib/apt/lists/*

# libopenmpt builds with autotools
RUN apt-get update && apt-get install -y --no-install-recommends make && rm -rf /var/lib/apt/lists/*

WORKDIR /repo
