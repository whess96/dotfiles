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

# iTerm2 is installed here, not in the Brewfile, because `brew bundle` fails
# when the app already exists from a non-Homebrew install.
[ -d /Applications/iTerm.app ] || brew install --cask iterm2

# --- Symlinks ----------------------------------------------------------------
link "$DOTDIR/.zsh/.zshrc"     "$HOME/.zshrc"
link "$DOTDIR/.vim/vimrc"      "$HOME/.vimrc"
link "$DOTDIR/.vim/.ideavimrc" "$HOME/.ideavimrc"
link "$DOTDIR/.gitconfig"      "$HOME/.gitconfig"
link "$DOTDIR/.gitignore_global" "$HOME/.gitignore_global"

# --- iTerm2 profile ---------------------------------------------------------------
# iTerm loads any JSON in DynamicProfiles and reloads it when the file changes,
# so the profile stays in sync with this repo. Edits made in iTerm's UI to a
# dynamic profile are not saved, so make changes in the JSON file instead.
iterm_profile=$DOTDIR/app_settings/iterm/dotfiles-profile.json
iterm_dir="$HOME/Library/Application Support/iTerm2/DynamicProfiles"
mkdir -p "$iterm_dir"
link "$iterm_profile" "$iterm_dir/dotfiles-profile.json"

iterm_guid=$(plutil -extract Profiles.0.Guid raw -o - "$iterm_profile")
if [ "$(defaults read com.googlecode.iterm2 "Default Bookmark Guid" 2>/dev/null || true)" != "$iterm_guid" ]; then
    if ps -axo comm= | grep -q '/iTerm.app/Contents/MacOS/iTerm2$'; then
        # iTerm rewrites its preferences when it quits, which would undo this.
        warn "iTerm2 is running, so its default profile wasn't changed. Either quit"
        warn "iTerm2 and re-run this script from Terminal, or pick the 'Dotfiles'"
        warn "profile in iTerm2 > Settings > Profiles > Other Actions > Set as Default."
    else
        defaults write com.googlecode.iterm2 "Default Bookmark Guid" -string "$iterm_guid"
        info "Set the 'Dotfiles' profile as iTerm2's default"
    fi
fi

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

# --- macOS preferences -------------------------------------------------------------
if [ -n "${SKIP_MACOS:-}" ]; then
    info "SKIP_MACOS is set, not applying macOS preferences"
else
    "$DOTDIR/macos.sh"
fi

# --- SSH key and GitHub ----------------------------------------------------------
# These steps prompt for input, so they only run in an interactive terminal.
if [ -t 0 ]; then
    ssh_key=$HOME/.ssh/id_ed25519
    if [ ! -f "$ssh_key" ]; then
        info "Generating an SSH key at $ssh_key"
        mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh"
        ssh-keygen -t ed25519 -C "$(git config --global user.email)" -f "$ssh_key"
    fi

    # Keep the key's passphrase in the macOS keychain and load it automatically.
    ssh_config=$HOME/.ssh/config
    if ! grep -qs '^Host github.com' "$ssh_config"; then
        info "Adding a github.com entry to $ssh_config"
        printf '\nHost github.com\n  AddKeysToAgent yes\n  UseKeychain yes\n  IdentityFile %s\n' \
            "$ssh_key" >>"$ssh_config"
        chmod 600 "$ssh_config"
    fi

    if ! gh auth status >/dev/null 2>&1; then
        info "Logging in to GitHub (choose to upload your SSH public key when asked)"
        gh auth login --hostname github.com --git-protocol ssh --web
    fi

    # The README clones over HTTPS; switch to SSH now that a key is set up.
    origin=$(git -C "$DOTDIR" remote get-url origin 2>/dev/null || true)
    if [[ $origin == https://github.com/* ]]; then
        ssh_origin="git@github.com:${origin#https://github.com/}"
        git -C "$DOTDIR" remote set-url origin "$ssh_origin"
        info "Switched the dotfiles remote to $ssh_origin"
    fi
else
    info "Not an interactive terminal, skipping SSH key and GitHub login"
fi

info "Done! Open a new terminal window to load the new shell config."
