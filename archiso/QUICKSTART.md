# Grizzarch Quickstart

## 1) Build ISO

```bash
cd archiso
sudo ./build.sh --all
```

## 2) Write to USB

```bash
sudo dd if=out/native/grizzarch-native-*.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

## 3) Install after boot

```bash
grizzarch-install --variant native
# or
grizzarch-install --variant virtualbox
```

## 4) Manual credentials (optional)

```bash
cp /root/grizzarch-creds.template.json /root/grizzarch-creds.json
vim /root/grizzarch-creds.json
```

`grizzarch-install` rejects placeholder values (`CHANGE_ME`) and applies post-install Grizzarch desktop configuration automatically.
