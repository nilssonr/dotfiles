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
            -- Bounded to three levels (default is **/*) so a root high in
            -- the tree isn't indexed exhaustively, while bin/ and lib/
            -- scripts in a repo are still analyzed.
            globPattern = "{*,*/*,*/*/*}@(.sh|.inc|.bash|.command)",
        },
    },
}
