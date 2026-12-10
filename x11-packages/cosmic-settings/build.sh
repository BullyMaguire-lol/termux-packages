TERMUX_PKG_HOMEPAGE=https://github.com/pop-os/cosmic-settings
TERMUX_PKG_DESCRIPTION="Settings application of the COSMIC desktop"
TERMUX_PKG_LICENSE="GPL-3.0-only"
TERMUX_PKG_LICENSE_FILE="LICENSE.md"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="1.12.0"
TERMUX_PKG_SRCURL="https://github.com/pop-os/cosmic-settings/archive/refs/tags/epoch-${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=801712c5394369d91a3386a3ff9473c5c96f5ac5a6a9eefaa79ac39fa11a9d65
TERMUX_PKG_DEPENDS="libdav1d, libiconv, libudev-zero, libwayland, libxkbcommon"
# input-sys links -linput, the binary does not end up needing it
TERMUX_PKG_BUILD_DEPENDS="libinput"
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
iced_winit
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

	# The pinned toolchain would not have the Android target installed
	rm -f rust-toolchain.toml rust-toolchain

	# Upstream installs with just; build it for the build machine
	(
		unset CC CXX CFLAGS CXXFLAGS CPPFLAGS LDFLAGS AR AS CPP LD RANLIB READELF STRIP
		cargo install --locked --root "$TERMUX_PKG_TMPDIR/host-tools" just
	)
	export PATH="$TERMUX_PKG_TMPDIR/host-tools/bin:$PATH"

	# Users (polkit), Bluetooth and the systemd service manager are gone with no-polkit-systemd.patch
	rm -r cosmic-settings/src/service_manager.rs \
		cosmic-settings/src/pages/bluetooth \
		cosmic-settings/src/pages/system/users \
		resources/polkit-1 \
		resources/applications/com.system76.CosmicSettings.{Bluetooth,Users}.desktop

	# Paths in the source point into the Termux prefix (before vendoring, so only this package)
	find . -name '*.rs' -exec sed -i \
		-e "s|\"/usr/|\"$TERMUX_PREFIX/|g" \
		-e "s|:/usr/|:$TERMUX_PREFIX/|g" \
		'{}' +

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
		[[ "$found" == true ]] || echo "INFO: no vendored $crate with Android code paths"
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
	cargo build \
		--jobs "$TERMUX_PKG_MAKE_PROCESSES" \
		--target "$CARGO_TARGET_NAME" \
		--release \
		--offline
}

termux_step_make_install() {
	just prefix="$TERMUX_PREFIX" cargo-target-dir="target/$CARGO_TARGET_NAME" install
}
