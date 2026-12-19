-- ===============================================================
-- Diffview — Side-by-side git diff viewer
-- ===============================================================

-- q closes the whole view; outside Diffview it still records macros
local close = { "n", "q", "<cmd>DiffviewClose<cr>", { desc = "Close Diffview" } }

require("diffview").setup({
    use_icons = false,
    keymaps = {
        view = { close },
        file_panel = { close },
        file_history_panel = { close },
    },
})

local function toggle()
    local lib = require("diffview.lib")
    if lib.get_current_view() then
        vim.cmd("DiffviewClose")
    else
        vim.cmd("DiffviewOpen")
    end
end

vim.keymap.set("n", "<leader>gd", toggle, { desc = "Diff uncommitted changes (toggle)" })
vim.keymap.set("n", "<leader>gf", "<cmd>DiffviewFileHistory %<cr>", { desc = "File history" })

-- Output lines of a git command, or nil if it failed
local function git(...)
    local out = vim.fn.systemlist({ "git", ... })
    return vim.v.shell_error == 0 and out or nil
end

-- What to show for a picked branch. `a...b` is what b added since it split from
-- a, like a pull request. Normally that is the current branch's own work; on the
-- default branch, or when the picked branch is simply ahead, it is the picked one's.
local function compare_range(picked, current, default)
    local on_default = current == default and picked ~= "origin/" .. default
    if on_default or git("merge-base", "--is-ancestor", "HEAD", picked) then
        return "HEAD..." .. picked
    end
    return picked .. "...HEAD"
end

-- Pick a branch to compare with. Text that matches no branch is passed on as
-- typed, so "HEAD~3" or "d4a7b0d..519b30e" also work. Telescope's own branch
-- picker isn't used because its keys also delete, merge and rebase.
local function compare()
    local refs = git("for-each-ref", "--sort=-committerdate", "--format=%(refname)", "refs/heads", "refs/remotes")
    if not refs then
        vim.notify("Not in a git repository", vim.log.levels.WARN)
        return
    end
    local current = (git("branch", "--show-current") or {})[1]
    local origin_head = (git("symbolic-ref", "--short", "refs/remotes/origin/HEAD") or {})[1]
    local default = origin_head and origin_head:gsub("^origin/", "") or "main"

    local branches = {}
    for _, ref in ipairs(refs) do
        local name = ref:gsub("^refs/%a+/", "")
        if name == default and name ~= current then
            table.insert(branches, 1, name) -- the usual choice, preselected
        elseif name ~= current and not name:match("/HEAD$") then
            table.insert(branches, name)
        end
    end

    local actions = require("telescope.actions")
    local state = require("telescope.actions.state")
    require("telescope.pickers").new({}, {
        prompt_title = "Compare with branch",
        finder = require("telescope.finders").new_table({ results = branches }),
        sorter = require("telescope.config").values.generic_sorter({}),
        previewer = require("telescope.previewers").git_branch_log.new({}),
        attach_mappings = function(prompt_bufnr)
            actions.select_default:replace(function()
                local entry = state.get_selected_entry()
                local typed = vim.trim(state.get_current_line())
                actions.close(prompt_bufnr)
                if entry then
                    vim.cmd("DiffviewOpen " .. compare_range(entry.value, current, default))
                elseif typed ~= "" then
                    vim.cmd("DiffviewOpen " .. typed)
                end
            end)
            return true
        end,
    }):find()
end

vim.keymap.set("n", "<leader>gD", compare, { desc = "Compare with branch" })
