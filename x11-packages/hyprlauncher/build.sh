TERMUX_PKG_HOMEPAGE=https://github.com/hyprwm/hyprlauncher
TERMUX_PKG_DESCRIPTION="A multipurpose and versatile launcher / picker for Hyprland"
TERMUX_PKG_LICENSE="BSD 3-Clause"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.1.7"
TERMUX_PKG_SRCURL=https://github.com/hyprwm/hyprlauncher/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256=66a8b893c13fbf6c523bdf2974ef65101a0ca94f25e020f4f53f043470418340
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="fontconfig, hyprlang, hyprtoolkit, hyprutils, hyprwire, libc++, libdrm, libicu, libpixman, libxkbcommon, qalc"
TERMUX_PKG_BUILD_DEPENDS="hyprwire-cross-scanner"

termux_step_pre_configure() {
	if [ "$TERMUX_ON_DEVICE_BUILD" = "false" ]; then
		export PATH="$TERMUX_PREFIX/opt/hyprwire/cross/bin:$PATH"
	fi
}
