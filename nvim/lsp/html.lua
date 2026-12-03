-- ===============================================================
-- html — HTML language server (vscode-langservers-extracted)
-- ===============================================================
-- Formatting is done by prettier via conform; provideFormatter keeps
-- the LSP fallback working when prettier is missing.

return {
    cmd = { "vscode-html-language-server", "--stdio" },
    filetypes = { "html" },
    root_markers = { "package.json", ".git" },
    init_options = {
        provideFormatter = true,
        embeddedLanguages = { css = true, javascript = true },
        configurationSection = { "html", "css", "javascript" },
    },
}
