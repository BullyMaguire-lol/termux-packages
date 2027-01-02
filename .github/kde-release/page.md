The KDE Plasma packages [Chameleon](https://github.com/HarryL0L/Project-Chameleon) runs, for Termux on arm64 phones. This page is updated whenever they are rebuilt; the links stay the same.

**Plasma {{PLASMA}}, updated {{DATE}}**, built from [`{{SHORT}}`]({{COMMIT}}).

## Install or update

Paste this into Termux:

```sh
pkg install x11-repo && pkg upgrade
cd ~ && curl -LO {{URL}}
tar xf kde-aarch64.tar
apt install --reinstall ./kde-debs/*.deb
rm -rf kde-aarch64.tar kde-debs
```

Log out of the desktop first if it is running. apt gets everything else these packages need from Termux.

The Chameleon app and the `chameleon` package are on [Chameleon's release page](https://github.com/HarryL0L/Project-Chameleon/releases/latest).

## If the desktop stops working after `pkg upgrade`

Termux may have replaced one of these packages with its own, or updated a library they use. Run the commands above again. If it still doesn't work, this page is waiting for a rebuild.

`kde-aarch64-previous.tar` is the build before this one.
