# Archiso maintainer notes

## Source-of-truth files

- Installer/chroot scripts: `http/`
- Post-install desktop/user config files: `ssh/`

The `archiso/profile/airootfs/root/grizzarch-scripts/` directory is generated from those sources.

## Sync command

```bash
cd archiso
./sync_grizzarch_scripts.sh
```

`build.sh` runs this sync automatically before every ISO build.

## Variant matrix

- `native` uses `/root/grizzarch-native.json`
- `virtualbox` uses `/root/grizzarch-virtualbox.json`

Both use `grizzarch-install`, which runs `archinstall` and then applies `grizzarch-post-install.sh`.
