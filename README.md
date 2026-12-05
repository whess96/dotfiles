# .files
Various configuration files for easy sharing across machines.

## Getting Started (macOS)
1. Install the Xcode Command Line Tools (provides `git`):
   ```
   xcode-select --install
   ```
2. Clone this repo into the home directory. Use HTTPS, since a new machine
   won't have an SSH key registered with GitHub yet:
   ```
   git clone https://github.com/whess96/dotfiles.git ~/.dotfiles
   ```
3. Run the setup script. It installs Homebrew if needed, installs the packages
   in the `Brewfile`, symlinks the configs into `$HOME` (backing up any existing
   files as `*.backup`), and installs the zsh and vim plugins:
   ```
   ~/.dotfiles/setup.sh
   ```
   The script is safe to re-run, e.g. after adding a package to the `Brewfile`.
4. Open a new terminal window.

Once an SSH key is set up with GitHub, switch the remote over:
```
git -C ~/.dotfiles remote set-url origin git@github.com:whess96/dotfiles.git
```

## Machine-specific config
`~/.aliases.sh` is sourced by `.zshrc` if it exists. Put aliases or settings
that shouldn't be shared across machines there.
