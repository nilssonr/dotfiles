# Dotfiles

Terminal-first, explicit, reproducible development environment for macOS (Apple Silicon).

## Principles

- **Terminal-first**: Ghostty + tmux + Neovim — no Electron IDE
- **Explicit tooling**: language servers, debuggers, and formatters are installed manually (no Mason, no silent binary downloads)
- **Reproducible**: configuration is versioned; Neovim plugins are pinned via `nvim-pack-lock.json`
- **Consistent theme**: GitHub Dark Dimmed across terminal, editor, and tmux
- **Minimal UI**: no icons, no italics, text-first affordances (ASCII glyphs everywhere)
- **XDG layout**: everything lives under `~/.config`

## Platform

- Primary: **macOS (Apple Silicon)**
- macOS-only: `yabai/`, `skhd/`
- Cross-platform-ish: `tmux/` (battery script supports macOS via `pmset` and Linux via `upower`)

---

## Repository layout

Each directory maps directly to `~/.config/<name>`:

| Directory    | Purpose                                |
|------------- |----------------------------------------|
| `ghostty/`   | Terminal emulator config + color theme |
| `tmux/`      | tmux config, scripts, TPM plugins      |
| `nvim/`      | Neovim (Lua, native `vim.pack`)        |
| `zsh/`       | Shell config (requires `ZDOTDIR`)      |
| `yabai/`     | Tiling window manager (macOS)          |
| `skhd/`      | Hotkey daemon (macOS)                  |

---

## Quickstart (new machine)

```sh
# 1. Prerequisites
xcode-select --install
# Install Homebrew from https://brew.sh

# 2. Clone
git clone https://github.com/nilssonr/dotfiles.git ~/Code/dotfiles

# 3. Symlink config directories into ~/.config
DOTFILES="$HOME/Code/dotfiles"
mkdir -p "$HOME/.config"
for d in ghostty tmux nvim zsh yabai skhd; do
  ln -snf "$DOTFILES/$d" "$HOME/.config/$d"
done

# 4. ZDOTDIR
echo 'export ZDOTDIR="$HOME/.config/zsh"' > ~/.zshenv

# 5. Homebrew packages
brew install zsh tmux neovim fzf fnm ripgrep fd git tree-sitter llvm make lazygit gh stylua
brew install --cask ghostty font-jetbrains-mono-nerd-font

# 5b. Login shell: Homebrew zsh (tmux.conf and ghostty/config.ghostty point at it)
echo /opt/homebrew/bin/zsh | sudo tee -a /etc/shells
chsh -s /opt/homebrew/bin/zsh

# 6. Oh My Zsh + autosuggestions
git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git ~/.config/zsh/oh-my-zsh
git clone --depth=1 https://github.com/zsh-users/zsh-autosuggestions.git \
  ~/.config/zsh/oh-my-zsh/custom/plugins/zsh-autosuggestions

# 7. TPM
mkdir -p ~/.config/tmux/plugins
git clone https://github.com/tmux-plugins/tpm ~/.config/tmux/plugins/tpm
```

After cloning, open tmux and press `prefix + I` to install tmux plugins, then open nvim — plugins install automatically on first launch via `vim.pack`. Run `:checkhealth` to confirm.

Language-specific tools (formatters, debuggers, extra servers) are installed on demand — see the Neovim sections below.

---

## Neovim

### Architecture

Targets **Neovim 0.12**. Uses native `vim.pack` for plugins, `vim.lsp.config`/`vim.lsp.enable` for language servers, and `blink.cmp` for completion. No profile system.

```
nvim/
  init.lua                  -- entry point: leader, core modules, LSP enable, startup screen
  nvim-pack-lock.json       -- vim.pack lock file (commit after updates)
  lua/
    core/
      options.lua           -- editor options
      keymaps.lua           -- global keymaps + LspAttach buffer keymaps
      autocmds.lua          -- autocommands (yank highlight, format-on-save, etc.)
      diagnostics.lua       -- diagnostic UI config
      format.lua            -- format entry point (conform→LSP) + xmllint helper for XML
      pack.lua              -- vim.pack.add() calls + plugin loading (immediate/deferred/lazy)
      util.lua              -- shared helpers
    plugins/                -- one file per plugin (config + keymaps)
      theme.lua  treesitter.lua  telescope.lua  gitsigns.lua  completion.lua (blink.cmp)
      which_key.lua  autopairs.lua  diffview.lua (diffview-plus)  neogit.lua  nvim_tree.lua
      render_markdown.lua  roslyn.lua  dap.lua  neotest.lua
      conform.lua  textobjects.lua  surround.lua  todo_comments.lua  trouble.lua
    lsp/                    -- one file per language server (see table below)
    ui/
      intent.lua            -- startup "What are you here to do?" screen
  tests/                    -- focused Lua test scripts (see "Tests" below)
```

### Plugin management

Uses native **`vim.pack`** (Neovim 0.12) — no `lazy.nvim`, no Mason; all external binaries are installed manually. All `vim.pack.add()` calls live in `lua/core/pack.lua`, split into immediate (first draw), deferred (`vim.schedule`), and filetype-lazy groups (roslyn on `cs`/`razor`; neotest on `go`/`cs` or its first keymap; DAP on `go`/`cs`/`ts`/`js` or its first keymap). Roslyn and neotest call `vim.pack.add` from their own `lua/plugins/*.lua`. Build steps (treesitter `TSUpdate`, `telescope-fzf-native` `make`) run via `PackChanged` autocmd hooks; blink.cmp fetches its own fuzzy binary. Plugins install on first launch; versions are pinned in `nvim-pack-lock.json`.

### EditorConfig

Neovim's built-in EditorConfig support is active. Global indentation in `options.lua` provides conservative defaults; per-project `.editorconfig` takes precedence.

### Formatting

Formatting runs **on save** for real file buffers. Manual trigger: `<leader>cf`.

Everything goes through [conform.nvim](https://github.com/stevearc/conform.nvim), which runs a
configured formatter and falls back to LSP formatting when none is installed. Conform applies
changes as a minimal diff, so marks and cursor position survive.

- XML: custom `xmllint_nodecl` formatter (`brew install libxml2`); does not add an
  `<?xml ...?>` declaration when the file had none (`core.format.xmllint`)
- Erlang: conform's built-in `erlfmt` (ELP doesn't format)

The entry point is `lua/core/format.lua`; conform's formatter map is in `lua/plugins/conform.lua`.

Formatter binaries (optional — conform falls back to LSP if absent):

| Filetype | Formatter | Install |
|--------- |---------- |---------|
| Lua | stylua | `brew install stylua` |
| Go | goimports (+ gofmt) | `go install golang.org/x/tools/cmd/goimports@latest` |
| Rust | rustfmt | `rustup component add rustfmt` |
| Shell | shfmt | `brew install shfmt` |
| JS/TS/JSON/YAML/HTML/CSS/Markdown | prettierd / prettier (YAML fallback: yamlls) | `brew install prettierd prettier` |
| TOML | tombi (LSP) | installed with the language server |

bash-language-server only formats with `shfmt` and only lints with `shellcheck`
(`brew install shellcheck`); without them it advertises both and does nothing.
yaml-language-server only formats because `lsp/yamlls.lua` sends `yaml.format.enable`.

### Language servers

All LSP servers are installed **explicitly** — Neovim does not download or manage them.

| Language       | Server                         | Install                                    |
|--------------- |------------------------------- |--------------------------------------------|
| Go             | gopls                          | `brew install gopls`                       |
| Rust           | rust-analyzer                  | `rustup component add rust-analyzer clippy` (checks run `cargo clippy`) |
| TypeScript/JS  | typescript-language-server     | `npm i -g typescript typescript-language-server` |
| Angular        | @angular/language-server       | `npm i -g @angular/language-server`        |
| Bash/Zsh       | bash-language-server           | `npm i -g bash-language-server`            |
| JSON/HTML/CSS  | vscode-{json,html,css}-language-server | `npm i -g vscode-langservers-extracted` (JSON schemas come from SchemaStore.nvim) |
| YAML           | yaml-language-server           | `brew install yaml-language-server`        |
| TOML           | tombi                          | `brew install tombi`                       |
| Lua            | lua-language-server            | `brew install lua-language-server`         |
| Erlang         | elp (+ eqwalizer)              | `brew install erlang-language-platform`, then `elp-eqwalizer-sync` after every upgrade (see `.zshrc`) |
| C#             | Roslyn (via roslyn.nvim)       | Requires .NET SDK (see below)              |

Each server is one file under `nvim/lsp/<name>.lua`. The active list is enabled in `init.lua` via `vim.lsp.enable`; Neovim skips a server whose binary isn't executable when it would start (logged in `:LspLog`). Add a server by dropping a file in `nvim/lsp/` and adding its name to that list.

### C# (Roslyn)

C# uses **Roslyn** via `seblyng/roslyn.nvim`. Requires the .NET SDK (`dotnet --info`) and the server as a global dotnet tool on PATH (`~/.dotnet/tools`):

```sh
dotnet tool install -g roslyn-language-server --prerelease   # update: dotnet tool update -g ...
```

`lua/plugins/roslyn.lua` sets its own `roslyn-language-server --stdio ...` cmd with `vim.lsp.config` *before* roslyn.nvim's `plugin/` file runs (`vim.pack.add(..., { load = false })`, then `packadd`). That file calls `vim.lsp.enable("roslyn")`, which starts the client immediately; if the override came later, the plugin's default cmd (`roslyn-language-server --daemon-mode ...`) would start instead. roslyn.nvim's README requires server 5.12.0 or newer for `--daemon-mode`; older servers exit with `Unrecognized command or argument '--daemon-mode'`.

### Debuggers (DAP)

| Language      | Adapter          | Install                                          |
|-------------- |----------------- |--------------------------------------------------|
| Go            | delve            | `brew install delve`                             |
| TypeScript/JS | vscode-js-debug  | Release tarball (see below)                      |
| C#            | netcoredbg       | Build from source (see below)                    |

**vscode-js-debug:** nvim-dap talks to its DAP server directly (`pwa-node` server adapter); it is configured only when `~/.local/share/nvim/dap/js-debug/src/dapDebugServer.js` exists.
```sh
mkdir -p ~/.local/share/nvim/dap
gh release download -R microsoft/vscode-js-debug -p 'js-debug-dap-*.tar.gz' -D /tmp
tar -xzf /tmp/js-debug-dap-*.tar.gz -C ~/.local/share/nvim/dap
```

**netcoredbg (macOS arm64):**
```sh
brew install cmake ninja llvm
mkdir -p ~/Code/tools && cd ~/Code/tools
git clone https://github.com/Samsung/netcoredbg.git
cd netcoredbg && git checkout 3.1.3-1062
mkdir build && cd build
cmake .. -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$HOME/.local/netcoredbg"
ninja install
mkdir -p ~/.local/bin
ln -sf "$HOME/.local/netcoredbg/netcoredbg" "$HOME/.local/bin/netcoredbg"
```

### Testing (Neotest)

Neotest provides unified test execution for Go and .NET:

- `<leader>tn` — run nearest test
- `<leader>tf` — run file tests
- `<leader>ta` — run all tests (`dotnet test src` when `src/` exists)
- `<leader>ts` — toggle summary panel
- `<leader>to` — open output window
- `<leader>tr` — re-run last test

Add .NET suite root overrides in `lua/plugins/neotest.lua`.

### Tests

Headless Lua scripts in `nvim/tests/`. Run them from the repo root:
```sh
for t in nvim/tests/*.lua; do nvim --clean --headless -l "$t" || echo "FAIL $t"; done
```
No output means every test passed; a failing test prints its assertion and exits non-zero.

---

## Keybindings

### tmux

| Key                        | Action                    |
|--------------------------- |---------------------------|
| `Ctrl+Space`               | Prefix                    |
| `Ctrl+h/j/k/l`             | Focus pane (or Neovim split) |
| `prefix+H/J/K/L`           | Resize pane; repeat the letter without the prefix |
| `prefix+E`                 | Even out all panes without moving them |
| `prefix+v`                 | Split horizontal          |
| `prefix+h`                 | Split vertical            |
| `prefix+f`                 | Session picker (fzf popup); a name that matches nothing creates that session |
| `prefix+c`                 | New window in `$HOME`     |
| `Ctrl+Tab` / `Ctrl+Shift+Tab` | Next / previous session; hold `Ctrl` for a popup, release to switch, `Esc` to cancel (macOS; elsewhere it switches at once) |
| `prefix+R`                 | Rename session            |

New windows start in `$HOME`; splits open in the current directory.

### Neovim

Leader is `Space`.

| Key              | Action                          |
|----------------- |---------------------------------|
| `<leader>w`      | Write buffer                    |
| `<leader>q` / `<leader>Q` | Quit window / quit all (asks about unsaved files) |
| `<leader>bd` / `<leader>bD` | Close buffer / close all   |
| `gd` / `gr` / `gi` / `gy` | Go to definition / references / implementation / type definition (LSP) |
| `K` / `<C-S>` (insert) | Docs and types / function parameters (LSP) |
| `<leader>ca` / `<leader>cr` | Code action / rename (LSP) |
| `<leader>cd` / `<leader>cl` | Show error on this line / run code lens |
| `<leader>cf` / `<leader>ch` | Format buffer / toggle inlay hints |
| `<leader>ff`     | Find files (Telescope)          |
| `<leader>fg`     | Live grep (Telescope)           |
| `<leader><leader>` | Buffers (Telescope)           |
| `<leader>fs` / `<leader>fS` | Find symbol in file / project (LSP) |
| `<leader>fh`     | Help (Telescope)                |
| `<leader>e`      | File tree (nvim-tree)           |
| `<leader>ft`     | Find TODOs (todo-comments)      |
| `]h` / `[h`      | Next/prev git hunk (gitsigns)   |
| `]t` / `[t`      | Next/prev TODO comment          |
| `<leader>gg`     | Git status (Neogit)             |
| `<leader>gd`     | Diff uncommitted changes (Diffview); `q` closes any Diffview |
| `<leader>gD`     | Pick a branch to compare with, or type a commit or range (Diffview) |
| `<leader>gl` / `<leader>gf` | Repo history (Telescope) / file history (Diffview) |
| `<leader>gb`     | Branches (Telescope)            |
| `<leader>mr`     | Toggle markdown render          |
| `af` / `if` / `ac` / `ic` / `aa` / `ia` | Textobjects: a/in function / class / argument |
| `]m` / `[m` / `]]` / `[[` | Next/prev function / class (treesitter motion) |
| `<leader>a` / `<leader>A` | Swap parameter with next / prev |
| `ys` / `ds` / `cs` | Add / delete / change surround (nvim-surround) |
| `<leader>lR`     | Restart Roslyn (C# buffers)     |
| `[d` / `]d` / `<C-W>d` | Prev / next / float diagnostic |
| `<leader>xx` / `<leader>xX` | Trouble: workspace / buffer diagnostics |
| `<leader>xq` / `<leader>xl` | Trouble: quickfix / location list |
| `<leader>tn` / `<leader>tf` / `<leader>ta` / `<leader>tr` | Run nearest test / file / all / last (neotest) |
| `<leader>to` / `<leader>ts` | Test output / summary   |
| `<F5>`           | DAP continue                    |
| `<F10>/<F11>/<F12>` | DAP step over/into/out       |
| `<leader>db` / `<leader>dB` | Toggle / conditional breakpoint |
| `<leader>dr`     | DAP REPL                        |
| `Ctrl+h/j/k/l`   | Navigate vim/tmux panes         |
| `<Esc>`          | Clear search highlight          |

The LSP keys exist only in buffers with a language server. The `gr`-prefixed Neovim defaults are removed so that `gr` responds at once. `<C-n>` opens completion, since tmux takes `<C-Space>`.

### zsh

| Key       | Action                           |
|---------- |----------------------------------|
| `p`       | Project picker (`cproj`)         |
| `Ctrl+P`  | Project picker widget (replaces previous-history) |
| `Ctrl+R`  | fzf history search               |
| `Ctrl+T`  | fzf file picker                  |
| `Alt+C`   | fzf cd into subdirectory         |

`fzf --zsh` and `codex completion zsh` output is cached and regenerated only when the binary changes (`_zsh_cache` in `.zshrc`). To force a rebuild, delete `~/.cache/zsh/fzf.zsh` or `zsh/oh-my-zsh/cache/completions/_codex*`.

### yabai / skhd (macOS)

| Key                       | Action                    |
|-------------------------- |---------------------------|
| `Alt+h/j/k/l`            | Focus window              |
| `Shift+Alt+h/j/k/l`      | Move window               |
| `Ctrl+Alt+h/j/k/l`       | Resize window             |
| `Ctrl+Alt+e`             | Balance layout             |
| `Shift+Alt+Space`        | Toggle float + border      |
| `Alt+f`                  | Zoom fullscreen            |
| `Shift+Alt+f`            | macOS native fullscreen    |
| `Alt+Shift+1..5`         | Move window to space 1-5   |

**Note:** Space-movement keybindings (`Alt+Shift+1..5`) require the [yabai scripting addition](https://github.com/koekeishiya/yabai/wiki/Installing-yabai-(latest-release)#configure-scripting-addition) to be enabled. You must also grant Accessibility permissions to yabai/skhd (System Settings → Privacy & Security → Accessibility).

---

## Security

- `gh/hosts.yml` is gitignored — `gh auth login` writes tokens into it. If a token ever gets committed, rotate it immediately and scrub git history.
- `.env` and `.env.local` are in the global gitignore.

---

## Health checks

```sh
# CLI tools
command -v nvim rg fd fzf gopls rust-analyzer lua-language-server dlv netcoredbg

# Neovim
nvim -c ':checkhealth'
```

---

## Maintenance

- Homebrew: `brew update && brew upgrade`
- Neovim plugins: `:lua vim.pack.update()` (commit the updated `nvim-pack-lock.json`)
- tmux plugins: `prefix + U`
- Add/remove LSP servers: add/remove a file in `lua/lsp/` and update the list in `init.lua`
- Add/remove DAP adapters: edit `lua/plugins/dap.lua`
