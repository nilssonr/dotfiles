-- ===============================================================
-- rust-analyzer — Rust language server (started by rustaceanvim)
-- ===============================================================
-- root_markers replaces the custom root_dir function from the old config.
-- vim.lsp walks upward from the buffer looking for Cargo.toml automatically.

return {
    cmd = { "rust-analyzer" },
    filetypes = { "rust" },
    root_markers = { "Cargo.toml", ".git" },
    handlers = {
        -- Remember when the project has loaded; plugins/neotest.lua waits for it
        ["experimental/serverStatus"] = function(err, result, ctx)
            local client = vim.lsp.get_client_by_id(ctx.client_id)
            if client and result then
                client.project_loaded = client.project_loaded or result.quiescent
            end
            require("rustaceanvim.server_status").handler(err, result, ctx)
        end,
    },
    settings = {
        ["rust-analyzer"] = {
            check = { command = "clippy" },
            -- Replaces the default --nocapture, whose panic messages can land
            -- in the middle of another test's "ok" line; neotest then shows
            -- that passing test as skipped.
            runnables = { extraTestBinaryArgs = { "--show-output" } },
        },
    },
}
