FluorineOS __VERSION__ (amd64)

Live image built from the Debian 13 (trixie) live-build tree, with the
Hyprland session, Calamares installer, and the fluorine-desktop,
fluorine-artwork, and fluorine-keyring packages.

Every published image passed the automated gates before upload: the UEFI
firmware handoff under OVMF, a headless live boot that reaches
graphical.target, and a component check that compares the image's package
versions with the staged packages.

Existing installations upgrade in place:

    apt update
    apt upgrade

Verify the download before writing it to media:

    sha256sum -c FluorineOS-__VERSION__-amd64.iso.sha256

The image ships an unsigned UEFI boot chain. Secure Boot must be disabled in
firmware before either the medium or the installed system will boot; there is
no shim and no signed GRUB. The bootloader menu offers a "Safe Graphics" entry
for GPUs that cannot provide a hardware-accelerated renderer.

Documentation and downloads: https://fluorineos.pages.dev
