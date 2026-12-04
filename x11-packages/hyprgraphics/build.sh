TERMUX_PKG_HOMEPAGE=https://github.com/hyprwm/hyprgraphics
TERMUX_PKG_DESCRIPTION="Hyprland graphics and resource utilities"
TERMUX_PKG_LICENSE="BSD 3-Clause"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.7.0"
TERMUX_PKG_SRCURL=https://github.com/hyprwm/hyprgraphics/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256=fea19225b0bf46912e8a78f3ab35aa1680f5517c6c207b997ac4b4f088de1a02
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="gdk-pixbuf, glib, hyprutils, libc++, libcairo, libdrm, libheif, libjpeg-turbo, libjxl, libmagic, libpixman, libpng, librsvg, libwebp, pango"
TERMUX_PKG_BUILD_DEPENDS="libglvnd-dev"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DBUILD_TESTING=OFF
"
