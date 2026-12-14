-----------------------------------------------------------------------
--  LSP servers + formatter tooling
-----------------------------------------------------------------------
if vim.lsp.log and vim.lsp.log.set_level then
	vim.lsp.log.set_level("ERROR")
end

-- Mirror blink.cmp's completion capabilities up front so LSP servers started
-- before InsertEnter advertise snippet/completion support without eagerly
-- loading blink.cmp or LuaSnip.
if type(vim.lsp.config) == "table" or type(vim.lsp.config) == "userdata" then
	local blink_capabilities = {
		textDocument = {
			completion = {
				completionItem = {
					commitCharactersSupport = false,
					deprecatedSupport = true,
					documentationFormat = { "markdown", "plaintext" },
					insertReplaceSupport = true,
					insertTextModeSupport = { valueSet = { 1 } },
					labelDetailsSupport = true,
					preselectSupport = false,
					resolveSupport = {
						properties = { "documentation", "detail", "additionalTextEdits", "command", "data" },
					},
					snippetSupport = true,
					tagSupport = { valueSet = { 1 } },
				},
				completionList = {
					itemDefaults = { "commitCharacters", "editRange", "insertTextFormat", "insertTextMode", "data" },
				},
				contextSupport = true,
				insertTextMode = 1,
			},
		},
	}
	local existing_default = vim.lsp.config["*"]
	local existing_caps = type(existing_default) == "table" and existing_default.capabilities or {}
	vim.lsp.config["*"] = vim.tbl_deep_extend("force", type(existing_default) == "table" and existing_default or {}, {
		capabilities = vim.tbl_deep_extend("force", existing_caps, blink_capabilities),
	})
end

local profile = require("user.profile").ensure()
local selected = require("user.languages").resolve(profile.languages)

local servers = {
	lua_ls = {
		settings = {
			Lua = { diagnostics = {
				globals = { "love", "vim" },
			}, completion = { callSnippet = "Replace" } },
		},
	},
	rust_analyzer = {},
	clangd = {
		cmd = { "clangd", "--compile-commands-dir=build" },
	},
	pyright = {},
	ts_ls = {},
	gopls = {},
	taplo = {},
	svelte = {},
	mesonlsp = {},
	sui_move_analyzer = {
		cmd = { "sui-move-analyzer" },
		filetypes = { "move" },
		root_markers = { "Move.toml", ".git" },
	},
	tailwindcss = {},
	dockerls = {},
	zls = {},
	jsonls = {},
	qmlls = {},
	html = {},
	csharp_ls = {},
	yamlls = {},
}

local external_library_patterns = {
	"/.rustup/toolchains/",
	"/.cargo/registry/",
	"/.cargo/git/checkouts/",
	"/go/pkg/mod/",
	"/site-packages/",
	"/dist-packages/",
	"/node_modules/",
	"/usr/include/",
	"/Library/Developer/CommandLineTools/",
}

local function is_external_library(path)
	if type(path) ~= "string" or path == "" then
		return false
	end
	local normalized = vim.fs.normalize(path)
	for _, pattern in ipairs(external_library_patterns) do
		if normalized:find(pattern, 1, true) then
			return true
		end
	end
	return false
end

local function wrap_root_dir(name, base_root_dir, root_markers)
	return function(bufnr, on_dir)
		local fname = vim.api.nvim_buf_get_name(bufnr)
		if is_external_library(fname) then
			local clients = vim.lsp.get_clients({ name = name })
			if #clients == 0 then
				return
			end
			if type(base_root_dir) ~= "function" then
				local existing_root = clients[#clients].config.root_dir
				if existing_root then
					on_dir(existing_root)
					return
				end
			end
		end

		if type(base_root_dir) == "function" then
			base_root_dir(bufnr, on_dir)
			return
		end
		if type(base_root_dir) == "string" then
			on_dir(base_root_dir)
			return
		end
		if type(root_markers) == "table" then
			on_dir(vim.fs.root(bufnr, root_markers))
		else
			on_dir(nil)
		end
	end
end

for _, name in ipairs(selected.servers) do
	local cfg = servers[name]
	if cfg then
		local ok_existing, existing = pcall(function()
			return vim.lsp.config[name]
		end)
		local merged = vim.deepcopy(cfg)
		local base_root_dir = merged.root_dir
			or (ok_existing and type(existing) == "table" and existing.root_dir or nil)
		local root_markers = merged.root_markers
			or (ok_existing and type(existing) == "table" and existing.root_markers or nil)
		if base_root_dir ~= nil or root_markers ~= nil then
			merged.root_dir = wrap_root_dir(name, base_root_dir, root_markers)
		end
		vim.lsp.config[name] = merged
	end
end

local mason_packages = vim.deepcopy(selected.mason_packages)
if vim.tbl_contains(vim.g.skyline_active_bundles or {}, "syntax") then
	table.insert(mason_packages, "tree-sitter-cli")
end

local uv = vim.uv or vim.loop

local function all_mason_packages_installed(packages)
	local packages_dir = vim.fn.stdpath("data") .. "/mason/packages"
	for _, pkg in ipairs(packages) do
		if not uv.fs_stat(packages_dir .. "/" .. pkg) then
			return false
		end
	end
	return true
end

local function server_executable_available(name)
	local ok, cfg = pcall(function()
		return vim.lsp.config[name]
	end)
	if not ok or type(cfg) ~= "table" then
		return true
	end
	if type(cfg.cmd) == "table" and type(cfg.cmd[1]) == "string" then
		return vim.fn.executable(cfg.cmd[1]) == 1
	end
	return true
end

local function enable_available_servers()
	local available = {}
	for _, name in ipairs(selected.servers) do
		if server_executable_available(name) then
			available[#available + 1] = name
		end
	end
	if #available > 0 then
		vim.lsp.enable(available)
	end
end

local function setup_mason_tools()
	if not package.loaded["mason-tool-installer"] and all_mason_packages_installed(mason_packages) then
		vim.g.skyline_mason_tools_done = true
		return
	end
	local ok_manager, manager = pcall(require, "user.plugin_manager")
	if ok_manager and type(manager.is_native_active) == "function" and manager.is_native_active() then
		manager.load("mason-tool-installer.nvim")
	end
	local mti = require("mason-tool-installer")
	mti.setup({
		ensure_installed = mason_packages,
	})
	if vim.v.vim_did_enter == 1 and type(mti.run_on_start) == "function" then
		pcall(vim.api.nvim_del_augroup_by_name, "mti_start")
		mti.run_on_start()
	end
end

if vim.g.skyline_very_lazy_done then
	vim.schedule(setup_mason_tools)
else
	vim.api.nvim_create_autocmd("User", {
		pattern = "VeryLazy",
		once = true,
		callback = setup_mason_tools,
	})
end

vim.api.nvim_create_autocmd("User", {
	pattern = "MasonToolsUpdateCompleted",
	callback = function()
		vim.g.skyline_mason_tools_done = true
		enable_available_servers()
	end,
})

enable_available_servers()
