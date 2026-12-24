# ev3dev-apt

Debian packages for running ev3dev on Debian 13 "trixie" on the LEGO MINDSTORMS EV3 (armel). This is an unofficial build. It is not made or supported by ev3dev.org or LEGO.

The repository is at `https://project516.dev/ev3dev-apt`, suite `trixie`.

## Use it on an EV3

The SD card image has it set up. On an older trixie card, install the source and key once:

```sh
wget https://project516.dev/ev3dev-apt/ev3dev-trixie-archive.deb
sudo dpkg -i ev3dev-trixie-archive.deb
```

Then get the ev3dev packages. These options make apt skip the package list of Debian, which is too large for the memory of the EV3:

```sh
opt="-o Dir::Etc::sourcelist=/dev/null -o APT::Get::List-Cleanup=0 -o Dir::Cache::pkgcache= -o Dir::Cache::srcpkgcache="
sudo apt-get $opt update
sudo apt-get $opt install ev3dev-trixie
sudo apt-get $opt upgrade --with-new-pkgs
```

`ev3dev-trixie` depends on every ev3dev package of the image, so it also installs the ones you removed. Leave out that line to keep them removed.

Keep the EV3 on its charger, and do not turn it off during an upgrade. The kernel is written to the SD card.

The key is `3F87 AFF3 E0F9 E287 A89B A0EE 5A32 81F6 0059 F2CE`.

## Sources

Each package is built from the branch `ev3dev-trixie` of its fork, except where noted.

| Packages | Source |
|---|---|
| `linux-image-*` | [ev3-kernel](https://github.com/Project516/ev3-kernel), branch `ev3dev-trixie-next`, with [lego-linux-drivers](https://github.com/Project516/lego-linux-drivers) |
| `brickman` | [brickman](https://github.com/Project516/brickman) |
| `brickd` | [brickd](https://github.com/Project516/brickd) |
| `brickrun` | [brickrun](https://github.com/Project516/brickrun) |
| `console-runner` | [console-runner](https://github.com/Project516/console-runner) |
| `ev3-config` | [ev3-config](https://github.com/Project516/ev3-config) |
| `ev3-systemd` | [ev3-systemd](https://github.com/Project516/ev3-systemd), branch `ev3dev-trixie-next` |
| `ev3dev-media` | [ev3dev-media](https://github.com/Project516/ev3dev-media) |
| `ev3dev-rules` | [ev3dev-rules](https://github.com/Project516/ev3dev-rules) |
| `ev3dev-tools` | [ev3dev-tools](https://github.com/Project516/ev3dev-tools) |
| `fonts-tom-thumb` | [fonts-tom-thumb](https://github.com/Project516/fonts-tom-thumb) |
| `libev3devkit-*`, `gir1.2-ev3devkit-0.5`, `ev3devkit-data` | [ev3devKit](https://github.com/Project516/ev3devKit) |
| `libgrx-3.0-*` | [grx](https://github.com/Project516/grx) |
| `micropython-ev3dev2`, `python3-ev3dev2` | [ev3dev-lang-python](https://github.com/Project516/ev3dev-lang-python) |
| `micropython-lib` | [micropython-lib](https://github.com/Project516/micropython-lib) |
| `mpy-cross` | [micropython](https://github.com/Project516/micropython) |
| `pybricks-micropython`, `pybricks-mpy-cross` | [micropython](https://github.com/Project516/micropython), branch `pybricks-ev3dev-trixie`, with [pybricks-micropython](https://github.com/Project516/pybricks-micropython) |
| `pybricks-micropython-lib` | [micropython-lib](https://github.com/Project516/micropython-lib), branch `pybricks-ev3dev-trixie` |
| `jri-21-ev3` | [openjdk-ev3](https://github.com/Project516/openjdk-ev3), directory `trixie` |
| `lms2012-compat` | [lms2012-compat](https://github.com/Project516/lms2012-compat), with the assembler [lmsasm](https://github.com/ev3dev/lmsasm) 1.2.0 |
| `openrobertalab` | [robertalab-ev3dev](https://github.com/Project516/robertalab-ev3dev) |
| `pixy-rules`, `python3-libpixyusb` | [pixy](https://github.com/Project516/pixy) |
| `python3-ev3dev` | [ev3dev-lang-python](https://github.com/Project516/ev3dev-lang-python), branch `python-ev3dev-trixie` |
| `ev3dev-trixie`, `ev3dev-trixie-archive`, `linux-image-ev3dev-ev3` | `build-packages.sh` in this repository |
| `micropython`, `libmbed*` | Unchanged from [Debian](https://packages.debian.org/source/trixie/micropython) ([mbedtls](https://packages.debian.org/source/trixie/mbedtls)), so that an upgrade can install them without the package list of Debian |

## Publish

`publish.sh` takes all current packages, builds the signed repository and pushes it to the `gh-pages` branch. Run it without arguments for the details.
