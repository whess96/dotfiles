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
3. Run the setup script from Terminal.app, so it can configure iTerm2:
   ```
   ~/.dotfiles/setup.sh
   ```
   It is safe to re-run, e.g. after adding a package to the `Brewfile`. It:
   - installs Homebrew, the packages in the `Brewfile`, and iTerm2
   - symlinks the configs into `$HOME`, backing up existing files as `*.backup`
   - installs the zsh and vim plugins
   - installs the iTerm2 "Dotfiles" profile and makes it the default
   - applies the macOS preferences in `macos.sh` (set `SKIP_MACOS=1` to skip)
   - creates an SSH key if needed and adds a `github.com` entry to
     `~/.ssh/config`
4. Open a new terminal window (iTerm2). Log out and back in for every macOS
   preference to take effect.

Once the SSH key is added to GitHub (https://github.com/settings/keys), switch
the remote over:
```
git -C ~/.dotfiles remote set-url origin git@github.com:whess96/dotfiles.git
```

## iTerm2 profile
`app_settings/iterm/dotfiles-profile.json` is linked into iTerm2's
`DynamicProfiles` folder, so iTerm picks up changes to it automatically. iTerm
doesn't save UI edits to a dynamic profile, so change the JSON instead. To
turn a setting changed in the UI into JSON, use Settings > Profiles > Other
Actions > Copy Profile as JSON.

## Machine-specific config
These files aren't tracked, and are only used if they exist:
- `~/.aliases.sh`: sourced by `.zshrc`, for local aliases and settings.
- `~/.gitconfig.local`: included at the end of `.gitconfig`, so it can
  override anything, e.g. a work email:
  ```
  [user]
    email = me@work.com
  ```
