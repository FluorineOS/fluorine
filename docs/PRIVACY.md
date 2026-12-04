# Privacy

FluorineOS collects nothing. There is no telemetry package, no crash reporter,
no usage counter, and no account. This document lists the network traffic the
shipped system produces and the data that is written or redacted, so a reader can
check the claim instead of taking it.

## Data the project receives

Nothing. The image contains no reporting client, and no component contacts the
project. Release downloads and issue reports are handled by GitHub under
GitHub's terms; the distribution itself is not involved.

## Network activity on a running system

| Source | Destination | When | What is sent |
| --- | --- | --- | --- |
| APT | Debian mirrors, including `trixie-security`, and `https://fluorineos.github.io/apt-repo` | Manual package operations; security metadata is checked daily and matching security upgrades are installed automatically | Repository metadata and package requests |
| NetworkManager | Wi-Fi access points | When scanning | Probe requests with a randomised MAC address |
| avahi-daemon | Local network, multicast 5353/udp | Continuously while running | mDNS queries and answers for printer discovery |
| DHCP client | The local network | On connect | Hostname (NetworkManager's default) and a DHCP client identifier |
| Optional `flr-doctor` probe | The APT repository | When `flr-doctor` runs without `--offline` | A reachability request |

`apt-daily` checks package metadata, and `apt-daily-upgrade` installs only
packages from Debian's `trixie-security` suite. Ordinary Debian and FluorineOS
packages are not automatically upgraded, and no automatic reboot occurs.
Nothing is uploaded to FluorineOS when the machine is idle.

The FluorineOS APT archive is contacted only during manual package operations.
The three FluorineOS packages are installed from the image at install time, so
a fresh installation does not need the project repository for its security
updates.

## Data written on the machine

| Item | Location | Note |
| --- | --- | --- |
| Installer session log | `/var/log/fluorineos-install/session.log` | Mode 0640, `password:` and `passphrase=` values replaced before the write |
| Machine identity | `/etc/machine-id` | Generated per installation, not shared between machines |
| Diagnostics export | `$XDG_STATE_HOME/fluorineos/diagnostics/` | Mode 0600, written only when the user passes `--export` |
| Shell history | `~/.bash_history`, shell-specific files | Ordinary shell behaviour, not managed by FluorineOS |

The live medium generates a fresh machine identity on every boot, so two live
sessions do not present the same identifier.

## Diagnostics export

`flr-doctor --export` writes a local file. It never uploads anything. The export
is redacted before it is written: the home directory, account name, hostname,
IP and MAC addresses, UUIDs, and the Hyprland instance signature are replaced
with placeholders.

Redaction is a scrubbing pass, not a guarantee. The terminal report is exact, so
read it before sharing it. If something identifying survived, say so in the
issue rather than posting the file.

## What is deliberately absent

- No browser is installed, so there is no default search engine, sync account, or
  background update channel.
- Flatpak is installed without a remote; nothing is fetched until the user adds
  one.
- The Calamares `networkcfg` module is not in the sequence, so the live session's
  Wi-Fi profiles, including any pre-shared key, are not copied to the target.
- `avahi-daemon` keeps `publish-workstation=no` and `publish-hinfo=no`, so the
  machine does not advertise a workstation service.
- No SSH server, Samba, NFS, or FTP server is installed, so nothing is reachable
  from the network by default.

## Related documents

[Security baseline](SECURITY.md) covers the same defaults from the point of view
of privilege and attack surface.
