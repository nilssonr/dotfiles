# Dotfiles

Config for Ghostty, tmux, Neovim, zsh, yazi, yabai and skhd on an Apple Silicon Mac. Each folder is symlinked to `~/.config/<name>`, so an edit in this repo is an edit to the live config.

## Set up a new Mac

Install the Xcode tools (`xcode-select --install`) and [Homebrew](https://brew.sh), then:

```sh
git clone https://github.com/nilssonr/dotfiles.git ~/Code/nilssonr/dotfiles
mkdir -p ~/.config
for d in ghostty tmux nvim zsh yazi yabai skhd; do
  ln -snf ~/Code/nilssonr/dotfiles/$d ~/.config/$d
done
echo 'export ZDOTDIR="$HOME/.config/zsh"' > ~/.zshenv

brew install zsh tmux neovim fzf fnm ripgrep fd git gh lazygit tree-sitter llvm make
# yazi, and what its previews use for video, archives, PDFs and other images
brew install yazi ffmpeg sevenzip poppler imagemagick
ya pkg install   # yazi plugins listed in yazi/package.toml
brew install asmvik/formulae/yabai asmvik/formulae/skhd
brew install --cask ghostty font-jetbrains-mono-nerd-font

git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git ~/.config/zsh/oh-my-zsh
git clone --depth=1 https://github.com/zsh-users/zsh-autosuggestions.git \
  ~/.config/zsh/oh-my-zsh/custom/plugins/zsh-autosuggestions
git clone https://github.com/tmux-plugins/tpm ~/.config/tmux/plugins/tpm

# tmux and Ghostty start Homebrew's zsh by its full path
echo /opt/homebrew/bin/zsh | sudo tee -a /etc/shells
chsh -s /opt/homebrew/bin/zsh

yabai --start-service
skhd --start-service
```

Then:

1. Allow yabai and skhd under System Settings → Privacy & Security → Accessibility.
2. Open tmux and press `Ctrl+Space`, then `I`, to install its plugins.
3. Open `nvim` and confirm the plugin install. Versions come from `nvim/nvim-pack-lock.json`.
4. Install the [language tools](#language-tools) you need. Neovim downloads none of them.

## Apply a change

| Config | How |
|---|---|
| tmux | `tmux source-file ~/.config/tmux/tmux.conf`. Removing a `bind` line does not unbind the key in a running server. |
| yazi | Quit and start it again |
| Neovim | Restart it |
| Ghostty | `Cmd+Shift+,` |
| zsh | `exec zsh` |
| yabai | `yabai --restart-service` |
| skhd | Reloads when the file is saved |

## Keys

### Windows (yabai and skhd)

| Key | Action |
|---|---|
| `Alt+h/j/k/l` | Focus the window left, down, up, right |
| `Shift+Alt+h/j/k/l` | Move the window |
| `Ctrl+Alt+h/j/k/l` | Resize the window (left Ctrl) |
| `Ctrl+Alt+e` | Give all windows equal space (left Ctrl) |
| `Alt+f` | Fill the desktop with this window, and back |
| `Shift+Alt+f` | macOS fullscreen |
| `Shift+Alt+Space` | Float or tile the window |
| `Shift+Alt+1` to `5` | Move the window to that desktop |
| `Cmd+Alt+Enter` | Open Ghostty |

A window can only be moved to a normal desktop. An app in macOS fullscreen has its own space, which takes a number but accepts no windows:

```console
$ yabai -m window --space 2
can not move window to a macOS fullscreen space!
```

Add desktops in Mission Control with the `+` at the top right. System Integrity Protection can stay on; nothing in `yabairc` or `skhdrc` needs yabai's scripting addition.

### tmux

The prefix is `Ctrl+Space`.

| Key | Action |
|---|---|
| `Ctrl+Tab` / `Ctrl+Shift+Tab` | Next or previous session. Keep holding `Ctrl` for a list, release to switch, `Esc` to cancel. |
| `prefix f` | Pick a session. A name that matches nothing creates that session. |
| `prefix R` | Rename the session |
| `prefix c` | New window, in `$HOME` |
| `prefix v` / `prefix h` | Split side by side or stacked, in the current folder |
| `Ctrl+h/j/k/l` | Move between panes and Neovim splits |
| `prefix H/J/K/L` | Resize the pane. Repeat the letter without the prefix. |
| `prefix E` | Even out all panes without moving them |

### zsh

| Key | Action |
|---|---|
| `Ctrl+P`, or `p` and Enter | Jump to a project, meaning any folder two levels under `~/Code` |
| `Ctrl+R` | Search history |
| `Ctrl+T` | Insert a file path |

### yazi

Start it with `y`, which leaves the shell in the folder yazi was in when you quit. Press `F1` or `~` for every key.

| Key | Action |
|---|---|
| `h/j/k/l` | Parent folder, down, up, open (folders and files) |
| `Space` | Select the file |
| `y` / `x` / `p` | Copy / cut / paste, into the folder under the cursor if there is one. `P` pastes over files with the same name. Works across yazis in different tmux panes. |
| `d` / `a` / `r` | Move to the Trash / create (end the name with `/` for a folder) / rename |
| `i` | Quick Look the selected files, or the one under the cursor |
| `s` / `S` | Find files by name / by content |
| `z` | Jump to a file or folder with fzf |
| `\` | Two panes side by side. `Tab` switches pane; `F5` / `F6` copy / move to the other one. |
| `T` | Maximize or restore the preview |
| `t t` | New tab |
| `w` | File transfers in progress. `x` cancels one; `q` or `Esc` closes the list. |
| `.` | Show hidden files |

Git status shows as a letter after the size: `M` changed, `A` added, `D` deleted, `?` untracked, `U` conflict.

Image previews inside tmux need the passthrough lines in `tmux/tmux.conf` and a full `tmux kill-server`; reloading the config is not enough.

### Neovim

The leader is `Space`. Press it and wait to see what can follow.

| Key | Action |
|---|---|
| **Find** | |
| `Space ff` / `Space fg` | Files / text in files |
| `Space Space` | Open buffers |
| `Space fs` / `Space fS` | Symbols in the file / project |
| `Space ft` / `Space fh` | TODO comments / help |
| `Space e` | File tree |
| **Code** | |
| `gd` / `gr` / `gi` / `gy` | Definition / references / implementation / type |
| `K` | Docs for the word under the cursor |
| `Space ca` / `Space cr` | Code action / rename |
| `Space cf` / `Space ch` | Format / toggle inlay hints |
| `Space cd` / `Space cl` | Error on this line / run code lens |
| `]d` / `[d` | Next / previous problem |
| `Space xx` / `Space xX` | Problems in the workspace / file |
| `Space xq` / `Space xl` | Quickfix list / location list |
| `Space lR` | Restart the C# server |
| **Git** | |
| `Space gg` | Status, staging and commits |
| `Space gd` | Diff uncommitted changes. Press again to close any diff. |
| `Space gD` | Diff against a branch you pick, or a commit or range you type |
| `Space gl` / `Space gf` | History of the repo / file |
| `Space gb` | Branches |
| `]h` / `[h` | Next / previous change |
| **Debug** | |
| `F5` | Start or continue |
| `F10` / `F11` / `F12` | Step over / into / out |
| `Space db` / `Space dB` | Breakpoint / with a condition |
| `Space dr` | Console |
| **Edit** | |
| `af` `if` `ac` `ic` `aa` `ia` | Around or inside a function, class or argument |
| `]m` / `[m` / `]]` / `[[` | Next or previous function / class |
| `Space a` / `Space A` | Swap the argument with the next / previous one |
| `ys` / `ds` / `cs` | Add, delete or change surrounding quotes and brackets |
| `Ctrl+n` (insert) | Open completion, since tmux takes `Ctrl+Space` |
| `Space mr` | Toggle rendered Markdown |
| **Files** | |
| `Space w` | Save, which also formats |
| `Space q` / `Space Q` | Close the window / quit, asking about unsaved files |
| `Space bd` / `Space bD` | Close the buffer / all buffers |

## Language tools

Neovim skips a missing language server without a message; `:checkhealth vim.lsp` shows what is running. Files are formatted on save.

```sh
# Web and React Native
brew install typescript-language-server vscode-langservers-extracted prettier prettierd
npm install -g @angular/language-server
# Shell, YAML, TOML, Lua, XML
brew install bash-language-server shellcheck shfmt yaml-language-server tombi \
  lua-language-server stylua libxml2
# Go
brew install go gopls delve && go install golang.org/x/tools/cmd/goimports@latest
# Rust
rustup component add rust-analyzer clippy rustfmt
# C#
dotnet tool install -g roslyn-language-server --prerelease
# Erlang
brew install erlang-language-platform && elp-eqwalizer-sync
```

**Install Node-based servers with Homebrew, not npm.** `npm install -g` adds them to one Node version only, so they disappear in a project whose `.nvmrc` makes fnm switch to another. The Angular server has no Homebrew formula and has to be installed once per Node version.

**Erlang:** run `elp-eqwalizer-sync` again after each upgrade of `erlang-language-platform`.

**LESS** has completion, errors and formatting like CSS and SCSS, but is highlighted by Vim's older syntax rules: nvim-treesitter has no LESS parser.

### Debuggers

Go works once `delve` is installed. The other two are manual.

JavaScript and TypeScript, using the [vscode-js-debug](https://github.com/microsoft/vscode-js-debug) release:

```sh
mkdir -p ~/.local/share/nvim/dap
gh release download -R microsoft/vscode-js-debug -p 'js-debug-dap-*.tar.gz' -D /tmp
tar -xzf /tmp/js-debug-dap-*.tar.gz -C ~/.local/share/nvim/dap
```

C#, building [netcoredbg](https://github.com/Samsung/netcoredbg) from source:

```sh
brew install cmake ninja
git clone https://github.com/Samsung/netcoredbg.git ~/Code/tools/netcoredbg
cd ~/Code/tools/netcoredbg && git checkout 3.1.3-1062
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$HOME/.local/netcoredbg"
ninja -C build install
mkdir -p ~/.local/bin
ln -sf ~/.local/netcoredbg/netcoredbg ~/.local/bin/netcoredbg
```

## Change the Neovim config

- **Add a plugin:** add it to `vim.pack.add` in `nvim/lua/core/pack.lua` and its setup to `nvim/lua/plugins/`.
- **Update plugins:** run `:lua vim.pack.update()` and commit `nvim/nvim-pack-lock.json`.
- **Add a language server:** add `nvim/lsp/<name>.lua` and its name to the list in `nvim/init.lua`. C# is not in the list because roslyn.nvim starts its own server.
- **Change a formatter:** edit `nvim/lua/plugins/conform.lua`.
- **Run the config's own tests**, which print nothing when they pass:

  ```sh
  for t in nvim/tests/*.lua; do nvim --clean --headless -l "$t" || echo "FAIL $t"; done
  ```
