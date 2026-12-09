TERMUX_PKG_HOMEPAGE=https://github.com/pop-os/cosmic-icons
TERMUX_PKG_DESCRIPTION="Icon theme of the COSMIC desktop"
TERMUX_PKG_LICENSE="custom"
TERMUX_PKG_LICENSE_FILE="LICENSE"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="1.12.0"
TERMUX_PKG_SRCURL="https://github.com/pop-os/cosmic-icons/archive/refs/tags/epoch-${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=0017b6eecac789496e59f9a4786f2d332ee1f040ba4a71a9116e4be0879f23c4
TERMUX_PKG_DEPENDS="hicolor-icon-theme"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_PLATFORM_INDEPENDENT=true

termux_step_make_install() {
	termux_setup_rust

	# Upstream installs with just; build it for the build machine
	(
		unset CC CXX CFLAGS CXXFLAGS CPPFLAGS LDFLAGS AR AS CPP LD RANLIB READELF STRIP
		cargo install --locked --root "$TERMUX_PKG_TMPDIR/host-tools" just
	)
	# The justfile runs just again for the subdirectories
	export PATH="$TERMUX_PKG_TMPDIR/host-tools/bin:$PATH"

	just prefix="$TERMUX_PREFIX" install
}
