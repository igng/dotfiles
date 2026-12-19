#!/bin/sh
# Install neovim, tmux and stow if missing.
# POSIX sh: run with `sh install.sh`, `bash install.sh` or `zsh install.sh`.

set -eu

NVIM_URL="https://github.com/neovim/neovim/releases/latest/download/nvim-linux-x86_64.appimage"
NVIM_DIR="/opt/nvim"
NVIM_LINK="/usr/bin/nvim"

have() { command -v "$1" >/dev/null 2>&1; }

if [ "$(id -u)" -eq 0 ]; then
    SUDO=""
elif have sudo; then
    SUDO="sudo"
else
    echo "error: must be root or have sudo installed" >&2
    exit 1
fi

pkg_install() {
    if have pacman; then
        $SUDO pacman -S --needed --noconfirm "$@"
    elif have apt-get; then
        $SUDO apt-get update && $SUDO apt-get install -y "$@"
    elif have dnf; then
        $SUDO dnf install -y "$@"
    elif have zypper; then
        $SUDO zypper --non-interactive install "$@"
    elif have apk; then
        $SUDO apk add "$@"
    else
        echo "error: no supported package manager found" >&2
        return 1
    fi
}

install_nvim() {
    if [ "$(uname -s)" != "Linux" ] || [ "$(uname -m)" != "x86_64" ]; then
        echo "error: the neovim appimage is only fetched for linux x86_64" >&2
        return 1
    fi

    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' EXIT

    echo "Downloading neovim (latest stable appimage)..."
    if have curl; then
        curl -fL "$NVIM_URL" -o "$tmp/nvim.appimage"
    elif have wget; then
        wget -O "$tmp/nvim.appimage" "$NVIM_URL"
    else
        echo "error: curl or wget required" >&2
        return 1
    fi
    chmod +x "$tmp/nvim.appimage"

    $SUDO mkdir -p "$NVIM_DIR"
    $SUDO install -m 755 "$tmp/nvim.appimage" "$NVIM_DIR/nvim.appimage"
    target="$NVIM_DIR/nvim.appimage"

    # Appimages need FUSE; if it's missing, extract and use the unpacked binary (ref. instructions on neovim page about missing FUSE)
    if ! "$target" --version >/dev/null 2>&1; then
        echo "AppImage can't run (FUSE missing?), extracting instead..."
        (cd "$tmp" && ./nvim.appimage --appimage-extract >/dev/null)
        $SUDO rm -rf "$NVIM_DIR/squashfs-root"
        $SUDO mv "$tmp/squashfs-root" "$NVIM_DIR/squashfs-root"
        target="$NVIM_DIR/squashfs-root/AppRun"
    fi

    $SUDO ln -sf "$target" "$NVIM_LINK"
    trap - EXIT
    rm -rf "$tmp"
    echo "neovim linked at $NVIM_LINK"
}

link_vim() {
    # A symlink works from every shell, unlike an alias, and needs no rc edits.
    if have vim && [ "$(readlink -f "$(command -v vim)")" != "$(readlink -f "$NVIM_LINK")" ]; then
        echo "vim already installed, leaving it alone"
    else
        $SUDO ln -sf "$NVIM_LINK" /usr/bin/vim
        echo "vim -> nvim"
    fi
}

if have nvim; then
    echo "neovim: already installed"
else
    echo "Installing nvim"
    install_nvim
    link_vim
fi

install_tree_sitter() {
    # nvim-treesitter (main branch) builds its parsers with tree-sitter-cli
    # 0.26.1 or later, newer than distro packages such as Ubuntu 24.04's:
    # fetch the official release binary, as nvim-treesitter advises (not npm).
    if [ "$(uname -s)" != "Linux" ] || [ "$(uname -m)" != "x86_64" ]; then
        echo "error: the tree-sitter binary is only fetched for linux x86_64" >&2
        return 1
    fi

    tmp="$(mktemp -d)"
    curl -fL "https://github.com/tree-sitter/tree-sitter/releases/latest/download/tree-sitter-linux-x64.gz" \
        -o "$tmp/tree-sitter.gz"
    gunzip "$tmp/tree-sitter.gz"
    $SUDO install -m 755 "$tmp/tree-sitter" /usr/local/bin/tree-sitter
    rm -rf "$tmp"
    echo "tree-sitter installed at /usr/local/bin/tree-sitter"
}

echo "=== Installing packages"
# Entries are binary:package when the package is named differently from the
# binary it provides. Besides the basics, what the nvim config relies on:
#   cc      C compiler, to build Tree-sitter parsers
#   gdb     C/C++ debugger (nvim-dap talks to it directly, gdb 14+)
#   rg      ripgrep, for Telescope's live_grep and grep_string
TO_INSTALL=(curl git stow tmux zsh cc:gcc gdb rg:ripgrep)
# Install required packages
for entry in "${TO_INSTALL[@]}"; do
    bin="${entry%%:*}"
    pkg="${entry#*:}"
    [[ "$bin" == "nvim" ]] && continue
    if have "$bin"; then
        echo "\t$pkg: already installed"
    else
        echo "\tInstalling $pkg..."
        pkg_install "$pkg"
    fi
done

# fd, for Telescope's find_files: the package is fd-find on Debian/Ubuntu and
# Fedora, and Debian names the binary fdfind (Telescope finds either name).
if have fd || have fdfind; then
    echo "\tfd: already installed"
else
    echo "\tInstalling fd..."
    if have apt-get || have dnf; then
        pkg_install fd-find
    else
        pkg_install fd
    fi
fi

# tree-sitter-cli, at least 0.26.1 (see install_tree_sitter).
ts_version="$(tree-sitter --version 2>/dev/null | awk '{print $2}' || true)"
if [ -n "$ts_version" ] \
    && [ "$(printf '%s\n' 0.26.1 "$ts_version" | sort -V | head -n 1)" = "0.26.1" ]; then
    echo "\ttree-sitter $ts_version: already installed"
else
    echo "\tInstalling tree-sitter..."
    install_tree_sitter
fi

# Install oh-my-zsh (it should not ask to setup zsh as default)
if [ ! -d ~/.oh-my-zsh ]; then
    CHSH=no RUNZSH=no sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
fi

# Install devcontainer 
if command -v devcontainer >/dev/null 2>&1; then
    echo "\tdevcontainer: already installed"
else
    echo "\tInstalling devcontainer..."
    curl -fsSL https://raw.githubusercontent.com/devcontainers/cli/main/scripts/install.sh | sh
fi

# Move existing files into _bak
if [ -f ~/.zshrc ]; then
    echo "\tMoving ~/.zshrc into ~/.zshrc_bak"
    mv ~/.zshrc ~/.zshrc_bak
fi

if [ -f ~/.tmux.conf ]; then
    echo "\tMoving ~/.tmux.conf into ~/.tmux.conf_bak"
    mv ~/.tmux.conf ~/.tmux.conf_bak
fi

# Stow every package (git, nvim, tmux, zsh, ...) into $HOME.
echo "=== Stowing packages"
DOTFILES_DIR="${HOME}/dotfiles"
cd "${DOTFILES_DIR}"
TO_STOW=(git nvim tmux zsh)
for pkg in "${TO_STOW[@]}"; do
    echo "\tStowing $pkg..."
    stow --restow --target="$HOME" "$pkg" || echo "warning: failed to stow $pkg (conflicts?)" >&2
done

set +eu
