#!/usr/bin/env bash

# fish_install.sh - Script to install Fish Shell in Git Bash (Windows)
# Fixes download, .zst extraction, and temporary directory cleanup.

set -e

# Save original directory
ORIG_DIR=$(pwd)

# Create temporary directory for downloads
TMP_DIR="./tmp/fish-install"
mkdir -p "$TMP_DIR"

echo "Retrieving the latest package index from MSYS2 repository..."
REPO_URL="https://repo.msys2.org/msys/x86_64"

# Download repository index following redirects (-L)
curl -sL "$REPO_URL/" > "$TMP_DIR/index.html"

# Find the latest package names
FISH_PKG=$(grep -oE 'fish-[0-9.]+-[0-9]+-x86_64\.pkg\.tar\.zst' "$TMP_DIR/index.html" | sort -V | tail -n 1)
GCC_PKG=$(grep -oE 'gcc-libs-[0-9.]+-[0-9]+-x86_64\.pkg\.tar\.zst' "$TMP_DIR/index.html" | sort -V | tail -n 1)
PCRE8_PKG=$(grep -oE 'libpcre2_8-[0-9.]+-[0-9]+-x86_64\.pkg\.tar\.zst' "$TMP_DIR/index.html" | sort -V | tail -n 1)
PCRE32_PKG=$(grep -oE 'libpcre2_32-[0-9.]+-[0-9]+-x86_64\.pkg\.tar\.zst' "$TMP_DIR/index.html" | sort -V | tail -n 1)

# Validate whether the package names were successfully found
if [ -z "$FISH_PKG" ] || [ -z "$GCC_PKG" ] || [ -z "$PCRE8_PKG" ] || [ -z "$PCRE32_PKG" ]; then
    echo "Error: Failed to resolve the latest packages from the repository." >&2
    echo "Detected package details:" >&2
    echo "-> fish: ${FISH_PKG:-Not found}" >&2
    echo "-> gcc-libs: ${GCC_PKG:-Not found}" >&2
    echo "-> libpcre2_8: ${PCRE8_PKG:-Not found}" >&2
    echo "-> libpcre2_32: ${PCRE32_PKG:-Not found}" >&2
    exit 1
fi

echo "Downloading the latest packages to temporary directory..."
echo "-> $FISH_PKG"
echo "-> $GCC_PKG"
echo "-> $PCRE8_PKG"
echo "-> $PCRE32_PKG"

# Move to temporary directory for downloading
cd "$TMP_DIR"

curl -LO "$REPO_URL/$FISH_PKG" \
     -LO "$REPO_URL/$GCC_PKG" \
     -LO "$REPO_URL/$PCRE8_PKG" \
     -LO "$REPO_URL/$PCRE32_PKG"

# Robust extraction function to handle .pkg.tar.zst files in Windows/Git Bash
extract_zst() {
    local pkg_file="$1"
    local dest_dir_posix="/"
    local dest_dir_win=$(cd "$dest_dir_posix" && pwd -W)
    
    # 1. Try using Windows native tar.exe (supports .zst natively in Win 10/11)
    local win_tar=""
    if [ -f "/c/Windows/System32/tar.exe" ]; then
        win_tar="/c/Windows/System32/tar.exe"
    elif [ -f "/c/windows/system32/tar.exe" ]; then
        win_tar="/c/windows/system32/tar.exe"
    elif [ -f "C:/Windows/System32/tar.exe" ]; then
        win_tar="C:/Windows/System32/tar.exe"
    fi

    if [ -n "$win_tar" ]; then
        echo "   [tar.exe] Extracting $pkg_file to $dest_dir_win..."
        "$win_tar" -xf "$pkg_file" -C "$dest_dir_win"
        return 0
    fi

    # 2. Try using zstd if installed in PATH
    if command -v zstd >/dev/null 2>&1; then
        echo "   [zstd] Extracting $pkg_file to $dest_dir_posix..."
        tar -xf "$pkg_file" -C "$dest_dir_posix"
        return 0
    fi

    # 3. Try using 7z if installed in PATH
    if command -v 7z >/dev/null 2>&1; then
        echo "   [7z] Extracting $pkg_file to $dest_dir_posix..."
        7z x "$pkg_file" -so 2>/dev/null | tar -xf - -C "$dest_dir_posix"
        return 0
    fi

    # 4. Try using 7za if installed in PATH
    if command -v 7za >/dev/null 2>&1; then
        echo "   [7za] Extracting $pkg_file to $dest_dir_posix..."
        7za x "$pkg_file" -so 2>/dev/null | tar -xf - -C "$dest_dir_posix"
        return 0
    fi

    echo "Error: Unable to extract $pkg_file." >&2
    return 1
}

echo "Extracting files to Git Bash system (/)..."
extract_zst "$FISH_PKG"
extract_zst "$GCC_PKG"
extract_zst "$PCRE8_PKG"
extract_zst "$PCRE32_PKG"

# Return to the original directory to clean up the temporary folder
cd "$ORIG_DIR"
rm -rf "$TMP_DIR"

echo "Done! Please test by typing: fish"
