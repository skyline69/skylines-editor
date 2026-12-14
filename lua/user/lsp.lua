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

for _, name in ipairs(selected.servers) do
	local cfg = servers[name]
	if cfg then
		vim.lsp.config[name] = cfg
	end
end

local mason_packages = vim.deepcopy(selected.mason_packages)
if vim.tbl_contains(vim.g.skyline_active_bundles or {}, "syntax") then
	table.insert(mason_packages, "tree-sitter-cli")
end

local function setup_mason_tools()
	local ok_manager, manager = pcall(require, "user.plugin_manager")
	if ok_manager and type(manager.is_native_active) == "function" and manager.is_native_active() then
		manager.load("mason-tool-installer.nvim")
	end
	require("mason-tool-installer").setup({
		ensure_installed = mason_packages,
	})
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

if #selected.servers > 0 then
	vim.lsp.enable(selected.servers)
end
