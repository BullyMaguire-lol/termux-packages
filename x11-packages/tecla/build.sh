TERMUX_PKG_HOMEPAGE=https://gitlab.gnome.org/GNOME/tecla
TERMUX_PKG_DESCRIPTION="Keyboard layout viewer"
TERMUX_PKG_LICENSE="GPL-2.0-or-later"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="51.0"
TERMUX_PKG_SRCURL="https://download.gnome.org/sources/tecla/${TERMUX_PKG_VERSION%%.*}/tecla-$TERMUX_PKG_VERSION.tar.xz"
TERMUX_PKG_SHA256=ddf1a8555044171d0d84b580d6d541c3c621ae77996f6bc5edde598de2f8625b
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="glib, gtk4, libadwaita, libwayland, libxkbcommon"
TERMUX_PKG_BUILD_DEPENDS="glib-cross"

termux_step_pre_configure() {
	termux_setup_glib_cross_pkg_config_wrapper
}
