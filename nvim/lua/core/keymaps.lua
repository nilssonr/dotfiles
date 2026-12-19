-- ===============================================================
-- Keymaps — Global and LSP buffer-local key bindings
-- ===============================================================
-- LSP: g + letter goes somewhere, <leader>c + letter changes code.
-- Neovim defaults still in use (:h lsp-defaults): K (hover), <C-S> (signature
-- help, insert), gO (document symbols), v_an/v_in (selection range), gx
-- (links), [d/]d (diagnostics).

local map = vim.keymap.set

-- Basic
map("n", "<leader>w", "<cmd>w<cr>", { desc = "Write" })
map("n", "<leader>q", "<cmd>q<cr>", { desc = "Quit" })
map("n", "<leader>Q", "<cmd>confirm qa<cr>", { desc = "Quit all (asks about unsaved files)" })

-- Delete to black hole so yanked text isn't overwritten
map("x", "x", '"_d', { desc = "Delete without yanking" })
map("x", "X", '"_d', { desc = "Delete without yanking" })

map("n", "<leader>bd", "<cmd>bd<cr>", { desc = "Close buffer" })
map("n", "<leader>bD", function()
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].buflisted then
            vim.cmd("confirm bd " .. buf)
        end
    end
end, { desc = "Close all buffers (prompt if unsaved)" })

-- Format — routes through core.format which handles XML specially, falls back to LSP
map("n", "<leader>cf", function()
    require("core.format").format_current_buffer()
end, { desc = "Format buffer" })

-- Show the full diagnostic for the current line
map("n", "<leader>cd", vim.diagnostic.open_float, { desc = "Show error on this line" })

-- The default gr* keymaps would make gr wait for 'timeoutlen'
for _, lhs in ipairs({ "gra", "gri", "grn", "grr", "grt", "grx" }) do
    pcall(vim.keymap.del, "n", lhs)
end
pcall(vim.keymap.del, "x", "gra")

-- Telescope pickers; a single result is opened directly
local function pick(name)
    return function()
        require("telescope.builtin")[name]()
    end
end

-- LSP keymaps (buffer-local, so gd, gr and gi keep their built-in meaning elsewhere)
vim.api.nvim_create_autocmd("LspAttach", {
    callback = function(args)
        local bufnr = args.buf
        local client = vim.lsp.get_client_by_id(args.data.client_id)

        local function lsp_map(mode, lhs, rhs, desc)
            vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc })
        end

        lsp_map("n", "gd", pick("lsp_definitions"), "Go to definition")
        lsp_map("n", "gr", pick("lsp_references"), "Go to references")
        lsp_map("n", "gi", pick("lsp_implementations"), "Go to implementation")
        lsp_map("n", "gy", pick("lsp_type_definitions"), "Go to type definition")
        lsp_map("n", "<leader>fs", pick("lsp_document_symbols"), "Find symbol in file")
        lsp_map("n", "<leader>fS", pick("lsp_dynamic_workspace_symbols"), "Find symbol in project")
        lsp_map("n", "<leader>cr", vim.lsp.buf.rename, "Rename")
        lsp_map({ "n", "x" }, "<leader>ca", vim.lsp.buf.code_action, "Code action")
        lsp_map("n", "<leader>cl", vim.lsp.codelens.run, "Run code lens")

        if client and client.name == "roslyn" then
            vim.keymap.set("n", "<leader>lR", "<cmd>lsp restart roslyn<cr>", { buffer = bufnr, desc = "Restart Roslyn" })
        end

        -- Prefer LSP folding when supported; treesitter foldexpr is the default
        if client and client:supports_method("textDocument/foldingRange") then
            local win = vim.api.nvim_get_current_win()
            vim.wo[win][0].foldexpr = "v:lua.vim.lsp.foldexpr()"
        end
    end,
})

-- Inlay hints on globally (no-op for servers that don't support them)
vim.lsp.inlay_hint.enable(true)

-- Toggle inlay hints globally
map("n", "<leader>ch", function()
    vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = 0 }))
end, { desc = "Toggle inlay hints" })

-- Editing QoL
map("n", "<Esc>", "<cmd>nohlsearch<cr>", { desc = "Clear search highlight" })
map("n", "n", "nzzzv", { desc = "Next search (centered)" })
map("n", "N", "Nzzzv", { desc = "Prev search (centered)" })
map("n", "<C-d>", "<C-d>zz", { desc = "Half page down (centered)" })
map("n", "<C-u>", "<C-u>zz", { desc = "Half page up (centered)" })
-- Move the visual selection up/down, re-indenting as it goes
map("x", "J", ":m '>+1<cr>gv=gv", { desc = "Move selection down" })
map("x", "K", ":m '<-2<cr>gv=gv", { desc = "Move selection up" })

-- Terminal
map("t", "<Esc>", "<C-\\><C-n>", { desc = "Terminal normal mode" })
