---
name: Bug report
about: Something in FluorineOS does not behave as documented
title: ""
labels: bug
assignees: ""
---

<!-- Check docs/KNOWN_ISSUES.md first: Secure Boot, hibernation, LUKS2, and
     bootable snapshots are documented limits, not faults. -->

## What happened

<!-- The behaviour you saw. -->

## What you expected

<!-- The behaviour the documentation or the interface promises. -->

## Where

- Version: <!-- the release, or `cat /etc/os-release | grep VERSION=` -->
- Installed or live medium:
- Session: <!-- Hyprland, or a TTY -->
- Hardware: <!-- CPU/GPU, laptop or desktop, if the bug is device-related -->

## Steps to reproduce

1.
2.
3.

## Evidence

<!--
Start with `flr-doctor`. To attach a file, use `flr-doctor --offline --export`
and read the result before sharing it: the exported copy is redacted, but it is
a scrub, not a guarantee. The terminal report is not redacted.
Add the relevant lines of `journalctl --user -b`, or `journalctl -b` if the
session is involved. Remove anything private before pasting; do not paste a
whole journal or a keyring dump.
`docs/TROUBLESHOOTING.md` lists what to collect.
-->

```text

```

## Did you check for updates first

<!-- `sudo apt update && sudo apt upgrade` in a terminal, or the system menu. -->
