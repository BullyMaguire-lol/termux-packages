TERMUX_PKG_HOMEPAGE=https://github.com/hyprwm/hyprlang
TERMUX_PKG_DESCRIPTION="The official implementation library for the hypr config language"
TERMUX_PKG_LICENSE="LGPL-3.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.6.8"
TERMUX_PKG_SRCURL=https://github.com/hyprwm/hyprlang/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256=d10a0778b646e04d83e8b90cc0f764fb96958c01a15c3c0678d95a40fc647ed5
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="hyprutils, libc++"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DBUILD_TESTING=OFF
"
