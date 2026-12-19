-- ===============================================================
-- Neotest — Test runner (Go, .NET, JS/TS, Rust)
-- ===============================================================
-- Keymaps are registered eagerly so they appear in which-key. Neotest
-- loads on the first buffer of a tested language (core/pack.lua) or the
-- first keymap press, whichever comes first. M.ensure() is idempotent.
--
-- JS/TS has three runners: Jest and Vitest claim a test file when
-- package.json depends on them, node:test when the file imports it.

local function dotnet_suite_root()
    local cwd = vim.fn.getcwd()
    if vim.fn.isdirectory(cwd .. "/src") == 1 then
        return cwd .. "/src"
    end
    return cwd
end

local function suite_root()
    if vim.bo.filetype == "cs" then
        return dotnet_suite_root()
    end
    return vim.fn.getcwd()
end

-- node:test files are told apart by their import: the adapter's own check
-- would also claim Jest files, which use globals and import nothing.
local function is_node_test_file(path)
    if not path or not path:match("%.[cm]?[jt]sx?$") then
        return false
    end
    -- The names node --test looks for, plus *.spec.*
    local name = vim.fs.basename(path)
    if not (name:match("[._-]test%.") or name:match("^test[.-]") or name:match("%.spec%.") or path:match("/test/")) then
        return false
    end
    local ok, content = pcall(require("neotest.lib").files.read, path)
    return ok and content:match("[\"']node:test[\"']") ~= nil
end

-- Jest and Vitest claim every test file of a package that depends on them, so
-- leave the node:test files to their own adapter.
local function without_node_tests(adapter)
    local is_test_file = adapter.is_test_file
    adapter.is_test_file = function(path)
        return is_test_file(path) and not is_node_test_file(path)
    end
    return adapter
end

-- Loader flags (--import, --require, ...) from the package's own test script,
-- e.g. "node --import ./tools/alias.ts --test 'src/**'". Without them, path
-- aliases and TypeScript loaders are missing and every test fails to import.
local node_loader_flags = { ["--import"] = true, ["--require"] = true, ["-r"] = true, ["--loader"] = true }

---@param script string|nil the "test" entry of package.json's scripts
---@return string[]
local function node_flags(script)
    local flags = {}
    -- The command runs without a shell, so drop the quotes a shell would remove
    local unquoted = (script or ""):gsub("[\"']", "")
    local words = vim.split(unquoted, "%s+", { trimempty = true })
    if words[1] ~= "node" then
        return flags
    end
    for i, word in ipairs(words) do
        if node_loader_flags[word] and words[i + 1] then
            vim.list_extend(flags, { word, words[i + 1] })
        elseif node_loader_flags[word:match("^(%-%-%a+)=") or ""] then
            table.insert(flags, word)
        end
    end
    return flags
end

-- Adapters call the functions below from a fast event, where vim.fn.* raises
-- E5560, so they stick to vim.fs, vim.uv and io.

-- The folder Jest and node run in, so that a package in a monorepo finds its
-- own config and relative --import paths resolve: the nearest package.json with
-- scripts or dependencies. Others only mark a folder as "type": "module".
---@return string dir
---@return table package decoded package.json, empty if there is none
local function package_root(path)
    for _, file in ipairs(vim.fs.find("package.json", { upward = true, limit = math.huge, path = path })) do
        local handle = io.open(file)
        local ok, package = pcall(vim.json.decode, handle and handle:read("*a") or "")
        if handle then
            handle:close()
        end
        if ok and (package.scripts or package.dependencies or package.devDependencies) then
            return vim.fs.dirname(file), package
        end
    end
    return vim.uv.cwd(), {}
end

-- Replaces neotest-jest's own lookup, which calls vim.fn.glob. "" means that
-- Jest finds its config itself, as it must when package.json has a "jest" key:
-- a config file further up belongs to another package.
local function jest_config(path)
    local names = {}
    for _, ext in ipairs({ "ts", "js", "mjs", "cjs", "json" }) do
        table.insert(names, "jest.config." .. ext)
    end
    local config = vim.fs.find(names, { upward = true, path = path })[1] or ""
    local root, package = package_root(path)
    if package.jest and not vim.startswith(config, root .. "/") then
        return ""
    end
    return config
end

local function node_command(path)
    local _, package = package_root(path)
    return table.concat(vim.list_extend({ "node" }, node_flags((package.scripts or {}).test)), " ")
end

-- node --test takes files, not a folder, so spell out the files of a folder.
local function node_adapter()
    local adapter = require("neotest-nodejs")({
        nodeCommand = node_command,
        cwd = package_root,
        isTestFile = is_node_test_file,
    })
    local build_spec = adapter.build_spec
    adapter.build_spec = function(args)
        local spec = build_spec(args)
        if spec and args.tree:data().type == "dir" then
            table.remove(spec.command)
            for _, pos in args.tree:iter() do
                if pos.type == "file" then
                    table.insert(spec.command, pos.path)
                end
            end
        end
        return spec
    end
    return adapter
end

-- Finds tests through rust-analyzer, which lists none while it is still loading
-- the project. Neotest would keep that empty answer, so wait for the real one.
-- The server starts when a Rust file is opened and gets 10 seconds for that,
-- counted once for all files.
local function rust_adapter()
    local nio = require("nio")
    local adapter = require("rustaceanvim.neotest")
    local discover_positions = adapter.discover_positions
    local start_deadline
    local function rust_file_open()
        return vim.iter(vim.api.nvim_list_bufs()):any(function(buf)
            return vim.endswith(vim.api.nvim_buf_get_name(buf), ".rs")
        end)
    end
    adapter.discover_positions = function(path)
        local function client()
            return require("rustaceanvim.rust_analyzer").get_client_for_file(path, "experimental/runnables")
        end
        nio.scheduler()
        start_deadline = rust_file_open() and (start_deadline or vim.uv.now() + 10000) or nil
        local deadline = start_deadline or 0
        while not client() and vim.uv.now() < deadline do
            nio.sleep(100)
        end
        while client() and not client().project_loaded do
            nio.sleep(100)
        end
        return discover_positions(path)
    end
    return adapter
end

-- The folders to start a JS runner in: each package that has tests, because a
-- monorepo's root often has neither the runner nor its config. Outer packages
-- come first: their run includes nested packages, whose own run must win.
local function package_dirs(tree)
    local dirs, seen = {}, {}
    local top = tree:data().path
    for _, pos in tree:iter() do
        local dir = pos.type == "file" and package_root(pos.path)
        if dir and dir ~= top and not vim.startswith(dir, top .. "/") then
            dir = top -- the package starts above the folder being run
        end
        if dir and not seen[dir] then
            seen[dir] = true
            table.insert(dirs, dir)
        end
    end
    table.sort(dirs, function(a, b) return #a < #b end)
    return dirs
end

-- Run every test under a folder. neotest.run.run(folder) picks one arbitrary
-- adapter when several share a root, as the three JS ones do, so run each
-- adapter that found tests. This is a consumer because only those get the client.
local function run_all_consumer(client)
    local nio = require("nio")
    local consumer = {
        run = nio.create(function(folder)
            local found = false
            for _, id in ipairs(client:get_adapters()) do
                local tree = client:get_position(folder, { adapter = id })
                if not tree then
                    -- folder sits above this adapter's root
                    local root = client:get_position(nil, { adapter = id })
                    tree = root and vim.startswith(root:data().path, folder .. "/") and root or nil
                end
                if tree then
                    found = true
                    local js = id:match("^neotest%-jest:") or id:match("^neotest%-vitest:") or id:match("^neotest%-nodejs:")
                    for _, dir in ipairs(js and package_dirs(tree) or { tree:data().id }) do
                        require("neotest").run.run({ dir, adapter = id, run_all_folder = folder })
                    end
                end
            end
            if not found then
                require("neotest.lib").notify("No tests found")
            end
        end, 1),
    }
    -- neotest only remembers the final run of the several above, and with it the
    -- folder they were started for
    function consumer.run_last()
        local run = require("neotest").run
        local _, args = run.get_last_run()
        if args and args.run_all_folder then
            consumer.run(args.run_all_folder)
        else
            run.run_last()
        end
    end
    return consumer
end

local M = {}
local loaded = false

function M.ensure()
    if loaded then
        return
    end
    loaded = true
    vim.pack.add({
        "https://github.com/nvim-neotest/nvim-nio",
        "https://github.com/nvim-neotest/neotest",
        "https://github.com/nvim-neotest/neotest-go",
        "https://github.com/Issafalcon/neotest-dotnet",
        "https://github.com/nvim-neotest/neotest-jest",
        "https://github.com/marilari88/neotest-vitest",
        "https://github.com/AkisArou/neotest-nodejs",
    })
    require("neotest").setup({
        consumers = { run_all = run_all_consumer },
        adapters = {
            require("neotest-go"),
            require("neotest-dotnet"),
            without_node_tests(require("neotest-jest")({ cwd = package_root, jestConfigFile = jest_config })),
            without_node_tests(require("neotest-vitest")),
            node_adapter(),
            rust_adapter(),
        },
    })
end

local function neotest()
    M.ensure()
    return require("neotest")
end

-- Eager keymaps
vim.keymap.set("n", "<leader>tn", function() neotest().run.run() end, { desc = "Run nearest test" })
vim.keymap.set("n", "<leader>tf", function() neotest().run.run(vim.fn.expand("%")) end, { desc = "Run tests in file" })
vim.keymap.set("n", "<leader>ta", function() neotest().run_all.run(suite_root()) end, { desc = "Run all tests" })
vim.keymap.set("n", "<leader>to", function() neotest().output.open({ enter = true }) end, { desc = "Show test output" })
vim.keymap.set("n", "<leader>ts", function() neotest().summary.toggle() end, { desc = "Test summary" })
vim.keymap.set("n", "<leader>tr", function() neotest().run_all.run_last() end, { desc = "Run last test again" })

return M
