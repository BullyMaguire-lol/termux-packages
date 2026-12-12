TERMUX_PKG_HOMEPAGE=https://gitlab.gnome.org/GNOME/libgudev
TERMUX_PKG_DESCRIPTION="GObject bindings for libudev"
TERMUX_PKG_LICENSE="LGPL-2.1-or-later"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="238"
TERMUX_PKG_SRCURL="https://download.gnome.org/sources/libgudev/${TERMUX_PKG_VERSION}/libgudev-${TERMUX_PKG_VERSION}.tar.xz"
TERMUX_PKG_SHA256=61266ab1afc9d73dbc60a8b2af73e99d2fdff47d99544d085760e4fa667b5dd1
TERMUX_PKG_DEPENDS="glib, libudev-zero"
TERMUX_PKG_BUILD_DEPENDS="g-ir-scanner, glib-cross"
TERMUX_PKG_VERSIONED_GIR=false

TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-Dintrospection=enabled
-Dtests=disabled
-Dvapi=disabled
"

termux_step_pre_configure() {
	termux_setup_gir
	termux_setup_glib_cross_pkg_config_wrapper
}
