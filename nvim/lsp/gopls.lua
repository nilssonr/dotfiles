-- ===============================================================
-- gopls — Go language server
-- ===============================================================
-- Auto-discovered by vim.lsp.enable("gopls").

return {
    cmd = { "gopls" },
    filetypes = { "go", "gomod", "gowork" },
    -- go.work first so a parent workspace wins over a module's go.mod
    root_markers = { "go.work", "go.mod", ".git" },
    settings = {
        gopls = {
            -- gopls >= 0.22 no longer advertises semantic tokens by default
            semanticTokens = true,
            -- Inlay hints are enabled globally (core/keymaps.lua) but gopls
            -- sends none unless each kind is switched on here.
            hints = {
                assignVariableTypes = true,
                compositeLiteralFields = true,
                compositeLiteralTypes = true,
                constantValues = true,
                functionTypeParameters = true,
                parameterNames = true,
                rangeVariableTypes = true,
            },
        },
    },
}
