TERMUX_PKG_HOMEPAGE=https://github.com/hyprwm/aquamarine
TERMUX_PKG_DESCRIPTION="A very light linux rendering backend library"
TERMUX_PKG_LICENSE="BSD 3-Clause"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.16.0"
TERMUX_PKG_SRCURL=https://github.com/hyprwm/aquamarine/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256=42339c3096c9de6582c0d71bc86b7e63334a3faf6a2b917d385ad093caf66c3c
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="hyprutils, libc++, libdisplay-info, libdrm, libglvnd, libinput, libpixman, libseat, libudev-zero, libwayland, mesa"
TERMUX_PKG_BUILD_DEPENDS="hwdata, hyprwayland-scanner, hyprwayland-scanner-cross, libglvnd-dev, libwayland-cross-scanner, libwayland-protocols"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DBUILD_TESTING=OFF
"

termux_step_pre_configure() {
	termux_setup_wayland_cross_pkg_config_wrapper
	if [ "$TERMUX_ON_DEVICE_BUILD" = "false" ]; then
		export PATH="$TERMUX_PREFIX/opt/hyprwayland-scanner/cross/bin:$PATH"
	fi
}
