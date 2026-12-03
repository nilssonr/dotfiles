-- ===============================================================
-- bashls — Bash/Zsh language server
-- ===============================================================
-- Formatting needs shfmt and linting needs shellcheck on PATH; without
-- them the server advertises both but does nothing.

return {
    cmd = { "bash-language-server", "start" },
    filetypes = { "sh", "bash", "zsh" },
    root_markers = { ".git" },
    settings = {
        bashIde = {
            -- Non-recursive (default is **/*): opening a script directly in
            -- $HOME would otherwise index the whole home directory.
            globPattern = "*@(.sh|.inc|.bash|.command)",
        },
    },
}
