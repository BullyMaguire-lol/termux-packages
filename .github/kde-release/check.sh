#!/usr/bin/env bash
# Checks that the packages in DIR install on an up-to-date Termux, and that
# every library and C++ function they use is there. Nothing is run.
# usage: check.sh DIR (from the top of termux-packages)
set -euo pipefail
export LC_ALL=C

debs="$(realpath "$1")"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp"/{lists/partial,debs/partial,root}
touch "$tmp/status"

cat packages/termux-keyring/*.gpg > "$tmp/termux.gpg"
jq -r --arg key "$tmp/termux.gpg" 'del(.pkg_format, ."root-packages") | .[]
	| "deb [arch=aarch64 signed-by=\($key)] \(.url) \(.distribution) \(.component)"' \
	repo.json > "$tmp/sources.list"

apt=(apt-get -q -o APT::Architecture=aarch64 -o APT::Architectures::=aarch64
	-o APT::Sandbox::User=root -o APT::Install-Recommends=false
	-o Dir::Etc::SourceList="$tmp/sources.list" -o Dir::Etc::SourceParts=/dev/null
	-o Dir::State::Lists="$tmp/lists" -o Dir::State::Status="$tmp/status"
	-o Dir::Cache="$tmp" -o Dir::Cache::Archives="$tmp/debs")

echo "== do they install?"
# parts of Plasma use WebEngine and CUPS without asking apt for them
"${apt[@]}" update
"${apt[@]}" -y --download-only install "$debs"/*.deb qt6-qtwebengine cups
echo "yes, with $(find "$tmp/debs" -name '*.deb' | wc -l) packages from Termux"

find "$tmp/debs" "$debs" -name '*.deb' -print0 | xargs -0 -P "$(nproc)" -I{} dpkg-deb -x {} "$tmp/root"
mkdir "$tmp/ours"
for deb in "$debs"/*.deb; do dpkg-deb -x "$deb" "$tmp/ours"; done

elfs() { # without the build tools, which run on a PC
	find "$1" -path '*/opt/*' -prune -o -type f \( -name '*.so*' -o -perm -u+x \) -print0 \
		| xargs -0 -r -n 50 sh -c 'for f; do [ "$(head -c 4 "$f" | tail -c 3)" = ELF ] && printf "%s\0" "$f"; done; :' -
}

failed=0

echo "== is every library there?"
# Android's own, which Termux programs may use
android='^lib(c|m|dl|log|android|z|EGL|GLESv[123](_CM)?|vulkan|OpenSLES|aaudio|mediandk|nativewindow|binder_ndk|jnigraphics|camera2ndk|sync|neuralnetworks|stdc\+\+)\.so$'
find "$tmp/root" -name '*.so*' -printf '%f\n' | sort -u > "$tmp/have"
elfs "$tmp/ours" | xargs -0 readelf -dW 2>/dev/null \
	| sed -n "s/.*(NEEDED).*\[\(.*\)\]/\1/p" | sed "s|.*/||" | sort -u | grep -Ev "$android" > "$tmp/need"
if comm -23 "$tmp/need" "$tmp/have" | grep .; then
	echo "these libraries are missing"
	failed=1
else
	echo "yes, $(wc -l < "$tmp/need")"
fi

echo "== is every C++ function there?"
symbols() { # DIR, UND or a defined section
	elfs "$1" | xargs -0 readelf --dyn-syms -W 2>/dev/null \
		| awk -v und="$2" '$8 ~ /^_Z/ && ($7 == "UND") == und && !(und && $5 == "WEAK") {
			sub(/@@/, "@", $8); print $8 }' | sort -u
}
symbols "$tmp/root" 0 > "$tmp/defined"
symbols "$tmp/ours" 1 > "$tmp/used"
# the same function without its version also counts for a caller that names none
sed 's/@.*//' "$tmp/defined" | sort -u - "$tmp/defined" -o "$tmp/defined"
comm -23 "$tmp/used" "$tmp/defined" > "$tmp/gone"
if [ -s "$tmp/gone" ]; then
	head -40 "$tmp/gone" | c++filt
	echo "$(wc -l < "$tmp/gone") functions are missing: build the packages again"
	failed=1
else
	echo "yes, $(wc -l < "$tmp/used")"
fi
exit "$failed"
