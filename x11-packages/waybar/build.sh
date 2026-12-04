TERMUX_PKG_HOMEPAGE=https://github.com/Alexays/Waybar
TERMUX_PKG_DESCRIPTION="Highly customizable Wayland bar for Sway and wlroots based compositors"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.16.0"
TERMUX_PKG_SRCURL=https://github.com/Alexays/Waybar/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256=ce74962053002c35e80f569298baebd6887088c80454d0ce9a2c9ca5e21e97c7
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="fmt, glib, gtk-layer-shell, gtk3, gtkmm3, jsoncpp, libandroid-wordexp, libc++, libdbusmenu-gtk3, libnl, libsigc++-2.0, libspdlog, libudev-zero, libwayland, libxkbcommon, pulseaudio"
TERMUX_PKG_BUILD_DEPENDS="glib-cross, libwayland-cross-scanner, libwayland-protocols"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-Dsystemd=disabled
-Dlogind=disabled
-Dman-pages=disabled
-Dtests=disabled
-Dcava=disabled
-Dwireplumber=disabled
-Dpipewire=disabled
-Djack=disabled
-Dmpris=disabled
-Dmpd=disabled
-Dsndio=disabled
-Dupower_glib=disabled
-Dgps=disabled
-Dwwan=disabled
-Drfkill=disabled
-Dlibnl=enabled
-Dpulseaudio=enabled
-Ddbusmenu-gtk=enabled
-Dlibudev=enabled
-Dlibevdev=disabled
-Dlibinput=disabled
"

termux_step_pre_configure() {
	termux_setup_wayland_cross_pkg_config_wrapper
	termux_setup_glib_cross_pkg_config_wrapper
	LDFLAGS+=" -landroid-wordexp"
}
