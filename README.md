# LARBS — Debian port

This is a **Debian port** of [Luke Smith's Auto-Rice Bootstrapping Scripts
(LARBS)](https://github.com/LukeSmithxyz/LARBS). The original targets Arch and
Artix Linux (pacman + an AUR helper). This branch makes the same dwm/st/dmenu
desktop install on **Debian** (and Debian-based systems such as Ubuntu) using
`apt`.

> Not affiliated with or endorsed by Luke Smith. Original © Luke Smith, GPLv3.
> The Debian changes keep that license.

## Installation

On a fresh, up-to-date Debian system, **as root**, run:

```sh
apt update && apt full-upgrade -y
curl -LO https://raw.githubusercontent.com/CyberDiary2/LARBS/debian/static/larbs.sh
sh larbs.sh
```

That's it. After it finishes, log out, log in as your new user, and run `startx`.

`larbs.sh` is meant for a **bare, minimal** install that boots to a text console
(it creates a user and sets up the whole system). It does not change your boot
target or disable a display manager.

### On Kali (or any Debian with a desktop already installed)

If you're ricing an **existing Kali/Debian install that already has a desktop**
(XFCE, GNOME, etc.), prefer [`dotfiles.sh`](dotfiles.sh) over `larbs.sh`:

```sh
git clone -b debian https://github.com/CyberDiary2/LARBS.git
cd LARBS
sh dotfiles.sh          # rices your current user; run as that user, not root
```

Why: `larbs.sh` creates/targets a user from near-scratch (and would **overwrite**
an existing user's dotfiles), and it won't change how the machine boots — Kali
would still start XFCE. `dotfiles.sh` rices your current user, and
[`boot-to-dwm.sh`](boot-to-dwm.sh) (or picking the "dwm" session at login)
handles launching dwm. Full walkthrough: [docs/KALI-RICE.md](docs/KALI-RICE.md).

## What changed from upstream (Arch → Debian)

- **Package manager:** `pacman` → `apt-get`. The `installpkg` helper now logs any
  package apt can't find to `/tmp/larbs-failed.txt` instead of failing silently,
  so you can see exactly what (if anything) didn't install.
- **No AUR:** the AUR helper (`yay`), `makepkg`, `pacman.conf`/`makepkg.conf`
  tuning, and Arch keyring refresh are all removed. AUR-only programs were
  translated to Debian packages, built from git, or dropped (see below).
- **Admin group:** Arch's `wheel` → Debian's `sudo` group throughout (user
  creation, ownership, and the sudoers drop-ins).
- **Build deps:** `base-devel` → `build-essential` plus the X11 headers
  (`libx11-dev`, `libxft-dev`, `libxinerama-dev`, `libxrandr-dev`) needed to
  compile dwm/st/dmenu/dwmblocks.
- **Browser:** Librewolf is installed from its official apt repo, enabled via
  `extrepo`. The Arkenfox `user.js` hardening is kept.
- **Time sync:** `ntpd` → `timedatectl set-ntp true`.
- **Sudoers:** the no-password command list uses Debian paths (`/usr/sbin/shutdown`,
  `apt`, etc.) instead of pacman commands.
- **progs.csv:** rewritten with Debian package names. A new `GO` tag installs
  programs Debian doesn't package.

### Program translation notes

| Upstream (Arch) | Debian handling |
|---|---|
| `lf` | installed with the Go toolchain (`GO` tag) — not in Debian repos |
| `librewolf` + its AUR extensions | librewolf from its apt repo; browser extensions are **not** auto-installed (install from the browser) |
| `arkenfox-user.js` (AUR) | fetched by the script's `makeuserjs`, as upstream does |
| `gtk-theme-arc-gruvbox-git` (AUR) | substituted with `arc-theme` |
| `zsh-fast-syntax-highlighting-git` (AUR) | substituted with `zsh-syntax-highlighting` |
| `htop-vim` (AUR) | substituted with `htop` |
| `simple-mtpfs` (AUR) | substituted with `jmtpfs` |
| `mutt-wizard-git` (AUR) | built from git (`G` tag), with `neomutt`/`isync`/`msmtp`/`pass` added |
| `ueberzugpp` | dropped (image previews in `lf`; build it yourself if wanted) |
| `exfat-utils`, `poppler`, `noto-fonts`, … | renamed to the Debian equivalents |

> **Package names:** Debian package names can differ between releases
> (bookworm/trixie) and from Ubuntu. If something lands in
> `/tmp/larbs-failed.txt`, check its current name with
> `apt-cache search <keyword>` and edit `static/progs.csv`.

## Customization

Edit the variables at the top of `larbs.sh`, or pass a different programs file /
dotfiles repo by editing `progsfile` and `dotfilesrepo`.

### The `progs.csv` list

Three columns: **tag, name/URL, description.** Tags:

- `` (blank) — install from the Debian repositories with apt
- `G` — `git clone` then `make && make install`
- `GO` — `go install <module>` (for programs not packaged by Debian)
- `P` — Python package via `pip`
- `A` — no AUR on Debian; the script just tries apt and logs if unavailable

Wrap any description containing a comma in double quotes.

## Ricing Kali

Kali Linux is Debian-based, so this port works on it too. See
[docs/KALI-RICE.md](docs/KALI-RICE.md) for a full walkthrough — installing dwm +
Luke's keybinds on Kali while keeping XFCE and all your Kali tools.

## Credits

All credit for LARBS and the dotfiles ([voidrice](https://github.com/lukesmithxyz/voidrice))
goes to **Luke Smith** (<https://lukesmith.xyz>). This fork only adapts the
installer to Debian.
