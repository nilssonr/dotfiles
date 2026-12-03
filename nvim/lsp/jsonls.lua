-- ===============================================================
-- jsonls — JSON language server
-- ===============================================================
-- The server ships no schema catalog (that lives in the VS Code client),
-- so schemas come from SchemaStore.nvim. Required lazily in before_init
-- so this file still loads if the plugin is missing.

return {
    cmd = { "vscode-json-language-server", "--stdio" },
    filetypes = { "json", "jsonc" },
    root_markers = { ".git" },
    settings = {
        json = {
            format = { enable = true },
            validate = { enable = true },
        },
    },
    before_init = function(_, config)
        local ok, schemastore = pcall(require, "schemastore")
        if ok then
            config.settings.json.schemas = schemastore.json.schemas()
        end
    end,
}
