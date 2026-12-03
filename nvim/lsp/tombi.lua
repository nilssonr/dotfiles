-- ===============================================================
-- tombi — TOML language server and formatter
-- ===============================================================
-- Replaces taplo (unmaintained since its 0.10.0 release in May 2025).
-- Formatting goes through the LSP fallback in conform.

return {
    cmd = { "tombi", "lsp" },
    filetypes = { "toml" },
    root_markers = { "tombi.toml", "pyproject.toml", ".git" },
}
