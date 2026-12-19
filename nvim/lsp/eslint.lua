-- ===============================================================
-- eslint — ESLint diagnostics and fixes (vscode-langservers-extracted)
-- ===============================================================
-- Runs the project's own ESLint, so it shows nothing until the project's
-- dependencies are installed. Formatting stays with prettier via conform.

local flat_configs = {
    "eslint.config.js", "eslint.config.mjs", "eslint.config.cjs",
    "eslint.config.ts", "eslint.config.mts", "eslint.config.cts",
}
local legacy_configs = {
    ".eslintrc", ".eslintrc.js", ".eslintrc.cjs", ".eslintrc.json", ".eslintrc.yaml", ".eslintrc.yml",
}

-- ESLint 8.57 and newer pick the config format themselves. Older versions need
-- the experimental flag for a flat config, and ESLint 10 breaks if it is set.
local function needs_flat_config_flag(root)
    local has_flat_config = vim.iter(flat_configs):any(function(name)
        return vim.uv.fs_stat(vim.fs.joinpath(root, name)) ~= nil
    end)
    if not has_flat_config then
        return false
    end
    local manifest = vim.fs.find("node_modules/eslint/package.json", { upward = true, path = root })[1]
    local ok, package = pcall(function()
        return vim.json.decode(table.concat(vim.fn.readfile(manifest), "\n"))
    end)
    return ok and vim.version.lt(package.version, "8.57.0")
end

return {
    cmd = { "vscode-eslint-language-server", "--stdio" },
    filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
    root_markers = { vim.list_extend(vim.list_slice(flat_configs), legacy_configs) },
    workspace_required = true,
    -- The server fails without most of these; VS Code normally sends them.
    settings = {
        validate = "on",
        run = "onType",
        format = false,
        quiet = false,
        nodePath = "",
        onIgnoredFiles = "off",
        rulesCustomizations = {},
        problems = { shortenToSingleLine = false },
        workingDirectory = { mode = "location" },
        experimental = { useFlatConfig = false },
        codeAction = {
            disableRuleComment = { enable = true, location = "separateLine" },
            showDocumentation = { enable = true },
        },
    },
    before_init = function(_, config)
        local root = config.root_dir
        config.settings.workspaceFolder = { uri = vim.uri_from_fname(root), name = vim.fs.basename(root) }
        config.settings.experimental = {
            useFlatConfig = needs_flat_config_flag(root),
        }
    end,
    handlers = {
        ["eslint/confirmESLintExecution"] = function()
            return 4 -- approved
        end,
        ["eslint/openDoc"] = function(_, result)
            if result then
                vim.ui.open(result.url)
            end
            return {}
        end,
        ["eslint/noLibrary"] = function()
            return {}
        end,
        ["eslint/probeFailed"] = function()
            return {}
        end,
    },
}
