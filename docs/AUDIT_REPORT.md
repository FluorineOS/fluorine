# FluorineOS Independent Audit Report

Audit date: 2026-12-04  
Scope: `FluorineOS/fluorine` (primary ISO tree), `fluorine-desktop`, `fluorine-artwork`, `fluorine-keyring`, `apt-repo`, `fluorine-website`, and `FluorineOS/.github`.

This report records an independent verification of the FluorineOS ecosystem after remediation Phases 4 through 8. Every status below is backed by direct file inspection, cryptographic verification, or command execution in this session.

## Verification summary

| Domain | Verification method | Outcome |
| --- | --- | --- |
| Primary static validation (`tests/run-all.sh`) | 25 suites executed under WSL `Debian-Tools` | **25/25 suites passed (1,074 checks, 0 failed, 0 skipped)** |
| Desktop unit suite (`fluorine-desktop/tests/run-tests.sh`) | Executed directly and via `run-all.sh` | **56 passed, 0 failed** |
| Design-system contracts (`fluorine-artwork/tests/design-system-test.py`) | Executed under WSL `Debian-Tools` | **1,039 contracts passed, 94 icons generated** |
| Website (`fluorine-website`) | `npm run lint` and `npm run build` (Next.js 16.4.6 + TypeScript) | **Passed (0 lint/type/build errors)** |
| `v0.3.0` ISO checksum | Fetched `FluorineOS-0.3.0-amd64.iso.sha256` from GitHub Releases and compared with `README.md`, `.github/profile/README.md`, and `ArchitectureInstall.tsx` | **Verified (`f6668c7f866b2cafa14e86114dc0ef1c8e6b405fd63fd65460fde2ea8997ba7c`)** |
| Live APT archive (`https://fluorineos.github.io/apt-repo`) | Fetched `InRelease`, `Packages`, and all `.deb` payloads; verified `InRelease` with `gpgv` against `fluorineos-archive-keyring.gpg` from `fluorine-keyring_0.0.4_all.deb` | **Verified (`DCF8D117141143E65F930B55206E495540B36253`, SHA-256 parity across live, local `apt-repo`, and `config/packages.chroot`)** |

## Repository baseline

| Repository | Branch | Verified commit | Remote parity |
| --- | --- | --- | --- |
| `FluorineOS/fluorine` | `main` | `33e0b94` (prior to this report commit) | `HEAD == origin/main` |
| `FluorineOS/fluorine-desktop` | `main` | `1d859d3ee204c526d96a1b2f5e63c6277c4eebd0` | `HEAD == origin/main` |
| `FluorineOS/fluorine-artwork` | `main` | `82f4f989069b5bf016b933a486a91069772bcf6b` | `HEAD == origin/main` |
| `FluorineOS/fluorine-keyring` | `main` | `ba0efdabfd28f70c5063b33e01114b150b143c77` | `HEAD == origin/main` |
| `FluorineOS/apt-repo` | `main` | `c83199af745d0d5c014765c25470229995393a1e` | `HEAD == origin/main` |
| `FluorineOS/fluorine-website` | `main` | `dab5e58282ef1cb880d71aa53f5184c838207fe6` | `HEAD == origin/main` |
| `FluorineOS/.github` | `main` | `ee8f315cd27ba6d791b3a761a70a473e092da203` | `HEAD == origin/main` |

## Package and APT consistency

Historical `v0.3.0` release notes in `fluorine-website/src/app/changelog/page.tsx` preserve the historical versions shipped in the `v0.3.0` ISO (`fluorine-desktop 0.17.3`, `fluorine-artwork 0.8.4`, `fluorine-keyring 0.0.2`), while the current `main` source trees, `config/packages.chroot/`, `apt-repo/pool/`, `apt-repo/dists/trixie/main/binary-amd64/Packages`, and the live GitHub Pages APT archive all match at the current package versions:

| Package | Source (`debian/changelog`) | Staged (`config/packages.chroot`) | Live APT (`Packages`) | SHA-256 |
| --- | --- | --- | --- | --- |
| `fluorine-desktop` | `0.18.13` | `fluorine-desktop_0.18.13_all.deb` | `0.18.13` | `9c4d73df0587813a2c164b51c8e6d6d444b8ae2f849e2d759771f09d1375a52f` |
| `fluorine-artwork` | `0.9.3` | `fluorine-artwork_0.9.3_all.deb` | `0.9.3` | `31d9e0203e9ee5854fa1f3f0061a2869485d272e64f29bedc5f7de65c49d26f5` |
| `fluorine-keyring` | `0.0.4` | `fluorine-keyring_0.0.4_all.deb` | `0.0.4` | `ffe426a407f7d0f03c0b9de21e00ab2421f1fee0e484bb216890b0bad21f4d8a` |

Note: `fluorine-keyring 0.0.4` superseded `0.0.3` and is live in `apt-repo` with lintian overrides for `/etc/apt/sources.list.d/fluorineos.sources` and `/etc/apt/preferences.d/fluorineos.pref`.

## Audit findings classification

| Finding | Topic | Status | Evidence |
| --- | --- | --- | --- |
| F-02 | Security updates (`unattended-upgrades`) | **PARTIALLY FIXED** | `security-test.sh` (68/68) verifies `unattended-upgrades`, daily refresh, `trixie-security` origin restriction, and no auto-reboot; `unattended-upgrades` dry-run was not exercised on a booted target. |
| F-08 | CJK fonts and input methods | **VERIFIED FIXED** | `fonts-noto-cjk` in `base.list.chroot`, `fcitx5` + `fcitx5-frontend-all` + `fcitx5-config-qt` + `fcitx5-chinese-addons` + `fcitx5-mozc` + `fcitx5-hangul` in `hyprland.list.chroot` and `fluorine-desktop/debian/control`; opt-in `fcitx5 -d` in `hyprland.lua`; tested in `fluorine-desktop/tests/run-tests.sh`. |
| F-10 | Persistent bounded journald | **VERIFIED FIXED** | `config/includes.chroot/etc/systemd/journald.conf.d/60-fluorine-persistent.conf` sets `Storage=persistent` and `SystemMaxUse=200M`; verified by `security-test.sh` and `config-syntax-test.sh`. |
| F-15 | Screen recording | **VERIFIED FIXED** | `wf-recorder` in `hyprland.list.chroot` and `fluorine-desktop/debian/control`; `bin/flr-record` and compositor binding in `hyprland.lua`; tested in `fluorine-desktop/tests/run-tests.sh`. |
| F-16 | Vulkan and VA-API | **VERIFIED FIXED** | `mesa-va-drivers`, `intel-media-va-driver`, `vainfo`, `mesa-vulkan-drivers` in `config/package-lists/hardware.list.chroot`; `mesa-utils` and `mesa-vulkan-drivers` in `fluorine-desktop/debian/control`; verified by `hardware-test.sh`. |
| F-17 | Firewall and network surface | **VERIFIED FIXED** | Verified by `security-test.sh` (no remote access daemons, inbound denied, outbound allowed, mDNS only, firewall enabled). |
| F-18 | Bluetooth boot policy | **PARTIALLY FIXED** | `security-test.sh` verifies Bluetooth is not enabled at boot and remains available; Bluetooth D-Bus activation was not exercised on a booted target. |
| F-27 | Archive trust and pinning | **VERIFIED FIXED** | `security-test.sh` verifies HTTPS archive, signing key, backports pin, and Fluorine package origin pinning; live `InRelease` verified with `gpgv`. |
| F-28 | Live Calamares polkit/sudoers cleanup | **VERIFIED FIXED** | `security-test.sh` verifies single-binary live sudoers rule (`0440`) and removal on install. |
| F-29 | Installer credential redaction & LUKS/machine-id | **VERIFIED FIXED** | `security-test.sh` verifies password policy, private home, locked root, `machineid` module, and log redaction. |
| F-32 | Duplicate package entries | **VERIFIED FIXED** | Zero duplicates across `config/package-lists/*.list.chroot`; enforced by `build-config-test.sh`. |
| F-34 | Dynamic battery path detection | **VERIFIED FIXED** | `flr-doctor`, `flr-settings`, `hypridle.conf`, and `hyprlock.conf` discover `/sys/class/power_supply/BAT*` dynamically; tested in `fluorine-desktop/tests/run-tests.sh`. |
| F-35 | Kitty close confirmation | **VERIFIED FIXED** | `confirm_os_window_close 1` in `skel/.config/kitty/kitty.conf`; tested in `fluorine-desktop/tests/run-tests.sh`. |
| F-36 | Clipboard persistence | **VERIFIED FIXED** | `clipman` + `wl-paste --watch cliphist store` in `hyprland.lua`; tested in `fluorine-desktop/tests/run-tests.sh`. |
| F-38 | Swap and zram tuning | **VERIFIED FIXED** | `zram-tools` in `base.list.chroot`, `0300-zram.hook.chroot` (`ALGO=zstd`, `PERCENT=50`, `PRIORITY=100`), and `90-fluorine-zram.conf` (`vm.swappiness=180`); verified by `performance-test.sh`. |
| F-39 | Portable `publish-deb.sh` workspace | **VERIFIED FIXED** | `scripts/publish-deb.sh` parameterizes `WORKSPACE_DIR`, `BUILD_ROOT`, `APT_REPO`, and `PACKAGES_DIR`; passes `bash -n` and `shellcheck`. |
| F-40 | QEMU GL example | **VERIFIED FIXED** | `README.md` points to the non-GL path; `scripts/lib/qemu-common.sh` gates `virtio-vga-gl` / `gtk,gl=on` behind explicit GL selection. |

## Remaining blockers and runtime limits

- **Booted-target runtime checks**: Bluetooth D-Bus activation (F-18) and `unattended-upgrades --dry-run` (F-02) remain unexercised on a booted target in this static/WSL environment.
- **KVM acceleration**: Host lacks KVM in WSL, so live ISO boot tests in `build-iso.yml` / QEMU are documented as software-rendered when run locally.
