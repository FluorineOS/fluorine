---
name: Installation problem
about: The live medium will not boot, or the installer fails or produces a broken system
title: ""
labels: bug
assignees: ""
---

## Where it stopped

<!-- One of: firmware does not list the medium, GRUB menu, live desktop,
     installer page, first boot after installation, login loop. -->

## What happened

## What you expected

<!-- docs/INSTALL.md describes the intended flow. Quote the step that differs. -->

## Media and firmware

- Image version: <!-- the file name, for example FluorineOS-0.2.0-amd64.iso -->
- Checksum verified: <!-- `sha256sum -c` output: OK or FAILED -->
- Firmware: <!-- UEFI or legacy BIOS; Secure Boot on or off -->
- Written with: <!-- `dd`, or another tool and its version -->
- Target disk: <!-- NVMe, SATA, USB; size; empty or shared with another OS -->

## Installer choices

- Partitioning: <!-- erase disk, erase disk with encryption, manual -->
- Filesystem: <!-- Btrfs, ext4, or what the manual layout used -->
- Encryption: <!-- none or LUKS1 -->
- Network during install: <!-- connected or not; the installer does not use it -->

## Evidence

<!-- If the install reached the target, /var/log/fluorineos-install/ holds the
     session log, snapper log, and cleanup log. From the live medium, the log is
     under /var/log/calamares/ or the user cache. Paste the last lines around the
     failure, not the whole file. Remove passphrases, usernames, and serial
     numbers first. -->

```text

```
