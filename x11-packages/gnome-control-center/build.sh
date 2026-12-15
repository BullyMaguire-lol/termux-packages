TERMUX_PKG_HOMEPAGE=https://gitlab.gnome.org/GNOME/gnome-control-center
TERMUX_PKG_DESCRIPTION="GNOME's main interface to configure various aspects of the desktop"
TERMUX_PKG_LICENSE="GPL-2.0-or-later"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="51.1"
TERMUX_PKG_SRCURL="https://download.gnome.org/sources/gnome-control-center/${TERMUX_PKG_VERSION%%.*}/gnome-control-center-$TERMUX_PKG_VERSION.tar.xz"
TERMUX_PKG_SHA256=1054976c2f1977f770ba134b872f547c89db7005e4422f09a96d521379c083cb
TERMUX_PKG_DEPENDS="cups, fontconfig, gcr4, gdk-pixbuf, glib, gnome-desktop4, gnome-settings-daemon, gsettings-desktop-schemas, gsound, gtk4, ibus, json-glib, krb5, libadwaita, libcairo, libcolord, libepoxy, libgnutls, libgtop, libgudev, libpwquality, libsecret, libwayland, libx11, libxkbcommon, libxml2, pulseaudio, pulseaudio-glib, samba, tecla, upower"
TERMUX_PKG_BUILD_DEPENDS="blueprint-compiler, glib-cross"

TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-Ddocumentation=false
-Dmalcontent=false
-Dsnap=false
-Dtests=false
"

termux_step_pre_configure() {
	termux_setup_glib_cross_pkg_config_wrapper
	termux_setup_bpc
}
