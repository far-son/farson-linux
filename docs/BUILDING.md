# Building Farson Linux

Build host: Debian GNU/Linux 13 (Trixie), amd64.

Install dependencies by running `bash ./farson-setup.sh` from the project root.

## Build Farson Core
```bash
cd build/terminal
sudo lb clean --purge
sudo lb build
```

## Build Farson Desktop
```bash
cd build/desktop
sudo lb clean --purge
sudo lb build
```

The ISO is normally named `live-image-amd64.hybrid.iso`. Check with
`find . -maxdepth 1 -name '*.iso' -ls` and create a checksum using
`sha256sum ./*.iso`.

The initial images are live images, not installed-system installers.
Always test them in a virtual machine first.
