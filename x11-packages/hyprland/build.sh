TERMUX_PKG_HOMEPAGE=https://hypr.land
TERMUX_PKG_DESCRIPTION="A dynamic tiling Wayland compositor that doesn't sacrifice on its looks"
TERMUX_PKG_LICENSE="BSD 3-Clause"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.57.2"
TERMUX_PKG_SRCURL=git+https://github.com/hyprwm/Hyprland
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="abseil-cpp, aquamarine, glib, glslang, hyprcursor, hyprgraphics, hyprlang, hyprutils, hyprwire, libandroid-execinfo, libandroid-glob, libc++, libcairo, libcanberra, libdrm, libei, libglvnd, libinput, libmuparser, libpixman, libre2, libuuid, libwayland, libxcb, libxcursor, libxkbcommon, littlecms, lua55, mesa, pango, readline, xcb-util-errors, xcb-util-wm"
TERMUX_PKG_BUILD_DEPENDS="glaze, hyprland-protocols, hyprwayland-scanner, hyprwayland-scanner-cross, hyprwire-cross-scanner, libglvnd-dev, libwayland-cross-scanner, libwayland-protocols"
TERMUX_PKG_RECOMMENDS="hyprland-guiutils, hyprlauncher, xwayland"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DNO_SYSTEMD=ON
-DNO_UWSM=ON
-DNO_HYPRPM=ON
-DBUILD_HYPRTESTER=OFF
-DTESTS=OFF
-DBUILD_TESTING=OFF
"

termux_step_pre_configure() {
	termux_setup_wayland_cross_pkg_config_wrapper
	LDFLAGS+=" -landroid-glob"
	if [ "$TERMUX_ON_DEVICE_BUILD" = "false" ]; then
		export PATH="$TERMUX_PREFIX/opt/hyprwayland-scanner/cross/bin:$PATH"
		export PATH="$TERMUX_PREFIX/opt/hyprwire/cross/bin:$PATH"
	fi
}
