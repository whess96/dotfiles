#!/usr/bin/env bash
#
# Bootstrap a macOS machine from this dotfiles repo.
#
# Usage: ~/.dotfiles/setup.sh
#
# Safe to re-run: every step checks whether it has already been done.

set -euo pipefail

export DOTDIR="${DOTDIR:-$HOME/.dotfiles}"

info() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m==>\033[0m %s\n' "$*" >&2; }

# Clone a git repo into a directory unless it already exists.
clone() {
    local url=$1 dest=$2
    shift 2
    [ -d "$dest" ] || git clone --depth=1 "$@" "$url" "$dest"
}

# Symlink $1 to $2. An existing file at $2 that isn't already a symlink is
# moved aside to $2.backup instead of being overwritten.
link() {
    local src=$1 dest=$2
    if [ -e "$dest" ] && [ ! -L "$dest" ]; then
        warn "Backing up existing $dest to $dest.backup"
        mv "$dest" "$dest.backup"
    fi
    ln -sfn "$src" "$dest"
    info "Linked $dest -> $src"
}

if [ "$(uname -s)" != "Darwin" ]; then
    warn "This script only supports macOS."
    exit 1
fi

# --- Xcode Command Line Tools (provides git, clang, make) -------------------
if ! xcode-select -p >/dev/null 2>&1; then
    info "Installing Xcode Command Line Tools"
    xcode-select --install
    warn "Re-run this script once the Command Line Tools installer finishes."
    exit 1
fi

# --- Homebrew ----------------------------------------------------------------
find_brew() {
    local b
    for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
        [ -x "$b" ] && { echo "$b"; return; }
    done
}

brew_bin=$(find_brew || true)
if [ -z "$brew_bin" ]; then
    info "Installing Homebrew"
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    brew_bin=$(find_brew)
fi
# A fresh Homebrew install isn't on PATH until shellenv is evaluated.
eval "$("$brew_bin" shellenv)"

info "Installing Homebrew packages from Brewfile"
brew update
brew bundle --file="$DOTDIR/Brewfile"

# --- Symlinks ----------------------------------------------------------------
link "$DOTDIR/.zsh/.zshrc"     "$HOME/.zshrc"
link "$DOTDIR/.vim/vimrc"      "$HOME/.vimrc"
link "$DOTDIR/.vim/.ideavimrc" "$HOME/.ideavimrc"
link "$DOTDIR/.gitconfig"      "$HOME/.gitconfig"

# --- zsh: oh-my-zsh, powerlevel10k and plugins --------------------------------
omz=$DOTDIR/.zsh/.oh-my-zsh
zsh_custom=$omz/custom
clone https://github.com/ohmyzsh/ohmyzsh.git                     "$omz"
clone https://github.com/romkatv/powerlevel10k.git               "$zsh_custom/themes/powerlevel10k"
clone https://github.com/zsh-users/zsh-autosuggestions.git       "$zsh_custom/plugins/zsh-autosuggestions"
clone https://github.com/zsh-users/zsh-syntax-highlighting.git   "$zsh_custom/plugins/zsh-syntax-highlighting"

# --- vim: Vundle and plugins ---------------------------------------------------
mkdir -p "$DOTDIR/.vim/undodir"
clone https://github.com/VundleVim/Vundle.vim.git "$DOTDIR/.vim/bundle/Vundle.vim"

info "Installing vim plugins"
# -es runs vim headless; it exits non-zero on any vimrc warning, so don't
# let that abort the script.
vim -es -u "$HOME/.vimrc" -i NONE +PluginInstall +qall </dev/null || true

# Vundle ignores vim-plug style 'do' hooks, so run the post-install steps here.
ycm_dir=$DOTDIR/.vim/bundle/youcompleteme
if [ -d "$ycm_dir" ] && ! compgen -G "$ycm_dir/third_party/ycmd/ycm_core*.so" >/dev/null; then
    info "Compiling YouCompleteMe (this takes a few minutes)"
    (cd "$ycm_dir" && git submodule update --init --recursive && python3 install.py)
fi

if [ ! -x "$(go env GOPATH)/bin/gopls" ]; then
    info "Installing vim-go binaries"
    vim -es -u "$HOME/.vimrc" -i NONE +GoInstallBinaries +qall </dev/null || true
fi

info "Done! Open a new terminal window to load the new shell config."
