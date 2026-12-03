-- ===============================================================
-- yamlls — YAML language server
-- ===============================================================
-- yaml-language-server only registers formatting when the client sends
-- yaml.format.enable, so without it yamlls never formats. yamlfmt (via
-- conform) is the primary formatter; this is the fallback.
-- SchemaStore is enabled by default in the server.

return {
    cmd = { "yaml-language-server", "--stdio" },
    filetypes = { "yaml" },
    root_markers = { ".git" },
    settings = {
        redhat = { telemetry = { enabled = false } },
        yaml = { format = { enable = true } },
    },
    -- Formatting is registered dynamically, so supports_method() is false
    -- during LspAttach without this.
    on_init = function(client)
        client.server_capabilities.documentFormattingProvider = true
    end,
}
