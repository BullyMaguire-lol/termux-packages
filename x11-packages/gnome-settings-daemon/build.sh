TERMUX_PKG_HOMEPAGE=https://gitlab.gnome.org/GNOME/gnome-settings-daemon
TERMUX_PKG_DESCRIPTION="GNOME Settings Daemon"
TERMUX_PKG_LICENSE="GPL-2.0-or-later"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="51.1"
TERMUX_PKG_SRCURL="https://download.gnome.org/sources/gnome-settings-daemon/${TERMUX_PKG_VERSION%%.*}/gnome-settings-daemon-$TERMUX_PKG_VERSION.tar.xz"
TERMUX_PKG_SHA256=e7de8d30ae2d63c7a9a21f8f0247219275cbc1d7f5ed09205e4a47642666f6ae
TERMUX_PKG_DEPENDS="alsa-lib, cups, fontconfig, gcr4, geoclue, geocode-glib, glib, gnome-desktop4, gsettings-desktop-schemas, libcanberra, libcolord, libgudev, libgweather, libnotify, libx11, libxfixes, pulseaudio, pulseaudio-glib, upower"
TERMUX_PKG_BUILD_DEPENDS="glib-cross"

TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-Dsystemd=false
-Dsystemd-units=false
-Dnetwork_manager=false
-Dwwan=false
-Dudev_dir=$TERMUX_PREFIX/lib/udev
"

termux_step_pre_configure() {
	termux_setup_glib_cross_pkg_config_wrapper

	if [[ "$TERMUX_ON_DEVICE_BUILD" == "false" ]]; then
		# gsd-power-enums-update is built for and run on the build machine,
		# so its glib has to come from the host pkg-config
		mkdir -p "$TERMUX_PKG_TMPDIR"/host-pkg-config
		cat > "$TERMUX_PKG_TMPDIR"/host-pkg-config/pkg-config <<-HERE
			#!/bin/sh
			unset PKG_CONFIG_DIR PKG_CONFIG_LIBDIR
			exec /usr/bin/pkg-config "\$@"
		HERE
		chmod +x "$TERMUX_PKG_TMPDIR"/host-pkg-config/pkg-config

		local native_file="$TERMUX_PKG_TMPDIR"/native-file.txt
		printf "[binaries]\npkg-config = '%s'\n" "$TERMUX_PKG_TMPDIR"/host-pkg-config/pkg-config > "$native_file"
		TERMUX_PKG_EXTRA_CONFIGURE_ARGS+=" --native-file $native_file"
	fi
}
