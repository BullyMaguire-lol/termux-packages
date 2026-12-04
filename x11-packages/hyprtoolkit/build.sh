TERMUX_PKG_HOMEPAGE=https://github.com/hyprwm/hyprtoolkit
TERMUX_PKG_DESCRIPTION="A modern C++ Wayland-native GUI toolkit"
TERMUX_PKG_LICENSE="BSD 3-Clause"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.7.0"
TERMUX_PKG_SRCURL=https://github.com/hyprwm/hyprtoolkit/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256=7dc82a531537fd068f51110fa49c4cab01f3419d9e2cb8c2c2f2e8c49e26bcde
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="abseil-cpp, aquamarine, glib, hyprgraphics, hyprlang, hyprutils, libandroid-glob, libc++, libcairo, libdrm, libglvnd, libiniparser, libpixman, libwayland, libxkbcommon, mesa, pango"
TERMUX_PKG_BUILD_DEPENDS="hyprwayland-scanner, hyprwayland-scanner-cross, libglvnd-dev, libwayland-cross-scanner, libwayland-protocols"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DBUILD_TESTING=OFF
"

termux_step_pre_configure() {
	termux_setup_wayland_cross_pkg_config_wrapper
	LDFLAGS+=" -landroid-glob"
	if [ "$TERMUX_ON_DEVICE_BUILD" = "false" ]; then
		export PATH="$TERMUX_PREFIX/opt/hyprwayland-scanner/cross/bin:$PATH"
	fi
}
