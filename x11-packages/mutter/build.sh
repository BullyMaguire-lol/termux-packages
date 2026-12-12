TERMUX_PKG_HOMEPAGE=https://mutter.gnome.org/
TERMUX_PKG_DESCRIPTION="A Wayland display server and X11 window manager and compositor library"
TERMUX_PKG_LICENSE="GPL-2.0-or-later"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="51.1"
TERMUX_PKG_SRCURL="https://download.gnome.org/sources/mutter/${TERMUX_PKG_VERSION%%.*}/mutter-$TERMUX_PKG_VERSION.tar.xz"
TERMUX_PKG_SHA256=0d311d87901dbcb94518fb89304febe30852ce5d8a4befa9f87e85c68eceefde
TERMUX_PKG_DEPENDS="atk, fribidi, glib, gnome-desktop4, gobject-introspection, graphene, gsettings-desktop-schemas, harfbuzz, libandroid-shmem, libcairo, libcanberra, libcolord, libdisplay-info, libdrm, libei, libglvnd, libgudev, libinput, libpixman, libudev-zero, libwayland, libx11, libxau, libxcb, libxcomposite, libxcursor, libxdamage, libxext, libxfixes, libxi, libxinerama, libxkbcommon, libxrandr, littlecms, mesa, pango, startup-notification, xkeyboard-config, xwayland"
TERMUX_PKG_BUILD_DEPENDS="g-ir-scanner, glib-cross, libwayland-cross-scanner, libwayland-protocols, libxcvt"
TERMUX_PKG_HOSTBUILD=true
TERMUX_PKG_VERSIONED_GIR=false

# TODO: Add libwacom
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-Dlogind=false
-Dudev_dir=$TERMUX_PREFIX/lib/udev
-Dremote_desktop=false
-Dlibwacom=false
-Dintrospection=true
-Dtests=disabled
-Dinstalled_tests=false
-Dcogl_tests=false
-Dclutter_tests=false
-Dmutter_tests=false
-Dbash_completion=false
-Dprofiler=false
-Ddevkit=disabled
-Ddocs=false
-Dxwayland_path=$TERMUX_PREFIX/bin/Xwayland
"

termux_step_host_build() {
	if [[ "$TERMUX_ON_DEVICE_BUILD" == "true" ]]; then
		return
	fi
	# The native backend runs cvt at build time to generate its default modes
	termux_download_ubuntu_packages xcvt libxcvt0
}

termux_step_pre_configure() {
	if [[ "$TERMUX_ON_DEVICE_BUILD" == "false" ]]; then
		export PATH="$TERMUX_PKG_HOSTBUILD_DIR/ubuntu_packages/usr/bin:$PATH"
		export LD_LIBRARY_PATH="$TERMUX_PKG_HOSTBUILD_DIR/ubuntu_packages/usr/lib/x86_64-linux-gnu${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
	fi

	termux_setup_gir
	termux_setup_wayland_cross_pkg_config_wrapper
	termux_setup_glib_cross_pkg_config_wrapper

	export TERMUX_MESON_ENABLE_SOVERSION=1
	LDFLAGS+=" -landroid-shmem"
}
