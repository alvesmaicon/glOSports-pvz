#!/bin/sh
# Plants vs. Zombies on PvZ-PortMaster, the App Installer's app. Its first start looks in HOME for the player's own
# copy of the game (main.pak and properties/, in any folder) and copies it to HOME/pvz. Saves: HOME/.config/pvz.
# Log: HOME/logs/pvz.log.
HOME=${HOME:-/home/player}
app=$(cd "$(dirname "$0")" && pwd)
data=$HOME/pvz
conf=$HOME/.config/pvz
log=$HOME/logs/pvz.log
mkdir -p "$conf" "$HOME/logs"

# the Portuguese is here, not in goodluckOS's pt-BR.lang, so that the app brings its messages' translation
LANGUAGE=$(sed -n 's/^language=//p' "$HOME/.config/puppy/settings" 2>/dev/null | tail -n 1)
translate() {
    [ "$LANGUAGE" = pt-BR ] || return 0
    awk -v key="$1" 'index($0, key " = ") == 1 { print substr($0, length(key) + 4); exit }' <<'LANG'
Getting the game ready = Preparando o jogo
Looking for Plants vs. Zombies in HOME = Procurando o Plants vs. Zombies na HOME
The game was not found. = O jogo não foi encontrado.
Buy Plants vs. Zombies GOTY Edition on Steam, for Windows or Mac, and open the game's folder on the computer: Manage, Browse local files. = Compre o Plants vs. Zombies GOTY Edition na Steam, para Windows ou Mac, e abra a pasta do jogo no computador: Gerenciar, Explorar arquivos locais.
Copy main.pak and the properties folder from there to a folder in HOME, then open this again. On a Mac they are inside the app, in Contents/Resources. = Copie de lá o main.pak e a pasta properties para uma pasta na HOME e abra aqui de novo. No Mac eles ficam dentro do app, em Contents/Resources.
%s is not whole: copy it again = %s está incompleto: copie de novo
%s is from an older release: the game must be the GOTY Edition = %s é de uma versão antiga: o jogo precisa ser a GOTY Edition
%s is not from Plants vs. Zombies for Windows or Mac = %s não é do Plants vs. Zombies de Windows ou Mac
The properties folder is missing: copy it from the game's folder to the same place as %s = Falta a pasta properties: copie da pasta do jogo para o mesmo lugar que %s
Not enough room in HOME: %s MB free, %s MB needed = Falta espaço na HOME: %s MB livres, %s MB necessários
Copying the game = Copiando o jogo
The game could not be copied = Não deu para copiar o jogo
%s isn't needed any more and can be deleted = %s não é mais necessário e pode ser apagado
Ready: starting the game = Pronto: abrindo o jogo
Press any button to go back = Aperte qualquer botão para voltar
LANG
}

# say <kind> "English text with %s" [args]: a line for the setup screen, translated as Puppy is
say() {
    _kind=$1
    _fmt=$(translate "$2")
    [ -n "$_fmt" ] || _fmt=$2
    shift 2
    printf '%s %s\n' "$_kind" "$(printf "$_fmt" "$@")"
}

fail() {
    say E "$@"
    say W "Press any button to go back"
    exit 1
}

pak_is() { [ "$("$app/pakcheck" "$1")" = "$2" ]; }
ready() { [ -d "$data/properties" ] && pak_is "$data/main.pak" ok; }
size_of() { ls -ln "$1" 2>/dev/null | awk '{ s = $5 } END { print s + 0 }'; }

# every main.pak in HOME, a line each: what it is, whether properties/ is beside it, the file
find_paks() {
    find "$HOME" -maxdepth 6 \( -path "$HOME/.*" -o -path "$HOME/apps" \) -prune -o -type f \
        -name '[mM][aA][iI][nN].[pP][aA][kK]' -print 2>/dev/null |
    while IFS= read -r f; do
        [ -d "$(dirname "$f")/properties" ] && p=whole || p=alone
        echo "$("$app/pakcheck" "$f") $p $f"
    done
}

copy_game() {
    pak=$1
    from=$(dirname "$pak")
    size=$(size_of "$pak")
    need=$((size / 1048576 + 5))
    free=$(df -Pk "$HOME" | awk 'NR == 2 { print int($4 / 1024) }')
    [ "$free" -ge $need ] || fail "Not enough room in HOME: %s MB free, %s MB needed" "$free" $need
    say S "Copying the game"
    mkdir -p "$data"
    cp "$pak" "$data/main.pak.part" &
    pid=$!
    while kill -0 $pid 2>/dev/null; do
        echo "P $(size_of "$data/main.pak.part") $size"
        sleep 1
    done
    wait $pid && pak_is "$data/main.pak.part" ok && mkdir -p "$data/properties" &&
        cp -r "$from/properties/." "$data/properties/" && mv "$data/main.pak.part" "$data/main.pak" && sync ||
        { rm -f "$data/main.pak.part"; fail "The game could not be copied"; }
    say I "%s isn't needed any more and can be deleted" "${pak#"$HOME/"}"
}

import() {
    say T "Plants vs. Zombies"
    say U "Getting the game ready"
    say S "Looking for Plants vs. Zombies in HOME"
    paks=$(find_paks)
    echo "$paks" >&2
    pak=$(echo "$paks" | sed -n 's/^ok whole //p' | head -n 1)
    if [ -z "$pak" ]; then
        # the closest to a playable copy says what is wrong
        for kind in ok cut old other; do
            bad=$(echo "$paks" | sed -n "s/^$kind [a-z]* //p" | head -n 1)
            [ -n "$bad" ] && break
        done
        bad=${bad#"$HOME/"}
        [ -n "$bad" ] && case $kind in
            ok) fail "The properties folder is missing: copy it from the game's folder to the same place as %s" "$bad" ;;
            cut) fail "%s is not whole: copy it again" "$bad" ;;
            old) fail "%s is from an older release: the game must be the GOTY Edition" "$bad" ;;
            other) fail "%s is not from Plants vs. Zombies for Windows or Mac" "$bad" ;;
        esac
        say E "The game was not found."
        say I "Buy Plants vs. Zombies GOTY Edition on Steam, for Windows or Mac, and open the game's folder on the computer: Manage, Browse local files."
        say I "Copy main.pak and the properties folder from there to a folder in HOME, then open this again. On a Mac they are inside the app, in Contents/Resources."
        say W "Press any button to go back"
        exit 1
    fi
    copy_game "$pak"
    say D "Ready: starting the game"
}

date > "$log"
if ! ready; then
    import 2>> "$log" | tee -a "$log" | "$app/setup" "$app/fonts/PixelifySans.ttf" > /dev/null
    ready || exit 1
fi

# the engine's switch for a console's buttons
export IS_PORTMASTER=1
exec "$app/pvz-portable" -resdir="$data" -savedir="$conf" >> "$log" 2>&1
