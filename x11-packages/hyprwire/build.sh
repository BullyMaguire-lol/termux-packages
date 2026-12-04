TERMUX_PKG_HOMEPAGE=https://github.com/hyprwm/hyprwire
TERMUX_PKG_DESCRIPTION="A fast and consistent wire protocol for IPC"
TERMUX_PKG_LICENSE="BSD 3-Clause"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.3.1"
TERMUX_PKG_SRCURL=https://github.com/hyprwm/hyprwire/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256=92a673d40ae6a7d66fbcd0a34ec071e026e17eaeeb0040c3375e4b2a80dba737
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="hyprutils, libc++, libffi, libpugixml"
TERMUX_PKG_HOSTBUILD=true
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DBUILD_TESTING=OFF
"

termux_step_post_get_source() {
	# keep the cross subpackage from being skipped on rebuilds
	rm -rf "$TERMUX_HOSTBUILD_MARKER"
}

termux_step_host_build() {
	termux_setup_cmake
	termux_setup_ninja

	local _pugixml_src="$TERMUX_PKG_HOSTBUILD_DIR/pugixml-src"
	local _pugixml_prefix="$TERMUX_PKG_HOSTBUILD_DIR/pugixml"
	(. "$TERMUX_SCRIPTDIR/packages/libpugixml/build.sh"; TERMUX_PKG_SRCDIR="$_pugixml_src" termux_step_get_source)

	(
		unset AR CC CFLAGS CPPFLAGS CXX CXXFLAGS LD LDFLAGS PKG_CONFIG PKG_CONFIG_PATH STRIP
		cmake -S "$_pugixml_src" -B "$TERMUX_PKG_HOSTBUILD_DIR/pugixml-build" -G Ninja \
			-DCMAKE_BUILD_TYPE=Release \
			-DCMAKE_INSTALL_PREFIX="$_pugixml_prefix" \
			-DCMAKE_INSTALL_LIBDIR=lib \
			-DBUILD_SHARED_LIBS=OFF \
			-DCMAKE_POSITION_INDEPENDENT_CODE=ON
		ninja -C "$TERMUX_PKG_HOSTBUILD_DIR/pugixml-build" -j "$TERMUX_PKG_MAKE_PROCESSES" install

		export PKG_CONFIG_LIBDIR="$_pugixml_prefix/lib/pkgconfig:/usr/lib/x86_64-linux-gnu/pkgconfig"
		cmake -S "$TERMUX_PKG_SRCDIR/scanner" -B "$TERMUX_PKG_HOSTBUILD_DIR/build" -G Ninja \
			-DCMAKE_BUILD_TYPE=Release \
			-DCMAKE_CXX_FLAGS="-I$TERMUX_PKG_SRCDIR/include" \
			-DCMAKE_INSTALL_PREFIX="$TERMUX_PREFIX/opt/$TERMUX_PKG_NAME/cross" \
			-DHYPRWIRE_VERSION="$TERMUX_PKG_VERSION"
		ninja -C "$TERMUX_PKG_HOSTBUILD_DIR/build" -j "$TERMUX_PKG_MAKE_PROCESSES" install
	)
}
