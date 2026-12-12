#!/bin/sh

# Luke's Auto Rice Bootstrapping Script (LARBS) — Debian port
# Original by Luke Smith <luke@lukesmith.xyz>
# Debian port: CyberDiary2
# License: GNU GPLv3
#
# This is a port of LARBS to Debian (and Debian-based systems such as Ubuntu).
# The original targets Arch/Artix and uses pacman + an AUR helper. This version
# uses apt, drops the AUR machinery, uses the `sudo` admin group instead of
# `wheel`, and installs the few programs Debian does not package (lf) directly.
# Packages apt cannot find are logged to /tmp/larbs-failed.txt instead of
# silently failing, so you can see exactly what (if anything) didn't install.

### OPTIONS AND VARIABLES ###

dotfilesrepo="https://github.com/lukesmithxyz/voidrice.git"
progsfile="https://raw.githubusercontent.com/CyberDiary2/LARBS/debian/static/progs.csv"
repobranch="master"
grpname="sudo" # Debian's admin group (Arch uses "wheel")
export TERM=ansi
export DEBIAN_FRONTEND=noninteractive

rssurls="https://lukesmith.xyz/rss.xml
https://videos.lukesmith.xyz/feeds/videos.xml?videoChannelId=2 \"~Luke Smith (Videos)\"
https://www.youtube.com/feeds/videos.xml?channel_id=UC2eYFnH61tmytImy1mTYvhA \"~Luke Smith (YouTube)\"
https://lindypress.net/rss
https://notrelated.xyz/rss
https://landchad.net/rss.xml
https://based.cooking/index.xml
https://www.debian.org/News/news \"tech\"
https://github.com/LukeSmithxyz/voidrice/commits/master.atom \"~LARBS dotfiles\""

### FUNCTIONS ###

installpkg() {
	apt-get -y install "$1" >>/tmp/larbs-apt.log 2>&1 ||
		echo "$1" >>/tmp/larbs-failed.txt
}

error() {
	# Log to stderr and exit with failure.
	printf "%s\n" "$1" >&2
	exit 1
}

welcomemsg() {
	whiptail --title "Welcome!" \
		--msgbox "Welcome to Luke's Auto-Rice Bootstrapping Script! (Debian port)\\n\\nThis script will automatically install a fully-featured dwm-based Debian desktop.\\n\\n-Luke (ported to Debian)" 10 60

	whiptail --title "Important Note!" --yes-button "All ready!" \
		--no-button "Return..." \
		--yesno "Be sure the computer you are using has an up-to-date Debian system (run apt update && apt full-upgrade first).\\n\\nIf it does not, the installation of some programs might fail." 8 70
}

getuserandpass() {
	# Prompts user for new username and password.
	name=$(whiptail --inputbox "First, please enter a name for the user account." 10 60 3>&1 1>&2 2>&3 3>&1) || exit 1
	while ! echo "$name" | grep -q "^[a-z_][a-z0-9_-]*$"; do
		name=$(whiptail --nocancel --inputbox "Username not valid. Give a username beginning with a letter, with only lowercase letters, - or _." 10 60 3>&1 1>&2 2>&3 3>&1)
	done
	pass1=$(whiptail --nocancel --passwordbox "Enter a password for that user." 10 60 3>&1 1>&2 2>&3 3>&1)
	pass2=$(whiptail --nocancel --passwordbox "Retype password." 10 60 3>&1 1>&2 2>&3 3>&1)
	while ! [ "$pass1" = "$pass2" ]; do
		unset pass2
		pass1=$(whiptail --nocancel --passwordbox "Passwords do not match.\\n\\nEnter password again." 10 60 3>&1 1>&2 2>&3 3>&1)
		pass2=$(whiptail --nocancel --passwordbox "Retype password." 10 60 3>&1 1>&2 2>&3 3>&1)
	done
}

usercheck() {
	! { id -u "$name" >/dev/null 2>&1; } ||
		whiptail --title "WARNING" --yes-button "CONTINUE" \
			--no-button "No wait..." \
			--yesno "The user \`$name\` already exists on this system. LARBS can install for a user already existing, but it will OVERWRITE any conflicting settings/dotfiles on the user account.\\n\\nLARBS will NOT overwrite your user files, documents, videos, etc., so don't worry about that, but only click <CONTINUE> if you don't mind your settings being overwritten.\\n\\nNote also that LARBS will change $name's password to the one you just gave." 14 70
}

preinstallmsg() {
	whiptail --title "Let's get this party started!" --yes-button "Let's go!" \
		--no-button "No, never mind!" \
		--yesno "The rest of the installation will now be totally automated, so you can sit back and relax.\\n\\nIt will take some time, but when done, you can relax even more with your complete system.\\n\\nNow just press <Let's go!> and the system will begin installation!" 13 60 || {
		clear
		exit 1
	}
}

adduserandpass() {
	# Adds user `$name` with password $pass1.
	whiptail --infobox "Adding user \"$name\"..." 7 50
	useradd -m -g "$grpname" -s /bin/zsh "$name" >/dev/null 2>&1 ||
		usermod -a -G "$grpname" "$name" && mkdir -p /home/"$name" && chown "$name":"$grpname" /home/"$name"
	export repodir="/home/$name/.local/src"
	mkdir -p "$repodir"
	chown -R "$name":"$grpname" "$(dirname "$repodir")"
	echo "$name:$pass1" | chpasswd
	unset pass1 pass2
}

debianrepos() {
	# Enable the Librewolf apt repo via extrepo so `apt install librewolf` works.
	whiptail --infobox "Enabling the Librewolf repository..." 7 60
	installpkg extrepo
	extrepo enable librewolf >>/tmp/larbs-apt.log 2>&1
	apt-get update >>/tmp/larbs-apt.log 2>&1
}

maininstall() {
	# Installs all needed programs from the Debian repositories.
	whiptail --title "LARBS Installation" --infobox "Installing \`$1\` ($n of $total). $1 $2" 9 70
	installpkg "$1"
}

gitmakeinstall() {
	progname="${1##*/}"
	progname="${progname%.git}"
	dir="$repodir/$progname"
	whiptail --title "LARBS Installation" \
		--infobox "Installing \`$progname\` ($n of $total) via \`git\` and \`make\`. $(basename "$1") $2" 8 70
	sudo -u "$name" git -C "$repodir" clone --depth 1 --single-branch \
		--no-tags -q "$1" "$dir" ||
		{
			cd "$dir" || return 1
			sudo -u "$name" git pull --force origin master
		}
	cd "$dir" || exit 1
	make >/dev/null 2>&1
	make install >/dev/null 2>&1
	cd /tmp || return 1
}

aurinstall() {
	# No AUR on Debian. Try apt as a best effort and log if unavailable.
	whiptail --title "LARBS Installation" \
		--infobox "\`$1\` ($n of $total) has no AUR on Debian; trying apt. $1 $2" 9 70
	installpkg "$1"
}

pipinstall() {
	whiptail --title "LARBS Installation" \
		--infobox "Installing the Python package \`$1\` ($n of $total). $1 $2" 9 70
	[ -x "$(command -v "pip3")" ] || installpkg python3-pip >/dev/null 2>&1
	yes | pip3 install --break-system-packages "$1"
}

goinstall() {
	# Installs a Go program not packaged by Debian (e.g. lf) into /usr/local/bin.
	whiptail --title "LARBS Installation" \
		--infobox "Installing \`$2\` ($n of $total) with the Go toolchain. $2" 9 70
	installpkg golang-go
	GOBIN=/usr/local/bin GOPATH="$repodir/go" go install "$1" >>/tmp/larbs-apt.log 2>&1 ||
		echo "$1" >>/tmp/larbs-failed.txt
}

installationloop() {
	([ -f "$progsfile" ] && cp "$progsfile" /tmp/progs.csv) ||
		curl -Ls "$progsfile" | sed '/^#/d' >/tmp/progs.csv
	total=$(wc -l </tmp/progs.csv)
	while IFS=, read -r tag program comment; do
		n=$((n + 1))
		echo "$comment" | grep -q "^\".*\"$" &&
			comment="$(echo "$comment" | sed -E "s/(^\"|\"$)//g")"
		case "$tag" in
		"A") aurinstall "$program" "$comment" ;;
		"G") gitmakeinstall "$program" "$comment" ;;
		"P") pipinstall "$program" "$comment" ;;
		"GO") goinstall "$program" "$comment" ;;
		*) maininstall "$program" "$comment" ;;
		esac
	done </tmp/progs.csv
}

putgitrepo() {
	# Downloads a gitrepo $1 and places the files in $2 only overwriting conflicts
	whiptail --infobox "Downloading and installing config files..." 7 60
	[ -z "$3" ] && branch="master" || branch="$repobranch"
	dir=$(mktemp -d)
	[ ! -d "$2" ] && mkdir -p "$2"
	chown "$name":"$grpname" "$dir" "$2"
	sudo -u "$name" git -C "$repodir" clone --depth 1 \
		--single-branch --no-tags -q --recursive -b "$branch" \
		--recurse-submodules "$1" "$dir"
	sudo -u "$name" cp -rfT "$dir" "$2"
}

vimplugininstall() {
	# Installs vim plugins.
	whiptail --infobox "Installing neovim plugins..." 7 60
	mkdir -p "/home/$name/.config/nvim/autoload"
	curl -Ls "https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim" >  "/home/$name/.config/nvim/autoload/plug.vim"
	chown -R "$name:$grpname" "/home/$name/.config/nvim"
	sudo -u "$name" nvim -c "PlugInstall|q|q"
}

makeuserjs(){
	# Get the Arkenfox user.js and prepare it.
	arkenfox="$pdir/arkenfox.js"
	overrides="$pdir/user-overrides.js"
	userjs="$pdir/user.js"
	ln -fs "/home/$name/.config/firefox/larbs.js" "$overrides"
	[ ! -f "$arkenfox" ] && curl -sL "https://raw.githubusercontent.com/arkenfox/user.js/master/user.js" > "$arkenfox"
	cat "$arkenfox" "$overrides" > "$userjs"
	chown "$name:$grpname" "$arkenfox" "$userjs"
}

finalize() {
	whiptail --title "All done!" \
		--msgbox "Congrats! Provided there were no hidden errors, the script completed successfully and all the programs and configuration files should be in place.\\n\\nIf anything could not be installed, see /tmp/larbs-failed.txt for the list.\\n\\nTo run the new graphical environment, log out and log back in as your new user, then run the command \"startx\" to start the graphical environment.\\n\\n.t Luke (Debian port)" 14 80
}

### THE ACTUAL SCRIPT ###

### This is how everything happens in an intuitive format and order.

# Check for root and a Debian-based system, refresh apt, install whiptail.
[ "$(id -u)" = 0 ] || error "This script must be run as root."
command -v apt-get >/dev/null 2>&1 ||
	error "This is the Debian port of LARBS; it needs apt. Are you on Debian/Ubuntu?"

apt-get update >/dev/null 2>&1
apt-get -y install whiptail >/dev/null 2>&1 ||
	error "Could not install whiptail. Are you root with a working internet connection?"

# Welcome user and pick dotfiles.
welcomemsg || error "User exited."

# Get and verify username and password.
getuserandpass || error "User exited."

# Give warning if user already exists.
usercheck || error "User exited."

# Last chance for user to back out before install.
preinstallmsg || error "User exited."

### The rest of the script requires no user input.

# Core build/runtime dependencies (base-devel -> build-essential, plus the X11
# headers the suckless programs need to compile, and the Go toolchain for lf).
for x in curl ca-certificates git zsh \
	build-essential make pkg-config \
	xserver-xorg xserver-xorg-legacy \
	xserver-xorg-video-all xserver-xorg-input-all \
	libx11-dev libxft-dev libxinerama-dev libxrandr-dev \
	libharfbuzz-dev libfontconfig1-dev libfreetype6-dev \
	golang-go; do
	whiptail --title "LARBS Installation" \
		--infobox "Installing \`$x\` which is required to install and configure other programs." 8 70
	installpkg "$x"
done

# Allow a normal user to start X with `startx` on Debian. Debian runs Xorg
# through a privilege-dropping wrapper (Xorg.wrap) that otherwise fails with
# "Failed to enable I/O ports: Operation not permitted" for non-root users.
mkdir -p /etc/X11
printf 'allowed_users=anybody\nneeds_root_rights=yes\n' >/etc/X11/Xwrapper.config

whiptail --title "LARBS Installation" \
	--infobox "Synchronizing system time to ensure successful and secure installation of software..." 8 70
timedatectl set-ntp true >/dev/null 2>&1

adduserandpass || error "Error adding username and/or password."

# Allow user to run sudo without password for the duration of the install so
# per-user git/make builds work unattended.
trap 'rm -f /etc/sudoers.d/larbs-temp' HUP INT QUIT TERM PWR EXIT
echo "%$grpname ALL=(ALL) NOPASSWD: ALL" >/etc/sudoers.d/larbs-temp
chmod 440 /etc/sudoers.d/larbs-temp

# Enable the Librewolf repository.
debianrepos

# The command that does all the installing. Reads the progs.csv file and
# installs each needed program the way required. Be sure to run this only after
# the user has been created and has privileges to run sudo without a password
# and all build dependencies are installed.
installationloop

# Install the dotfiles in the user's home directory, but remove .git dir and
# other unnecessary files.
putgitrepo "$dotfilesrepo" "/home/$name" "$repobranch"
rm -rf "/home/$name/.git/" "/home/$name/README.md" "/home/$name/LICENSE" "/home/$name/FUNDING.yml"

# Write urls for newsboat if it doesn't already exist
[ -s "/home/$name/.config/newsboat/urls" ] ||
	echo "$rssurls" | sudo -u "$name" tee "/home/$name/.config/newsboat/urls" >/dev/null

# Install vim plugins if not already present.
[ ! -f "/home/$name/.config/nvim/autoload/plug.vim" ] && vimplugininstall

# Most important command! Get rid of the beep!
rmmod pcspkr 2>/dev/null
echo "blacklist pcspkr" >/etc/modprobe.d/nobeep.conf

# Make zsh the default shell for the user.
chsh -s /bin/zsh "$name" >/dev/null 2>&1
sudo -u "$name" mkdir -p "/home/$name/.cache/zsh/"
sudo -u "$name" mkdir -p "/home/$name/.local/share/abook/"
sudo -u "$name" mkdir -p "/home/$name/.config/mpd/playlists/"

# dbus UUID must be generated.
dbus-uuidgen --ensure >/dev/null 2>&1 || dbus-uuidgen >/var/lib/dbus/machine-id 2>/dev/null

# Enable tap to click
[ ! -f /etc/X11/xorg.conf.d/40-libinput.conf ] && mkdir -p /etc/X11/xorg.conf.d && printf 'Section "InputClass"
        Identifier "libinput touchpad catchall"
        MatchIsTouchpad "on"
        MatchDevicePath "/dev/input/event*"
        Driver "libinput"
	# Enable left mouse button by tapping
	Option "Tapping" "on"
EndSection' >/etc/X11/xorg.conf.d/40-libinput.conf

# All this below to get Librewolf installed with add-ons and non-bad settings.

whiptail --infobox "Setting browser privacy settings and add-ons..." 7 60

browserdir="/home/$name/.librewolf"
profilesini="$browserdir/profiles.ini"

# Start librewolf headless so it generates a profile. Then get that profile in a variable.
if command -v librewolf >/dev/null 2>&1; then
	sudo -u "$name" librewolf --headless >/dev/null 2>&1 &
	sleep 1
	profile="$(sed -n "/Default=.*.default-default/ s/.*=//p" "$profilesini" 2>/dev/null)"
	pdir="$browserdir/$profile"
	[ -d "$pdir" ] && makeuserjs
	# Kill the now unnecessary librewolf instance.
	pkill -u "$name" librewolf
fi

# Allow sudo-group users to sudo with password and allow several system commands
# (like `shutdown`) to run without password. Paths are Debian's.
echo "%$grpname ALL=(ALL:ALL) ALL" >/etc/sudoers.d/00-larbs-can-sudo
echo "%$grpname ALL=(ALL:ALL) NOPASSWD: /usr/sbin/shutdown,/usr/sbin/reboot,/usr/bin/systemctl suspend,/usr/bin/mount,/usr/bin/umount,/usr/bin/loadkeys,/usr/bin/apt update,/usr/bin/apt-get update,/usr/bin/apt upgrade,/usr/bin/apt-get upgrade,/usr/bin/apt full-upgrade,/usr/bin/apt-get dist-upgrade" >/etc/sudoers.d/01-larbs-cmds-without-password
echo "Defaults editor=/usr/bin/nvim" >/etc/sudoers.d/02-larbs-visudo-editor
chmod 440 /etc/sudoers.d/00-larbs-can-sudo /etc/sudoers.d/01-larbs-cmds-without-password /etc/sudoers.d/02-larbs-visudo-editor
mkdir -p /etc/sysctl.d
echo "kernel.dmesg_restrict = 0" > /etc/sysctl.d/dmesg.conf

# Cleanup
rm -f /etc/sudoers.d/larbs-temp

# Last message! Install complete!
finalize
