# Tests

Multi-distro verification that the built packages install correctly and the
switcher behaves as intended.

## Run

```sh
make test          # builds packages if needed, then runs everything
# or directly:
tests/run.sh
tests/run.sh 'ubuntu:24.04|deb' 'fedora:41|rpm'   # custom matrix
```

## What runs

1. **`scriptlet-test.sh`** (host) — runs the deb/rpm maintainer scriptlets with
   a mock `systemctl` and asserts postinstall globally enables the user service
   and preremove disables it. (The container base images below ship no
   `systemctl`, so this path is checked here instead.)

2. **`in-container.sh`** (per distro, via `run.sh`) — for each image:
   - installs the package (`dpkg -i` / `rpm -i`, offline, deps satisfied by base),
   - verifies the file layout (`/usr/bin`, `/usr/lib/systemd/user`, `/etc/xdg`
     conffile, `/usr/share/konsole` profiles incl. names with spaces),
   - syntax-checks the installed scripts,
   - runs `konsole-set-profile 'default dark'` against **mock** `qdbus6` and
     `kwriteconfig6` (`tests/mocks/`) and asserts it persisted the default,
     called `setDefaultProfile` on the running window, and `setProfile` on the
     open sessions,
   - uninstalls and checks files are gone.

## Default matrix

| Image | Package | Family |
|-------|---------|--------|
| `ubuntu:24.04` | deb | Debian/apt |
| `debian:12` | deb | Debian/apt |
| `fedora:41` | rpm | RHEL/dnf |
| `opensuse/leap:15.6` | rpm | SUSE/zypper |

## Notes

- Tests are hermetic after the image pull: packages install offline because the
  only hard dependency is `bash`. The KDE/Qt helpers are weak deps.
- The mocks live in `tests/mocks/` and log calls to `$MOCK_CALL_LOG`.
