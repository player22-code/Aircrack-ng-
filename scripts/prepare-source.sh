#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
dest=android
if [[ -e "$dest" ]]; then
  echo "A pasta android já existe. Não será sobrescrita." >&2
  exit 1
fi
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
if [[ -n "${TERMUX_SOURCE_ARCHIVE:-}" ]]; then
  cp "$TERMUX_SOURCE_ARCHIVE" "$tmp/termux-app-v0.118.3.tar.gz"
else
  curl --fail --location --retry 3 https://codeload.github.com/termux/termux-app/tar.gz/refs/tags/v0.118.3 -o "$tmp/termux-app-v0.118.3.tar.gz"
fi
(cd "$tmp"; sha256sum -c "$root/UPSTREAM-SHA256.txt")
tar -xzf "$tmp/termux-app-v0.118.3.tar.gz" -C "$tmp"
mv "$tmp/termux-app-0.118.3" "$dest"
(cd "$dest"; patch -p1 < "$root/patches/aircrack-terminal.patch")
cp -a overlay/. "$dest/"
rm -f "$dest/app/dev_keystore.jks"
chmod +x "$dest/gradlew"
bash -n "$dest/app/src/main/assets/aircrack-start.sh"
python3 "$dest/tests/test_bootstrap.py"
echo "Projeto Android reconstruído e verificado."
