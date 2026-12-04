TERMUX_PKG_HOMEPAGE=https://github.com/hyprwm/hyprutils
TERMUX_PKG_DESCRIPTION="Hyprland utilities library used across the Hyprland ecosystem"
TERMUX_PKG_LICENSE="BSD 3-Clause"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.14.4"
TERMUX_PKG_SRCURL=https://github.com/hyprwm/hyprutils/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256=f8097938eee51ef82db73ff884f5b0780c251ef1a3c3ea28da0c19d2408013db
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="libc++, libpixman"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DBUILD_TESTING=OFF
-DCMAKE_SYSTEM_NAME=Linux
"
