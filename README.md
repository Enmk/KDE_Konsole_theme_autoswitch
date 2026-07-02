# konsole-theme-sync

Automatically switch your [Konsole](https://konsole.kde.org/) profile between a
light and a dark variant whenever the KDE / desktop **color scheme** changes —
and keep the *default* profile in sync too, so newly opened windows and tabs
match the current theme instead of the one that happened to be active at
Konsole startup.

## Why

Konsole can switch the color scheme of a *running* session over D-Bus, but the
**default profile** used for new tabs/windows is read from `konsolerc` and
cached by each running Konsole process. Simply rewriting `konsolerc` does not
affect already-running instances, so a new tab could open with the wrong
(light-vs-dark) theme. This project fixes that by *also* calling
`org.kde.konsole.Window.setDefaultProfile` on every running Konsole window.

## Components

| File | Purpose |
|------|---------|
| `bin/konsole-theme-sync` | Long-running daemon. Listens for `org.freedesktop.appearance color-scheme` changes via the XDG Desktop Portal and applies the matching profile. |
| `bin/konsole-set-profile` | One-shot CLI. Sets the default profile (`konsolerc` **and** every running window via D-Bus) and switches all live sessions. Usable standalone. |
| `systemd/konsole-theme-sync.service` | User service that runs the daemon for the graphical session. |
| `config/konsole-theme-sync.conf` | Maps `light_profile` / `dark_profile` names. |
| `profiles/` | Example Konsole profiles + color schemes (installed only if missing). |

## Quick start

```sh
./install.sh          # installs to ~/.local by default
systemctl --user enable --now konsole-theme-sync.service
```

Then edit `~/.config/konsole-theme-sync.conf` to point at your own profile
names (as shown in Konsole, without the `.profile` suffix).

## Packages

Prebuilt `.deb` and `.rpm` are produced with [nfpm](https://nfpm.goreleaser.com/)
from `packaging/nfpm.yaml`:

```sh
make package        # builds dist/*.deb and dist/*.rpm
```

## License

MIT — see [LICENSE](LICENSE).
