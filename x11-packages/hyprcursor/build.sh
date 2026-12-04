TERMUX_PKG_HOMEPAGE=https://github.com/hyprwm/hyprcursor
TERMUX_PKG_DESCRIPTION="The hyprland cursor format, library and utilities"
TERMUX_PKG_LICENSE="BSD 3-Clause"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.1.14"
TERMUX_PKG_SRCURL=https://github.com/hyprwm/hyprcursor/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256=f835995a1225ab169723d5e4e7510e31231dbb3048c4da6de6f6a51794e4cb38
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="gdk-pixbuf, glib, hyprlang, libc++, libcairo, librsvg, libzip"
TERMUX_PKG_BUILD_DEPENDS="tomlplusplus"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DBUILD_TESTING=OFF
"
