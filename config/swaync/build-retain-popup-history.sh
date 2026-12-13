#!/usr/bin/env bash
set -euo pipefail

version=0.12.6
commit=1043ef98ec97a27e24192a726576fce807d2ee49
script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
destination=${XDG_BIN_HOME:-"$HOME/.local/bin"}/swaync-workbench
temporary=$(mktemp -d)
trap 'rm -rf -- "$temporary"' EXIT

for command in docker git patch tar; do
    command -v "$command" >/dev/null || {
        printf 'Missing required command: %s\n' "$command" >&2
        exit 1
    }
done

git -c advice.detachedHead=false clone --quiet --depth 1 --branch "v$version" \
    https://github.com/ErikReider/SwayNotificationCenter.git "$temporary/source"

actual=$(git -C "$temporary/source" rev-parse HEAD)
if [[ $actual != "$commit" ]]; then
    printf 'Refusing unexpected SwayNC v%s source: %s\n' "$version" "$actual" >&2
    exit 1
fi

patch --directory="$temporary/source" --strip=1 \
    < "$script_dir/patches/retain-popup-history.patch"

docker run --rm --volume "$temporary/source:/source:ro" archlinux:base-devel bash -euc '
    {
        pacman -Syu --noconfirm --needed \
            blueprint-compiler granite7 gtk4 gtk4-layer-shell json-glib \
            libadwaita libgee libpulse meson sassc scdoc vala wayland-protocols
        cp -a /source /build-source
        cd /build-source
        meson setup build --prefix=/usr \
            -Dman-pages=false \
            -Dzsh-completions=false \
            -Dbash-completions=false \
            -Dfish-completions=false \
            -Dsystemd-service=false
        meson compile -C build
        strip build/src/swaync
    } >&2
    tar --create --file=- --directory=/build-source/build/src swaync
' > "$temporary/swaync.tar"

tar --extract --file="$temporary/swaync.tar" --directory="$temporary"
install -Dm755 "$temporary/swaync" "$destination"
"$destination" --version
printf 'Installed %s\n' "$destination"
