#!/bin/bash
set -e

# ANSI Color Codes
BOLD='\033[1m'
BLUE='\033[34;1m'
GREEN='\033[32;1m'
YELLOW='\033[33;1m'
RED='\033[31;1m'
RESET='\033[0m'

usage() {
    echo -e "${BOLD}Usage:${RESET} $0 [options] <aur_package_name> <new_version>"
    echo ""
    echo -e "${BOLD}Description:${RESET}"
    echo "  Bump the version of an out-of-date AUR package, update checksums,"
    echo "  and build/install it locally."
    echo ""
    echo -e "${BOLD}Options:${RESET}"
    echo "  -n, --dry-run     Patch PKGBUILD and display diff without building or installing."
    echo "  -y, --noconfirm   Skip interactive prompt before building."
    echo "  -h, --help        Display this help message and exit."
    echo ""
    echo -e "${BOLD}Examples:${RESET}"
    echo "  $0 sidra-bin 0.4.0"
    echo "  $0 --dry-run sidra-bin 0.4.0"
    echo "  $0 -y sidra-bin 0.4.0"
    exit 0
}

DRY_RUN=0
NOCONFIRM=0
POSITIONAL_ARGS=()

while [[ $# -gt 0 ]]; do
    case "$1" in
        -h|--help)
            usage
            ;;
        -n|--dry-run)
            DRY_RUN=1
            shift
            ;;
        -y|--noconfirm)
            NOCONFIRM=1
            shift
            ;;
        -*)
            echo -e "${RED}Error: Unknown option $1${RESET}"
            exit 1
            ;;
        *)
            POSITIONAL_ARGS+=("$1")
            shift
            ;;
    esac
done

if [ "${#POSITIONAL_ARGS[@]}" -ne 2 ]; then
    echo -e "${RED}Error: Missing required arguments.${RESET}"
    echo "Run '$0 --help' for usage options."
    exit 1
fi

PKG_NAME="${POSITIONAL_ARGS[0]}"
NEW_VER="${POSITIONAL_ARGS[1]}"
NEW_VER="${NEW_VER#v}" # Strip optional leading 'v'
BUILD_DIR="${HOME}/aur-builds/${PKG_NAME}"

# Dependency checks
if ! command -v updpkgsums &> /dev/null; then
    echo -e "${RED}Error: updpkgsums is required but not installed.${RESET}"
    echo -e "${YELLOW}Please run: sudo pacman -S pacman-contrib${RESET}"
    exit 1
fi

if ! command -v git &> /dev/null; then
    echo -e "${RED}Error: git is required but not installed.${RESET}"
    exit 1
fi

# Check currently installed version
INSTALLED_VER=$(pacman -Q "$PKG_NAME" 2>/dev/null | awk '{print $2}' || echo "Not installed")

echo -e "${BLUE}==>${RESET} ${BOLD}Package:${RESET}   ${PKG_NAME}"
echo -e "${BLUE}==>${RESET} ${BOLD}Installed:${RESET} ${INSTALLED_VER}"
echo -e "${BLUE}==>${RESET} ${BOLD}Target:${RESET}    ${NEW_VER}-1"
echo ""

mkdir -p "$HOME/aur-builds"
if [ -d "$BUILD_DIR" ]; then
    echo -e "${BLUE}==>${RESET} Cleaning up previous build directory..."
    rm -rf "$BUILD_DIR"
fi

echo -e "${BLUE}==>${RESET} Cloning AUR repository..."
git clone --quiet "https://aur.archlinux.org/${PKG_NAME}.git" "$BUILD_DIR"
cd "$BUILD_DIR"

if [ ! -f PKGBUILD ]; then
    echo -e "${RED}Error: PKGBUILD not found in the cloned repository.${RESET}"
    exit 1
fi

echo -e "${BLUE}==>${RESET} Updating pkgver to ${NEW_VER}..."
sed -i "s/^pkgver=.*/pkgver=${NEW_VER}/" PKGBUILD
sed -i "s/^pkgrel=.*/pkgrel=1/" PKGBUILD

echo -e "${BLUE}==>${RESET} Updating checksums (downloading sources)..."
updpkgsums >/dev/null 2>&1 || updpkgsums

echo ""
echo -e "${BOLD}==> Review changes made to PKGBUILD:${RESET}"
git diff --color PKGBUILD || git diff PKGBUILD

if [ "$DRY_RUN" -eq 1 ]; then
    echo ""
    echo -e "${GREEN}==> Dry run complete. No packages were built or installed.${RESET}"
    exit 0
fi

if [ "$NOCONFIRM" -eq 0 ]; then
    echo ""
    read -p "Proceed with build and install? [Y/n] " -n 1 -r
    echo ""
    if [[ $REPLY =~ ^[Nn]$ ]]; then
        echo -e "${YELLOW}Aborted by user.${RESET}"
        exit 0
    fi
fi

echo -e "${BLUE}==>${RESET} Building and installing package..."
makepkg -sric

echo ""
echo -e "${GREEN}==> Success! ${PKG_NAME} has been updated and installed.${RESET}"
