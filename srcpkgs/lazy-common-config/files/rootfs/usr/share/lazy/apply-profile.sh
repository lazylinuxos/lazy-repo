#!/bin/sh
# Apply a LazyLinux desktop profile's managed system defaults.
set -eu

profile=${1:-}
profiles_dir=/usr/share/lazy/profiles
src="$profiles_dir/$profile/rootfs"

if [ -z "$profile" ] || [ ! -d "$src" ]; then
    echo "usage: apply-profile.sh <profile>" >&2
    exit 2
fi

# Remove target files managed by every installed profile template.
for root in "$profiles_dir"/*/rootfs; do
    [ -d "$root" ] || continue
    (cd "$root" && find . \( -type f -o -type l \) -print) | while IFS= read -r rel; do
        rm -f "/${rel#./}"
    done
done

# Copy directories first, then files and symlinks.
(cd "$src" && find . -type d -print) | while IFS= read -r rel; do
    mkdir -p "/${rel#./}"
done
(cd "$src" && find . \( -type f -o -type l \) -print) | while IFS= read -r rel; do
    dst="/${rel#./}"
    mkdir -p "$(dirname "$dst")"
    cp -a "$src/$rel" "$dst"
done

mkdir -p /etc
printf '%s\n' "$profile" > /etc/lazy-active-profile
