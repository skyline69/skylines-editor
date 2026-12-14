-----------------------------------------------------------------------
--  LSP servers + formatter tooling
-----------------------------------------------------------------------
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

vim.api.nvim_create_autocmd("User", {
	pattern = "VeryLazy",
	once = true,
	callback = function()
		require("mason-tool-installer").setup({
			ensure_installed = mason_packages,
		})
	end,
})

if #selected.servers > 0 then
	vim.lsp.enable(selected.servers)
end
