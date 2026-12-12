#!/bin/sh

# dotfiles.sh — install Luke Smith's voidrice dotfiles for the current user and
# build the suckless programs (dwm/st/dmenu/dwmblocks) so the rice renders.
# Part of the Debian port of LARBS (https://github.com/CyberDiary2/LARBS).
#
# Run as your NORMAL user (NOT root). It uses sudo only for `apt` (build deps)
# and `make install`. Pass an image path as the first argument to set it as the
# wallpaper, e.g.:   sh dotfiles.sh ~/Pictures/wall.jpg
#
# It OVERWRITES conflicting dotfiles in your home (~/.config, ~/.local, shell
# rc files, etc.) with Luke's versions. Your documents/photos are untouched.

dotfilesrepo="https://github.com/lukesmithxyz/voidrice.git"
repobranch="master"
suckless="dwm st dmenu dwmblocks"

# --- sanity checks -----------------------------------------------------------
if [ "$(id -u)" = 0 ]; then
	echo "Run this as your normal user, not root (it uses sudo where needed)." >&2
	exit 1
fi
if ! command -v sudo >/dev/null 2>&1; then
	echo "sudo is required. Install it as root: apt install sudo && usermod -aG sudo $USER" >&2
	exit 1
fi

echo "This will install Luke Smith's voidrice dotfiles for user '$USER',"
echo "overwriting any conflicting config files, and build dwm/st/dmenu/dwmblocks."
printf "Continue? [y/N] "
read -r ans
case "$ans" in [Yy]*) ;; *) echo "Aborted."; exit 0 ;; esac

# --- build + session dependencies -------------------------------------------
echo ">>> Installing dependencies (sudo)..."
sudo apt-get update
sudo apt-get install -y \
	git build-essential make pkg-config \
	libx11-dev libx11-xcb-dev libxft-dev libxinerama-dev libxrandr-dev libxext-dev \
	libxcb1-dev libxcb-res0-dev \
	libharfbuzz-dev libfontconfig1-dev libfreetype6-dev \
	dbus-x11 xdotool xcape libnotify-bin x11-xserver-utils x11-utils xwallpaper \
	|| echo "!! Some dependencies did not install; continuing. Re-check names if a build fails."

# --- install the dotfiles ----------------------------------------------------
echo ">>> Cloning voidrice and copying into \$HOME ..."
tmpdir="$(mktemp -d)"
if ! git clone --depth 1 --single-branch --no-tags -b "$repobranch" \
	--recurse-submodules "$dotfilesrepo" "$tmpdir"; then
	echo "Failed to clone the dotfiles repo. Check your internet connection." >&2
	rm -rf "$tmpdir"
	exit 1
fi
# cp -T copies the directory's CONTENTS (including dotfiles) into $HOME.
cp -rfT "$tmpdir" "$HOME"
rm -rf "$HOME/.git" "$HOME/README.md" "$HOME/LICENSE" "$HOME/FUNDING.yml"
rm -rf "$tmpdir"

# --- build the suckless programs --------------------------------------------
repodir="$HOME/.local/src"
mkdir -p "$repodir"
for p in $suckless; do
	dir="$repodir/$p"
	if [ ! -d "$dir/.git" ]; then
		rm -rf "$dir"
		git clone --depth 1 --single-branch --no-tags \
			"https://github.com/LukeSmithxyz/$p.git" "$dir" ||
			{ echo "!! clone of $p failed"; continue; }
	fi
	echo ">>> Building $p ..."
	( cd "$dir" && make clean && sudo make install ) ||
		echo "!! build of $p failed — see the output above for the missing header/lib."
done

# --- make zsh the login shell (voidrice is a zsh config) --------------------
if command -v zsh >/dev/null 2>&1; then
	echo ">>> Setting zsh as your login shell ..."
	sudo chsh -s "$(command -v zsh)" "$USER"
else
	echo "!! zsh not installed; run: sudo apt install -y zsh  then  chsh -s \$(which zsh)"
fi

# --- optional wallpaper ------------------------------------------------------
if [ -n "$1" ] && [ -f "$1" ]; then
	echo ">>> Setting wallpaper: $1"
	if [ -x "$HOME/.local/bin/setbg" ]; then
		"$HOME/.local/bin/setbg" "$1"
	else
		mkdir -p "$HOME/.local/share"
		ln -sf "$(readlink -f "$1")" "$HOME/.local/share/bg"
		command -v xwallpaper >/dev/null 2>&1 && xwallpaper --zoom "$1" 2>/dev/null || true
	fi
fi

# --- done --------------------------------------------------------------------
echo
echo "Done."
echo "Verify the builds:   which dwm st dmenu dwmblocks"
echo "Start the desktop:   startx \$HOME/.config/x11/xinitrc"
echo "(or just log out and log back in on tty1 — it auto-starts there.)"
echo
echo "In dwm:  Super+Enter = terminal,  Super+p = run launcher,  Super+Shift+q = quit."
echo "No wallpaper yet? Run:  ~/.local/bin/setbg /path/to/image.jpg"
