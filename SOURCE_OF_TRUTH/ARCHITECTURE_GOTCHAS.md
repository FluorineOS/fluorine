# Architecture gotchas

These are the traps that produced or could produce a visually broken image even
when the static contracts pass.

## 1. Fuzzel icon size comes from the line height

Fuzzel 1.12 does not read `icon-size` in `fuzzel.ini`; its icon box is derived
from the row's line height. An 11pt font metric rendered 24px SVG sources at
roughly 16px. The launcher sets `line-height=24` and keeps 10 rows. Do not add
`icon-size` back and assume it works: verify the rendered row.

## 2. GTK 3 needs the named dark variant

`gtk-application-prefer-dark-theme=1` is not honoured by every XFCE/GTK3
application. Thunar opened light on the live medium while Settings (GTK4/custom
CSS) was dark. GTK3 selects `Adwaita-dark` explicitly. GTK4 keeps `Adwaita` plus
the dark preference because it has no separate `Adwaita-dark` theme.

## 3. An icon alias can erase an application identity

`write_aliases()` publishes reverse-DNS and generic names. If an alias writes a
small shell status glyph over `apps/blueman.svg` or `apps/wdisplays.svg`, the
launcher shows a 16px monochrome status symbol where a 24px app icon belongs.
Keep application glyphs separate from status glyphs, and test that the two files
differ.

## 4. live-build stamps can skip a package replacement

An incremental `lb build` can restore a bootstrap chroot while retaining
`.build/chroot_install-packages.*` stamps. The build then reports
`Skipping chroot_install-packages ... already done` and produces an ISO without
the new packages. After changing `config/packages.chroot`, run `lb clean` and
rebuild, then confirm the chroot reports the new versions:

```sh
chroot /tmp/flr-iso-build/chroot dpkg-query -W fluorine-artwork fluorine-desktop
```

## 5. Windows drvfs modes break debhelper

Files on `/mnt/c` appear as 0777. Debhelper executes any configuration file with
the executable bit, so `debian/install` and `*.lintian-overrides` are run as
shell scripts. Build packages from a native ext4 copy with normal modes; never
"fix" this by adding `--no-act` or skipping lintian.

## 6. CRLF reaches validation even with `.gitattributes`

A Windows working copy can carry CRLF in `VERSION` despite `VERSION text eol=lf`.
The release, phase2, and build-config checks then see `0.3.0\r`. Normalize the
working file before running the suite; the attribute only governs checkout and
commit, not a file already on disk.

## 7. QEMU on this host has no KVM

`/dev/kvm` is unavailable, so QEMU runs under TCG. Booting to a usable Hyprland
session takes roughly four to five minutes. Do not treat a black framebuffer or
a missing prompt in the first minute as a failed boot. Use UEFI firmware, press
Return at GRUB, and capture through the QEMU monitor.

## 8. The bar cannot recolour a background-image glyph

Waybar draws status icons as background images. Changing a CSS `color` changes
the label, not the glyph. Any state that matters must also change text or have
a separate icon asset; never signal it by icon colour alone.

## 9. Static contracts do not render a toolkit

The design-system tests read SVG and configuration files. They cannot prove
Pango metrics, GTK theme resolution, Waybar spacing, or Fuzzel row layout. A
booted ISO screenshot is the only evidence for those claims.
