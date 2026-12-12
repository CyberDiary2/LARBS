# Ricing Kali Linux with dwm (Luke Smith's LARBS rice)

Turn a stock Kali desktop into a clean, fast, tiling-window-manager setup —
**dwm** as the window manager, **st** terminal, **dmenu** launcher, a
**dwmblocks** status bar, and **Luke Smith's keybinds and dotfiles** — while
keeping all your Kali tools.

Kali is Debian-based, so this uses the **Debian port of LARBS**
(`github.com/CyberDiary2/LARBS`, `debian` branch). Luke's keybinds come built
into his dwm config — you don't configure them, you just get them.

> Run everything as the normal **`kali`** user (it uses `sudo` where needed),
> not as root. Works on the default XFCE Kali image.

---

## What you'll end up with

- dwm tiling window manager (several layouts, gaps, tags/workspaces)
- st terminal with font-zoom, ligatures
- dmenu app launcher + Luke's menu scripts (power, mounts, screenshots…)
- dwmblocks status bar (clock, volume, battery, net, etc.)
- zsh with Luke's prompt, neovim config, and his full keybind set
- Luke's wallpaper, and XFCE still installed as a fallback

---

## Part 0 — Snapshot first (optional but smart)

Ricing touches your shell, X config, and boot behavior. If your Kali is on
Btrfs or you use Timeshift, take a snapshot now so you can roll back. (If you
don't, worst case is the recovery steps in Troubleshooting.)

---

## Part 1 — Update and install dependencies

```sh
sudo apt update && sudo apt full-upgrade -y
```

Install the build + runtime dependencies. This is the full set we know dwm/st
need on Debian/Kali (the stock LARBS assumes Arch, which bundles some of these):

```sh
sudo apt install -y \
  git build-essential make pkg-config curl \
  xorg xserver-xorg xserver-xorg-legacy \
  xserver-xorg-video-all xserver-xorg-input-all \
  libx11-dev libx11-xcb-dev libxft-dev libxinerama-dev libxrandr-dev libxext-dev \
  libxcb1-dev libxcb-res0-dev libxcb-util-dev \
  libharfbuzz-dev libfontconfig1-dev libfreetype6-dev \
  dbus-x11 xdotool xcape libnotify-bin x11-xserver-utils x11-utils \
  xwallpaper zsh groff \
  fonts-font-awesome fonts-dejavu fonts-noto fonts-noto-color-emoji \
  dunst lf zathura mpv maim
```

Allow a normal user to start X (Kali runs Xorg through a privilege-dropping
wrapper that otherwise fails with *"Failed to enable I/O ports"*):

```sh
echo 'allowed_users=anybody
needs_root_rights=yes' | sudo tee /etc/X11/Xwrapper.config
```

Put your user in the hardware groups (needed for input/video):

```sh
sudo usermod -aG video,input,tty,render "$USER"
```

---

## Part 2 — Get the rice (the easy path)

Use the `dotfiles.sh` helper from the LARBS Debian fork. It installs Luke's
**voidrice** dotfiles into your home, clones and builds **dwm/st/dmenu/dwmblocks**,
and sets zsh as your shell — all in one go:

```sh
git clone -b debian https://github.com/CyberDiary2/LARBS.git
cd LARBS
sh dotfiles.sh
```

It will ask for confirmation (it overwrites conflicting dotfiles — your
documents/photos are safe). When it finishes, verify the builds:

```sh
which dwm st dmenu dwmblocks      # all should be /usr/local/bin/...
```

> **Manual alternative** (if you'd rather not use the script): clone each of
> `lukesmithxyz/{dwm,st,dmenu}` and `LukeSmithxyz/dwmblocks` into
> `~/.local/src/`, run `sudo make install` in each, then clone
> `lukesmithxyz/voidrice` and copy its contents into `$HOME`.

---

## Part 3 — Make dwm actually start

Kali boots into **XFCE via lightdm**, so you have to tell it to launch dwm.
Two options:

### Option A — pick dwm at the Kali login screen (keeps XFCE too)

Register dwm as a session:

```sh
printf '#!/bin/sh\nexec "$HOME/.config/x11/xinitrc"\n' | sudo tee /usr/local/bin/start-dwm
sudo chmod +x /usr/local/bin/start-dwm
sudo tee /usr/share/xsessions/dwm.desktop >/dev/null <<'EOF'
[Desktop Entry]
Name=dwm (LARBS)
Comment=Luke's riced dwm
Exec=/usr/local/bin/start-dwm
Type=Application
EOF
```

Log out. At the Kali login screen, click the **session icon** (near the
password box) and choose **dwm (LARBS)**, then log in.

### Option B — boot straight to dwm (the LARBS way, no login manager)

Lighter and matches Luke's setup. Run the fork's helper:

```sh
cd ~/LARBS
sudo sh boot-to-dwm.sh
```

It disables lightdm, sets the machine to boot to a text console, and dwm
auto-starts on tty1 when you log in. (XFCE stays installed; undo steps are
printed at the end.) To start it immediately without rebooting:

```sh
startx ~/.config/x11/xinitrc
```

---

## Part 4 — Wallpaper

Luke's wallpaper ships with the dotfiles. Set it:

```sh
W="$HOME/.local/share/thiemeyer_road_to_samarkand.jpg"
[ -f "$W" ] || curl -fL --create-dirs -o "$W" \
  https://raw.githubusercontent.com/lukesmithxyz/voidrice/master/.local/share/thiemeyer_road_to_samarkand.jpg
~/.local/bin/setbg "$W"
xwallpaper --zoom "$W"
```

`setbg` remembers it for every future login. Swap in any image you like —
`setbg /path/to/your.jpg`.

---

## Part 5 — The browser binding (Kali note)

Luke's `Super+w` opens **librewolf**, which Kali doesn't ship. Either install it:

```sh
sudo apt install -y extrepo && sudo extrepo enable librewolf && sudo apt update
sudo apt install -y librewolf
```

…or point the binding at Kali's Firefox instead:

```sh
sed -i 's/#define BROWSER "librewolf"/#define BROWSER "firefox-esr"/' ~/.local/src/dwm/config.h
cd ~/.local/src/dwm && sudo make clean install
```

(Log out/in or restart dwm for the rebuild to take effect.)

---

## Part 6 — Keybinds (Luke's set)

**`MODKEY` is the Super (Windows) key.** The full, always-accurate reference is
built in: press **`Super+F1`** to open Luke's shortcut guide as a PDF (needs
`groff`, installed in Part 1). The source of truth is `~/.local/src/dwm/config.h`.

The essentials:

| Keys | Action |
|---|---|
| `Super+Enter` | terminal (st) |
| `Super+d` | app launcher (dmenu) |
| `Super+q` | close window |
| `Super+Shift+q` | logout / shutdown menu |
| `Super+w` | browser |
| `Super+r` | file manager (lf) |
| `Super+Shift+r` | htop |
| `Super+e` | email (neomutt) |
| `Super+j` / `Super+k` | focus down / up the stack |
| `Super+Shift+j` / `Super+Shift+k` | move window down / up |
| `Super+h` / `Super+l` | shrink / grow master area |
| `Super+space` | promote window to master (zoom) |
| `Super+Shift+space` | toggle floating |
| `Super+f` | fullscreen |
| `Super+t` / `Super+Shift+t` / `Super+u` / `Super+Shift+u` | tile / bottom-stack / deck / monocle layouts |
| `Super+1…9` | switch to tag N (`+Shift` sends window there) |
| `Super+0` | view all tags |
| `Super+b` | toggle the bar |
| `Super+a` / `Super+z` / `Super+x` | toggle / grow / shrink gaps |
| `Super+p` | music play/pause (mpc) |
| `Super+Shift+n` | RSS reader (newsboat) |
| `Print` / `Shift+Print` | screenshot / screenshot-selection menu |
| `Super+F3` | display/monitor settings |

**Terminal font zoom (st):** hold **Alt+Shift** and press **K** (bigger) / **J**
(smaller); **Alt+Shift+Home** resets. Permanent size: edit `st.font:` in
`~/.config/x11/xresources`, then `xrdb ~/.config/x11/xresources` (or `Super+F5`).

---

## Part 7 — Optional polish (the "cool" factor)

- **Compositor** for transparency / no screen-tearing (xcompmgr is in LARBS;
  picom looks better):
  ```sh
  sudo apt install -y picom
  echo 'picom &' >> ~/.config/x11/xprofile    # autostart it
  ```
- **A Nerd Font** so every bar glyph renders:
  ```sh
  mkdir -p ~/.local/share/fonts
  cd ~/.local/share/fonts
  curl -fLO https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip
  unzip -o JetBrainsMono.zip && rm JetBrainsMono.zip && fc-cache -f
  ```
  Then set `st.font:` in `~/.config/x11/xresources` to e.g.
  `JetBrainsMono Nerd Font:pixelsize=16`.
- **Keep Kali's menus handy:** your Kali tools are all still installed. Launch
  any of them with `Super+d` and start typing the name (e.g. `burpsuite`).

---

## Troubleshooting (the exact snags, with fixes)

These are the real errors you hit going from Arch-LARBS to Debian/Kali:

- **`Package 'harfbuzz' required ... not found`** (building st) →
  `sudo apt install -y libharfbuzz-dev`
- **`fatal error: X11/Xlib-xcb.h: No such file`** →
  `sudo apt install -y libx11-dev libx11-xcb-dev libxcb1-dev`
- **`fatal error: xcb/res.h: No such file`** →
  `sudo apt install -y libxcb-res0-dev`
- **`Failed to enable I/O ports: Operation not permitted`** (startx) → the
  Xwrapper step in Part 1 (`xserver-xorg-legacy` + `/etc/X11/Xwrapper.config`).
- **`(EE) no screens found`** → missing video driver:
  `sudo apt install -y xserver-xorg-video-all` (bare metal) or the VM-specific
  driver (`-vmware` / `-qxl`) in a VM.
- **`dbus-launch: command not found`** → `sudo apt install -y dbus-x11`
- **Login loop on the console** → your user's shell is `/bin/zsh` but zsh isn't
  installed yet. Log in on another console (Ctrl+Alt+F2), then
  `sudo apt install -y zsh && chsh -s /usr/bin/zsh "$USER"`.
- **dwm starts but screen is blank/white** → the bar daemon isn't running and/or
  no wallpaper. `cd ~/.local/src/dwmblocks && sudo make clean install`, then set
  a wallpaper (Part 4). `Super+Enter` should still open a terminal — that
  confirms dwm itself is fine.
- **Can't log in as your user but root works** → shell/zsh issue above; fix as
  root with `chsh`.

---

## Undo / go back to normal Kali

```sh
sudo systemctl set-default graphical.target
sudo systemctl enable lightdm      # restores the XFCE login
```
At the login screen, pick the **Xfce Session** instead of dwm. Nothing from the
rice is uninstalled; you can switch back any time.

---

## Credits

LARBS and the voidrice dotfiles are by **Luke Smith** (<https://lukesmith.xyz>),
GPLv3. The Debian/Kali adaptation is the `debian` branch of
`github.com/CyberDiary2/LARBS`.
