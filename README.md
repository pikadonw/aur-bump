# aur-bump

A command-line tool to update out-of-date AUR packages to a newer upstream version, build them, and install them locally.

Use this when an AUR package maintainer has not yet updated the package, but a new version is available from the upstream source.

## Requirements

- Arch Linux (or an Arch-based distribution)
- `git`
- `updpkgsums` (from the `pacman-contrib` package)
- `makepkg` (included with `pacman`)

Install the required dependency:

```
sudo pacman -S pacman-contrib
```

## Installation

Clone this repository and make the script executable:

```
git clone https://github.com/pikadonw/aur-bump.git
cd aur-bump
chmod +x aur-bump.sh
```

Optionally, copy the script to a directory on your PATH:

```
sudo cp aur-bump.sh /usr/local/bin/aur-bump
```

## Usage

```
aur-bump.sh [options] <package_name> <new_version>
```

### Options

| Option | Description |
|---|---|
| `-n`, `--dry-run` | Patch the PKGBUILD and display the diff. Do not build or install. |
| `-y`, `--noconfirm` | Skip the confirmation prompt before building. |
| `-h`, `--help` | Display the help message and exit. |

### Arguments

| Argument | Description |
|---|---|
| `package_name` | The name of the AUR package (e.g., `sidra-bin`). |
| `new_version` | The upstream version to update to (e.g., `0.4.0`). A leading `v` prefix is stripped automatically. |

## Examples

Update a package to a new version:

```
./aur-bump.sh sidra-bin 0.4.0
```

Preview the changes without building:

```
./aur-bump.sh --dry-run sidra-bin 0.4.0
```

Update without a confirmation prompt:

```
./aur-bump.sh -y sidra-bin 0.4.0
```

## How it works

1. The script queries `pacman` for the currently installed version of the package.
2. It clones the AUR git repository for the package into `~/aur-builds/<package_name>`.
3. It updates the `pkgver` field in the PKGBUILD to the specified version and resets `pkgrel` to 1.
4. It runs `updpkgsums` to download the new source files and recalculate checksums.
5. It displays the `git diff` of the PKGBUILD for review.
6. After confirmation, it runs `makepkg -sric` to build and install the package.

## Notes

- This tool operates on your local system only. It does not push changes to the AUR.
- Always review the PKGBUILD diff before confirming the build. The script pauses for this purpose.
- User data and application settings are not affected by package updates. They are stored separately from the application binaries.
- The build directory (`~/aur-builds/<package_name>`) is removed and recreated on each run.

## License

MIT
