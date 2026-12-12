#!/bin/sh

# boot-to-dwm.sh — make a Debian + LARBS machine boot straight into the dwm rice.
# Part of the Debian port of LARBS (https://github.com/CyberDiary2/LARBS).
#
# Run AFTER larbs.sh, when you installed Debian with a desktop (e.g. XFCE) and
# its login manager keeps launching that desktop instead of dwm. This:
#   1. disables any graphical login manager (lightdm/gdm3/sddm/lxdm),
#   2. sets the system to boot to a text console (multi-user.target) so
#      voidrice auto-starts dwm on tty1, and
#   3. registers a "dwm (LARBS)" session, so dwm is still selectable if you
#      ever re-enable a login manager.
#
# Nothing is uninstalled — XFCE (or whatever) stays on disk, just no longer
# grabs the session.

if [ "$(id -u)" != 0 ]; then
	echo "This must be run as root. Try:  sudo sh boot-to-dwm.sh" >&2
	exit 1
fi

if ! command -v systemctl >/dev/null 2>&1; then
	echo "This script expects a systemd-based Debian. systemctl not found." >&2
	exit 1
fi

echo "This will:"
echo "  * disable any graphical login manager (lightdm / gdm3 / sddm / lxdm)"
echo "  * set the system to boot to a text console (multi-user.target)"
echo "  * register a 'dwm (LARBS)' session for login managers"
echo
echo "Nothing is uninstalled. You can undo it (see the end of this script)."
printf "Continue? [y/N] "
read -r ans
case "$ans" in
	[Yy]*) ;;
	*) echo "Aborted. Nothing changed."; exit 0 ;;
esac

# 1. Disable (and stop) any display manager that is enabled.
disabled_any=0
for dm in lightdm gdm3 gdm sddm lxdm nodm ly; do
	if systemctl is-enabled "$dm" >/dev/null 2>&1; then
		echo "Disabling display manager: $dm"
		systemctl disable "$dm" >/dev/null 2>&1 || true
		systemctl stop "$dm" >/dev/null 2>&1 || true
		disabled_any=1
	fi
done
[ "$disabled_any" = 0 ] && echo "No enabled display manager found (that's fine)."

# 2. Boot to the text console so tty1 auto-startx's into dwm.
echo "Setting default boot target to console (multi-user.target)..."
systemctl set-default multi-user.target >/dev/null

# 3. Register a dwm session so a login manager (if re-enabled) can launch it.
cat >/usr/local/bin/start-dwm <<'LAUNCH'
#!/bin/sh
# Launch LARBS's riced dwm via voidrice's xinitrc.
exec "$HOME/.config/x11/xinitrc"
LAUNCH
chmod +x /usr/local/bin/start-dwm

mkdir -p /usr/share/xsessions
cat >/usr/share/xsessions/dwm.desktop <<'SESSION'
[Desktop Entry]
Name=dwm (LARBS)
Comment=Luke's riced dwm window manager
Exec=/usr/local/bin/start-dwm
Type=Application
SESSION

echo
echo "Done."
echo
echo "Next:"
echo "  1. Reboot."
echo "  2. Log in ON tty1 as your LARBS user (the one larbs.sh created)."
echo "     dwm starts automatically. If it doesn't, run:"
echo "         startx \$HOME/.config/x11/xinitrc"
echo
echo "To UNDO this later:"
echo "  sudo systemctl set-default graphical.target"
echo "  sudo systemctl enable lightdm   # or gdm3 / sddm, whichever you had"
echo
printf "Reboot now? [y/N] "
read -r r
case "$r" in
	[Yy]*) echo "Rebooting..."; reboot ;;
	*) echo "OK — reboot when ready with:  sudo reboot" ;;
esac
