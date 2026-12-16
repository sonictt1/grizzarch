# grizzarch

`grizzarch` is an automated Arch Linux build project with two outputs:

1. A **Packer-built VirtualBox image** (`.ovf`) with your preferred desktop stack.
2. **Archiso installer media** in two variants:
   - `native` (physical hardware oriented)
   - `virtualbox` (VirtualBox optimized)

It is designed around **LVM on LUKS**, `systemd`-first networking, and a Wayland/Sway desktop.

---

## What this gives you

- Encrypted Arch install path (LVM on LUKS)
- Sway + foot + wofi + PipeWire desktop baseline
- Automated script-driven provisioning
- Variant-aware Archiso build pipeline
- GitHub Actions workflows for lint, Archiso build matrix, and release publishing

---

## Security defaults (important)

- `arch_pass` and `encryption_pass` are **required** at build time (no hardcoded defaults).
- Installer scripts default to:
  - `PasswordAuthentication no`
  - `AllowAgentForwarding no`
  - `X11Forwarding no`
- Archiso credential files ship with `CHANGE_ME` placeholders and are rejected until replaced.
- `/boot` keyfile auto-unlock is optional and controlled by flags/variables.

---

## Repository layout

```text
grizzarch/
├── arch.pkr.hcl                 # Packer HCL2 VirtualBox build
├── http/                        # Live-ISO install/chroot scripts used by Packer
├── ssh/                         # Post-boot provisioning files/scripts
├── archiso/
│   ├── build.sh                 # Variant-aware ISO builder
│   ├── sync_grizzarch_scripts.sh# Sync source scripts into profile payload
│   ├── README.md                # Archiso-specific docs
│   └── profile/                 # mkarchiso profile
└── .github/workflows/           # CI and release workflows
```

---

## Packer build (VirtualBox `.ovf`)

### Prerequisites

- Packer >= 1.7
- VirtualBox >= 6.1
- Linux host with network access

### Required variables

| Variable | Required | Purpose |
|---|---|---|
| `arch_pass` | Yes | Initial user password |
| `encryption_pass` | Yes | LUKS passphrase |

### Common optional variables

| Variable | Default | Purpose |
|---|---|---|
| `arch_user` | `testuser` | Primary username |
| `hostname` | `grizzarch` | Hostname |
| `allow_ssh_password_auth` | `true` | Needed for unattended Packer SSH provisioning |
| `use_luks_keyfile` | `true` | Enables unattended keyfile-based unlock path |
| `root_size` | `8GB` | Root LV size |
| `memory` / `cpus` | `4096` / `2` | VM resources |

### Build command

```bash
packer build \
  -var 'arch_pass=<strong-user-password>' \
  -var 'encryption_pass=<strong-luks-passphrase>' \
  ./arch.pkr.hcl
```

Output is written to `output-virtualbox-iso/`.

---

## Archiso build (installer ISO)

Detailed Archiso docs are in [`archiso/README.md`](archiso/README.md).

### Prerequisite (on Arch Linux)

```bash
sudo pacman -S --needed archiso
```

### Build variants

```bash
cd archiso
sudo ./build.sh --variant native
sudo ./build.sh --variant virtualbox
# or both:
sudo ./build.sh --all
```

Artifacts:
- `archiso/out/native/*.iso` + `.sha256`
- `archiso/out/virtualbox/*.iso` + `.sha256`

### Install from live media

After booting the ISO:

```bash
grizzarch-install --variant native
# or
grizzarch-install --variant virtualbox
```

`grizzarch-install` runs `archinstall` and then applies Grizzarch post-install configuration.

---

## GitHub Actions automation

Workflows in `.github/workflows/`:

- `ci-lint-security.yml`
  - shell lint/format checks
  - policy guard against reintroducing insecure default credentials
- `archiso-build.yml`
  - matrix build for `native` and `virtualbox`
  - artifact upload (`.iso` + `.sha256`)
- `archiso-release.yml`
  - tag/manual release publishing of both ISO variants and checksums

---

## Post-install recommendations

After first successful install/boot:

```bash
passwd
cryptsetup luksChangeKey /dev/sda2
```

If you used unattended/keyfile mode and want stricter at-boot security, disable keyfile-based unlock in your boot config after install.

---

## Troubleshooting

- **ISO build fails immediately:** verify you are running on Arch Linux with `archiso` installed.
- **VirtualBox Wayland issues:** use the `virtualbox` variant/profile to get the compatibility environment.
- **Credentials rejected by installer:** replace all `CHANGE_ME` placeholders in creds JSON or provide env vars for non-interactive install.

---

## License

This repository currently has **no LICENSE file** and GitHub reports no configured license metadata.
