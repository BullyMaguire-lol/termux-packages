TERMUX_PKG_HOMEPAGE=https://gitlab.gnome.org/GNOME/gnome-shell
TERMUX_PKG_DESCRIPTION="Next generation desktop shell"
TERMUX_PKG_LICENSE="GPL-2.0-or-later"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="51.1"
TERMUX_PKG_SRCURL="https://download.gnome.org/sources/gnome-shell/${TERMUX_PKG_VERSION%%.*}/gnome-shell-$TERMUX_PKG_VERSION.tar.xz"
TERMUX_PKG_SHA256=c1eb08d9651a567ed5d9b2791371f1898e657cf45e75e1d88adefbab807977d6
TERMUX_PKG_DEPENDS="at-spi2-core, gcr4, gdk-pixbuf, dbus, geoclue, gjs, glib, gnome-desktop4, gnome-session, gobject-introspection, graphene, gsettings-desktop-schemas, gtk4, ibus, json-glib, libcairo, libgudev, libgweather, pulseaudio, pulseaudio-glib, librsvg, libsoup3, libx11, libxext, libxfixes, libxml2, mutter, pango, upower"
TERMUX_PKG_RECOMMENDS="xdg-desktop-portal-gnome"
TERMUX_PKG_BUILD_DEPENDS="g-ir-scanner, glib-cross"
TERMUX_PKG_VERSIONED_GIR=false

TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-Dcamera_monitor=false
-Dextensions_tool=false
-Dgtk_doc=false
-Dman=false
-Dnetworkmanager=false
-Dportal_helper=false
-Dsystemd=false
-Dtests=false
"

termux_step_pre_configure() {
	termux_setup_gir
	termux_setup_glib_cross_pkg_config_wrapper

	# The bundled libgvc would lose to graphviz's libgvc in $TERMUX_PREFIX/lib
	LDFLAGS="${LDFLAGS//-L$TERMUX_PREFIX\/lib/}"
}

termux_step_post_make_install() {
	install -Dm700 "$TERMUX_PKG_BUILDER_DIR"/start-gnome-shell "$TERMUX_PREFIX"/bin/start-gnome-shell
	sed -i "s|@TERMUX_PREFIX@|$TERMUX_PREFIX|g" "$TERMUX_PREFIX"/bin/start-gnome-shell
}
