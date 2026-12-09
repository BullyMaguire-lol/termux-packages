TERMUX_PKG_HOMEPAGE=https://github.com/pop-os/cosmic-session
TERMUX_PKG_DESCRIPTION="Session manager of the COSMIC desktop"
TERMUX_PKG_LICENSE="GPL-3.0-only"
TERMUX_PKG_LICENSE_FILE="LICENSE.md"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="1.12.0"
TERMUX_PKG_SRCURL="https://github.com/pop-os/cosmic-session/archive/refs/tags/epoch-${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=b193591595716052a77c8b3620c31bc447725394ce4a78ebcd43ca630a51006e
TERMUX_PKG_DEPENDS="cosmic-app-library, cosmic-bg, cosmic-comp, cosmic-launcher, cosmic-notifications, cosmic-osd, cosmic-panel, cosmic-settings-daemon, cosmic-workspaces, dbus, libiconv"
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_BUILD_IN_SRC=true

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

	# The systemd target is gone with no-systemd.patch
	rm data/cosmic-session.target

	# Paths in the source point into the Termux prefix (before vendoring, so only this package)
	find . -name '*.rs' -exec sed -i \
		-e "s|\"/usr/|\"$TERMUX_PREFIX/|g" \
		-e "s|\"/etc/xdg/|\"$TERMUX_PREFIX/etc/xdg/|g" \
		'{}' +

	mkdir -p .cargo
	cargo vendor --locked vendor >> .cargo/config.toml

	local diff crate dir found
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
	# logind and systemd are the default features, autostart runs the XDG
	# autostart entries (PipeWire among them) that systemd would start otherwise
	cargo build \
		--jobs "$TERMUX_PKG_MAKE_PROCESSES" \
		--target "$CARGO_TARGET_NAME" \
		--release \
		--offline \
		--no-default-features \
		--features autostart
}

termux_step_make_install() {
	# Paths in the installed data files point into the Termux prefix
	{ grep -rlZ '/usr/' data || true; } | xargs -0 -r sed -i "s|/usr/|$TERMUX_PREFIX/|g"
	just prefix="$TERMUX_PREFIX" cargo-target-dir="target/$CARGO_TARGET_NAME" install
}
