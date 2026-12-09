TERMUX_PKG_HOMEPAGE=https://github.com/pop-os/cosmic-comp
TERMUX_PKG_DESCRIPTION="Wayland compositor of the COSMIC desktop"
TERMUX_PKG_LICENSE="GPL-3.0-only, MIT"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="1.12.0"
# libdisplay-info-sys needs libdisplay-info < 0.4, linked statically
_LIBDISPLAY_INFO_VERSION="0.3.0"
TERMUX_PKG_LICENSE_FILE="LICENSE, libdisplay-info-${_LIBDISPLAY_INFO_VERSION}/LICENSE"
TERMUX_PKG_SRCURL=(
	"https://github.com/pop-os/cosmic-comp/archive/refs/tags/epoch-${TERMUX_PKG_VERSION}.tar.gz"
	"https://gitlab.freedesktop.org/emersion/libdisplay-info/-/releases/${_LIBDISPLAY_INFO_VERSION}/downloads/libdisplay-info-${_LIBDISPLAY_INFO_VERSION}.tar.xz"
)
TERMUX_PKG_SHA256=(
	09a9521fdb3622e68063031ae9738a93db5193f52b238fdf7274090682b5d695
	6ae77cd937f9cf7d1321d35c116062c4911e8447010a6a713ac4286f7a9d5987
)
TERMUX_PKG_DEPENDS="libinput, libpixman, libseat, libudev-zero, libxkbcommon, mesa"
TERMUX_PKG_BUILD_DEPENDS="hwdata"
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_BUILD_IN_SRC=true

# Crates whose Android code paths are meant for an APK; on Termux they have to
# take the desktop Linux ones (matched by the package name of every vendored copy)
_LINUX_CFG_CRATES="
build_helpers
cosmic-text
dnd
fontdb
iced_core
iced_runtime
iced_widget
libcosmic
mime
softbuffer
wgpu-hal
window_clipboard
winit
"

# Only the [package] name counts, examples and targets have name keys too
_vendored_dirs_of() {
	awk -v name="name = \"$1\"" '
		FNR == 1 { in_package = 0 }
		/^\[/ { in_package = ($0 == "[package]") }
		in_package && $0 == name { dir = FILENAME; sub("/Cargo.toml$", "", dir); print dir; nextfile }
	' vendor/*/Cargo.toml
}

_clear_checksums() {
	sed -i 's|"files":{[^}]*}|"files":{}|' "$1/.cargo-checksum.json"
}

termux_step_pre_configure() {
	termux_setup_rust
	termux_setup_meson

	# The pinned toolchain would not have the Android target installed
	rm -f rust-toolchain.toml rust-toolchain

	# Upstream installs with just; build it for the build machine
	(
		unset CC CXX CFLAGS CXXFLAGS CPPFLAGS LDFLAGS AR AS CPP LD RANLIB READELF STRIP
		cargo install --locked --root "$TERMUX_PKG_TMPDIR/host-tools" just
	)
	export PATH="$TERMUX_PKG_TMPDIR/host-tools/bin:$PATH"

	local ldi_prefix="$TERMUX_PKG_TMPDIR/libdisplay-info"
	$TERMUX_MESON setup "$TERMUX_PKG_SRCDIR/libdisplay-info-${_LIBDISPLAY_INFO_VERSION}" "$TERMUX_PKG_TMPDIR/libdisplay-info-build" \
		--cross-file "$TERMUX_MESON_CROSSFILE" \
		--prefix "$ldi_prefix" \
		--libdir lib \
		--buildtype release \
		-Ddefault_library=static
	$TERMUX_MESON install -C "$TERMUX_PKG_TMPDIR/libdisplay-info-build"
	export PKG_CONFIG_PATH="$ldi_prefix/lib/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
	export SYSTEM_DEPS_LIBDISPLAY_INFO_LINK=static

	mkdir -p .cargo
	cargo vendor --locked vendor >> .cargo/config.toml

	local crate dir found
	for crate in $_LINUX_CFG_CRATES; do
		found=false
		for dir in $(_vendored_dirs_of "$crate"); do
			# mime is also a crates.io crate without Android code, only touch the ones that have it
			grep -rqE 'target_os ?= ?\\?"android' "$dir" || continue
			find "$dir" -type f \( -name '*.rs' -o -name Cargo.toml \) -exec sed -i -E \
				-e 's/target_os ?= ?"android"/target_os = "disabling_this_because_it_is_for_building_an_apk"/g' \
				-e 's/target_os ?= ?\\"android\\"/target_os = \\"disabling_this_because_it_is_for_building_an_apk\\"/g' \
				'{}' +
			_clear_checksums "$dir"
			found=true
		done
		[[ "$found" == true ]] || echo "WARNING: no vendored $crate with Android code paths"
	done

	local diff
	for diff in "$TERMUX_PKG_BUILDER_DIR"/*.vendor.diff; do
		crate="$(basename "$diff" .vendor.diff)"
		found=false
		for dir in $(_vendored_dirs_of "$crate"); do
			echo "Applying $(basename "$diff") to $dir"
			patch --silent -p1 -d "$dir" < "$diff"
			_clear_checksums "$dir"
			found=true
		done
		[[ "$found" == true ]] || termux_error_exit "No vendored crate $crate for $(basename "$diff")"
	done
}

termux_step_make() {
	# systemd, logind and journald are the default features
	cargo build \
		--jobs "$TERMUX_PKG_MAKE_PROCESSES" \
		--target "$CARGO_TARGET_NAME" \
		--release \
		--offline \
		--no-default-features
}

termux_step_make_install() {
	just prefix="$TERMUX_PREFIX" cargo-target-dir="target/$CARGO_TARGET_NAME" install
}
