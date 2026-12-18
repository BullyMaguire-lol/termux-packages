TERMUX_PKG_HOMEPAGE=https://gitlab.gnome.org/GNOME/xdg-desktop-portal-gnome
TERMUX_PKG_DESCRIPTION="A backend implementation for xdg-desktop-portal for the GNOME desktop"
TERMUX_PKG_LICENSE="LGPL-2.1-or-later"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="51.0"
TERMUX_PKG_SRCURL="https://download.gnome.org/sources/xdg-desktop-portal-gnome/${TERMUX_PKG_VERSION%%.*}/xdg-desktop-portal-gnome-$TERMUX_PKG_VERSION.tar.xz"
TERMUX_PKG_SHA256=ec228b305091b649c16c690e102aa1d66fc10e9834888d51e411913c82c1430d
TERMUX_PKG_DEPENDS="fontconfig, gdk-pixbuf, glib, gnome-desktop4, graphene, gsettings-desktop-schemas, gtk4, libadwaita, libcairo, libwayland, libx11, xdg-desktop-portal"
TERMUX_PKG_BUILD_DEPENDS="glib-cross"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-Dsystemd=disabled
"

termux_step_pre_configure() {
	termux_setup_glib_cross_pkg_config_wrapper
}
