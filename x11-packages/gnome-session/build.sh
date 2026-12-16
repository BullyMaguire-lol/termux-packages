TERMUX_PKG_HOMEPAGE=https://gitlab.gnome.org/GNOME/gnome-session
TERMUX_PKG_DESCRIPTION="The GNOME session manager"
TERMUX_PKG_LICENSE="GPL-2.0-or-later"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="48.0"
TERMUX_PKG_SRCURL="https://download.gnome.org/sources/gnome-session/${TERMUX_PKG_VERSION%%.*}/gnome-session-$TERMUX_PKG_VERSION.tar.xz"
TERMUX_PKG_SHA256=dd909fbc5b22cdbdb2fc4df1a47d78d1b5943ccc5e61e6a20a1846246347c417
# 49 and later can only start the session through systemd
TERMUX_PKG_AUTO_UPDATE=false
TERMUX_PKG_DEPENDS="glib, gnome-desktop3, gsettings-desktop-schemas, gtk3, json-glib"
TERMUX_PKG_BUILD_DEPENDS="glib-cross"
TERMUX_PKG_RM_AFTER_INSTALL="lib/systemd"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-Ddocbook=false
-Dman=false
-Dsystemduserunitdir=$TERMUX_PREFIX/lib/systemd/user
-Dx11=false
"

termux_step_pre_configure() {
	termux_setup_glib_cross_pkg_config_wrapper

	CFLAGS+=" -Wno-format-nonliteral -Wno-format-security"
}
