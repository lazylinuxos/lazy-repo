#!/bin/sh
# Apply a LazyLinux display manager package's managed config and service link.
set -eu

dm_pkg=${1:-}
dm_dir=/usr/share/lazy/dm

case "$dm_pkg" in
    lazy-lightdm) service=lightdm ;;
    lazy-sddm) service=sddm ;;
    lazy-greetd-dms|lazy-greetd-noctalia) service=greetd ;;
    lazy-wdm) service=wdm ;;
    *)
        echo "usage: apply-dm.sh <lazy-lightdm|lazy-sddm|lazy-greetd-dms|lazy-greetd-noctalia|lazy-wdm>" >&2
        exit 2
        ;;
esac

# Remove target config files managed by every installed DM template.
for root in "$dm_dir"/*; do
    [ -d "$root" ] || continue
    (cd "$root" && find . \( -type f -o -type l \) -print) | while IFS= read -r rel; do
        rm -f "/${rel#./}"
    done
done

if [ -d "$dm_dir/$dm_pkg" ]; then
    (cd "$dm_dir/$dm_pkg" && find . -type d -print) | while IFS= read -r rel; do
        mkdir -p "/${rel#./}"
    done
    (cd "$dm_dir/$dm_pkg" && find . \( -type f -o -type l \) -print) | while IFS= read -r rel; do
        dst="/${rel#./}"
        mkdir -p "$(dirname "$dst")"
        cp -a "$dm_dir/$dm_pkg/$rel" "$dst"
    done
fi

for other in lightdm sddm greetd wdm; do
    rm -f "/etc/runit/runsvdir/default/$other"
done
if [ -d "/etc/sv/$service" ]; then
    ln -sfn "/etc/sv/$service" "/etc/runit/runsvdir/default/$service"
fi

mkdir -p /etc
printf '%s\n' "$dm_pkg" > /etc/lazy-active-dm
