# Grizzarch Archiso

This directory contains the Archiso profile used to build Grizzarch install media.

## Variants

- **native**: physical hardware defaults
- **virtualbox**: VirtualBox-optimized install defaults and package selection

Both variants install the preferred Grizzarch software stack (Sway, foot, wofi, PipeWire, etc.).

## Security defaults

- No default passwords are shipped in usable form.
- Credentials files ship with `CHANGE_ME` placeholders and are rejected by `grizzarch-install` until updated.
- Native install flow does **not** enable `/boot` keyfile auto-unlock by default.

## Build prerequisites

Run on Arch Linux:

```bash
sudo pacman -S --needed archiso grub syslinux
```

## Build locally

From `archiso/`:

```bash
sudo ./build.sh --variant native
sudo ./build.sh --variant virtualbox
# or build both:
sudo ./build.sh --all
```

Output:

- `archiso/out/native/*.iso`
- `archiso/out/virtualbox/*.iso`
- each ISO has a `.sha256` file next to it

## Installation from live media

Boot the ISO, then run one of:

```bash
grizzarch-install --variant native
grizzarch-install --variant virtualbox
```

Or manually:

```bash
cp /root/grizzarch-creds.template.json /root/grizzarch-creds.json
vim /root/grizzarch-creds.json
archinstall --config /root/grizzarch-native.json --creds /root/grizzarch-creds.json
```

Post-install desktop/user config is applied automatically by `grizzarch-post-install.sh` when using `grizzarch-install`.
