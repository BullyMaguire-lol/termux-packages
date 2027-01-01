TERMUX_PKG_HOMEPAGE=https://developer.android.com/ndk/guides/audio/aaudio/aaudio
TERMUX_PKG_DESCRIPTION="PipeWire module playing through Android's AAudio or OpenSL ES"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION=0.2.0
TERMUX_PKG_SKIP_SRC_EXTRACT=true
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_DEPENDS="libandroid-stub, pipewire"

# shellcheck disable=SC2086 # the compiler flags are lists of words
termux_step_make() {
	# AAudio came with Android 8.0 (API 26), newer than what Termux builds for.
	local _libdir="$TERMUX_PKG_TMPDIR/libaaudio"
	mkdir -p "$_libdir"
	cp "$TERMUX_STANDALONE_TOOLCHAIN/sysroot/usr/lib/$TERMUX_HOST_PLATFORM/26/libaaudio.so" "$_libdir"

	local _cflags _libs _src="$TERMUX_PKG_BUILDER_DIR/module-aaudio-sink.c"
	_cflags="$CFLAGS $CPPFLAGS $(pkg-config --cflags libpipewire-0.3) -fPIC -shared"
	_libs="$LDFLAGS $(pkg-config --libs libpipewire-0.3) -lm"

	$CC $_cflags "$_src" -o libpipewire-module-aaudio-sink.so \
		-L"$_libdir" -laaudio $_libs
	$CC $_cflags -DOPENSLES "$_src" -o libpipewire-module-opensles-sink.so \
		-lOpenSLES $_libs
}

termux_step_make_install() {
	install -Dm600 -t "$TERMUX_PREFIX/lib/pipewire-0.3" libpipewire-module-{aaudio,opensles}-sink.so
	install -Dm600 -t "$TERMUX_PREFIX/share/pipewire/pipewire.conf.d" \
		"$TERMUX_PKG_BUILDER_DIR/50-aaudio-sink.conf"
}

termux_step_install_license() {
	install -Dm600 -t "$TERMUX_PREFIX/share/doc/$TERMUX_PKG_NAME" "$TERMUX_PKG_BUILDER_DIR/LICENSE"
}
