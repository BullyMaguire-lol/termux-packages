TERMUX_PKG_HOMEPAGE=https://gitlab.freedesktop.org/xorg/driver/xf86-input-libinput
TERMUX_PKG_DESCRIPTION="X.org libinput input driver"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="1.5.0"
TERMUX_PKG_SRCURL="https://xorg.freedesktop.org/releases/individual/driver/xf86-input-libinput-${TERMUX_PKG_VERSION}.tar.xz"
TERMUX_PKG_SHA256=2524c35f196554ea11aef3bba1cf324759454e1d49f98ac026ace2f6003580e6
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="libinput, xorg-server"
TERMUX_PKG_BUILD_DEPENDS="xorgproto"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_NO_STATICSPLIT=true

termux_step_pre_configure() {
	# bionic has no rindex()
	CFLAGS+=" -Drindex=strrchr"
}
