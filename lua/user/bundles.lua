local M = {}
local languages = require("user.languages")
local qol = require("user.qol")
local priorities = require("user.priorities")

local bundles = {
	core = {
		label = "Core editing",
		description = "Lightweight editing helpers only.",
		specs = function()
			return {
				{
					"NMAC427/guess-indent.nvim",
					main = "guess-indent",
					event = { "BufReadPre", "BufNewFile" },
					cmd = { "GuessIndent", "SkylineIndentInfo" },
					opts = {
						auto_cmd = false,
						override_editorconfig = false,
					},
					config = function(_, opts)
						require("guess-indent").setup(opts)
						require("user.indent").setup()
					end,
				},
				{
					"echasnovski/mini.nvim",
					event = "VeryLazy",
					config = function()
						require("mini.ai").setup({ n_lines = 500 })
						require("mini.surround").setup()
						if not vim.tbl_contains(vim.g.skyline_active_qol or {}, "lualine") then
							local st = require("mini.statusline")
							st.setup({ use_icons = vim.g.have_nerd_font })
							st.section_location = function()
								return "%2l:%-2v"
							end
						end
					end,
				},
			}
		end,
	},
	ui = {
		label = "UI extras",
		description = "Dashboard, theme, icons, tabs, and session helpers.",
		specs = function()
			return {
				{
					"EdenEast/nightfox.nvim",
					priority = priorities.COLORSCHEME,
					config = function()
						require("user.colors")
					end,
				},
				{
					"goolord/alpha-nvim",
					lazy = false,
					priority = priorities.DASHBOARD,
					cond = function()
						if vim.fn.argc() ~= 0 then
							return false
						end
						local cwd = vim.fn.getcwd()
						local encoded = cwd:gsub("/", "%%")
						local session_file = vim.fn.stdpath("data") .. "/sessions/" .. encoded .. ".vim"
						if (vim.uv or vim.loop).fs_stat(session_file) then
							return false
						end
						return true
					end,
					config = function()
						require("user.alpha")
					end,
				},
				{
					"willothy/nvim-cokeline",
					main = "cokeline",
					event = "VeryLazy",
					dependencies = {
						"nvim-lua/plenary.nvim",
						"nvim-tree/nvim-web-devicons",
						"stevearc/resession.nvim",
					},
					config = true,
				},
				{ "stevearc/resession.nvim", lazy = true, opts = {} },
				{
					"rmagatti/auto-session",
					lazy = false,
					opts = {
						auto_save = true,
						auto_restore = true,
						auto_restore_last_session = false,
						cwd_change_handling = false,
						git_use_branch_name = false,
						args_allow_single_directory = true,
						args_allow_files_auto_save = false,
						lazy_support = true,
						suppressed_dirs = { "~/", "~/Projects", "~/Downloads", "/" },
						bypass_save_filetypes = { "alpha" },
						close_filetypes_on_save = { "checkhealth" },
						session_lens = { load_on_setup = false },
					},
				},
			}
		end,
	},
	search = {
		label = "Search and pickers",
		description = "Telescope and fuzzy finding.",
		specs = function()
			return {
				{
					"nvim-telescope/telescope.nvim",
					cmd = "Telescope",
					dependencies = {
						"nvim-lua/plenary.nvim",
						{
							"nvim-telescope/telescope-fzf-native.nvim",
							build = "make",
							cond = function()
								return vim.fn.executable("make") == 1
							end,
						},
						"nvim-telescope/telescope-ui-select.nvim",
						{ "nvim-tree/nvim-web-devicons", enabled = vim.g.have_nerd_font },
					},
					config = function()
						require("telescope").setup({
							defaults = {
								file_ignore_patterns = {},
							},
							pickers = {
								find_files = {
									hidden = true,
									no_ignore = false,
									follow = true,
								},
							},
							extensions = {
								["ui-select"] = { require("telescope.themes").get_dropdown() },
							},
						})
						pcall(require("telescope").load_extension, "fzf")
						pcall(require("telescope").load_extension, "ui-select")
					end,
				},
			}
		end,
	},
	tree = {
		label = "File tree",
		description = "Nvim-tree sidebar navigation.",
		specs = function()
			return {
				{
					"nvim-tree/nvim-tree.lua",
					cmd = { "NvimTreeToggle", "NvimTreeOpen", "NvimTreeFindFile" },
					dependencies = "nvim-tree/nvim-web-devicons",
					opts = {
						sort = { sorter = "case_sensitive" },
						view = { width = 30, side = "right" },
						renderer = { group_empty = true },
						filters = { dotfiles = false },
					},
				},
			}
		end,
	},
	git = {
		label = "Git tools",
		description = "Signs, diffview, and LazyGit integration.",
		specs = function()
			return {
				{
					"lewis6991/gitsigns.nvim",
					event = { "BufReadPre", "BufNewFile" },
					opts = {
						signs = {
							add = { text = "+" },
							change = { text = "~" },
							delete = { text = "_" },
							topdelete = { text = "‾" },
							changedelete = { text = "~" },
						},
					},
				},
				{
					"sindrets/diffview.nvim",
					cmd = {
						"DiffviewOpen",
						"DiffviewClose",
						"DiffviewFileHistory",
						"DiffviewFocusFiles",
						"DiffviewToggleFiles",
						"DiffviewRefresh",
					},
					config = true,
				},
				{
					"kdheepak/lazygit.nvim",
					cmd = { "LazyGit", "LazyGitConfig", "LazyGitCurrentFile" },
					dependencies = "nvim-lua/plenary.nvim",
				},
			}
		end,
	},
	syntax = {
		label = "Syntax and markdown",
		description = "Treesitter plus markdown rendering.",
		specs = function()
			return {
				{
					"nvim-treesitter/nvim-treesitter",
					event = { "BufReadPre", "BufNewFile" },
					cmd = { "TSUpdate", "TSInstall", "TSUninstall", "TSLog" },
					build = ":TSUpdate",
					opts = {
						ensure_installed = {
							"bash",
							"c",
							"diff",
							"html",
							"lua",
							"luadoc",
							"markdown",
							"markdown_inline",
							"query",
							"regex",
							"vim",
							"vimdoc",
							"yaml",
						},
						auto_install = true,
						highlight = { enable = true, additional_vim_regex_highlighting = { "ruby" } },
						indent = { enable = false, disable = { "ruby" } },
					},
					config = function(_, opts)
						require("user.treesitter").setup(opts)
					end,
				},
				{
					"MeanderingProgrammer/render-markdown.nvim",
					ft = { "markdown" },
					dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-tree/nvim-web-devicons" },
					opts = {
						latex = { enabled = false },
					},
				},
			}
		end,
	},
	lsp = {
		label = "LSP and formatting",
		description = "Language servers, completion, and formatters.",
		specs = function()
			return {
				{
					"neovim/nvim-lspconfig",
					event = { "BufReadPre", "BufNewFile", "VeryLazy" },
					cmd = { "LspInfo", "LspLog", "LspStart", "LspStop", "LspRestart" },
					config = function()
						require("user.lsp")
					end,
				},
				{
					"mason-org/mason.nvim",
					cmd = { "Mason", "MasonInstall", "MasonUpdate", "MasonUninstall", "MasonUninstallAll", "MasonLog" },
					opts = {},
				},
				{ "mason-org/mason-lspconfig.nvim", lazy = true },
				{
					"WhoIsSethDaniel/mason-tool-installer.nvim",
					cmd = { "MasonToolsInstall", "MasonToolsUpdate", "MasonToolsClean" },
					dependencies = { "mason-org/mason.nvim" },
				},
				{
					"stevearc/conform.nvim",
					event = { "BufWritePre" },
					config = function()
						local formatting = require("user.formatting")
						require("conform").setup(formatting.opts())
						formatting.setup()
					end,
				},
				{
					"mfussenegger/nvim-lint",
					event = { "BufReadPre", "BufNewFile" },
					config = function()
						require("user.linting").setup()
					end,
				},
				{
					"saghen/blink.cmp",
					event = "InsertEnter",
					version = "1.*",
					dependencies = {
						{
							"L3MON4D3/LuaSnip",
							main = "luasnip",
							lazy = true,
							version = "2.*",
							build = (vim.fn.has("win32") == 1 or vim.fn.executable("make") == 0) and nil
								or "make install_jsregexp",
							opts = {},
						},
					},
					opts = {
						keymap = { preset = "super-tab" },
						appearance = { nerd_font_variant = "mono" },
						completion = { documentation = { auto_show = true, auto_show_delay_ms = 500 } },
						sources = { default = { "lsp", "path", "snippets" } },
						snippets = { preset = "luasnip" },
						fuzzy = { implementation = "lua" },
						signature = { enabled = true },
					},
				},
			}
		end,
	},
	extras = {
		label = "Extra utilities",
		description = "Additional language helpers such as Elixir tools.",
		specs = function()
			return {
				{
					"elixir-tools/elixir-tools.nvim",
					version = "*",
					cmd = "Elixir",
					event = {
						"BufReadPre *.ex",
						"BufReadPre *.exs",
						"BufReadPre *.heex",
						"BufReadPre *.eex",
						"BufNewFile *.ex",
						"BufNewFile *.exs",
						"BufNewFile *.heex",
						"BufNewFile *.eex",
					},
					config = function()
						local elixir = require("elixir")
						local elixirls = require("elixir.elixirls")

						elixir.setup({
							nextls = { enable = true },
							elixirls = {
								enable = true,
								settings = elixirls.settings({
									dialyzerEnabled = false,
									enableTestLenses = false,
								}),
								on_attach = function(_, bufnr)
									vim.keymap.set(
										"n",
										"<space>fp",
										":ElixirFromPipe<cr>",
										{ buffer = bufnr, noremap = true }
									)
									vim.keymap.set(
										"n",
										"<space>tp",
										":ElixirToPipe<cr>",
										{ buffer = bufnr, noremap = true }
									)
									vim.keymap.set(
										"v",
										"<space>em",
										":ElixirExpandMacro<cr>",
										{ buffer = bufnr, noremap = true }
									)
								end,
							},
							projectionist = {
								enable = true,
							},
						})
					end,
					dependencies = {
						"nvim-lua/plenary.nvim",
					},
				},
			}
		end,
	},
}

local ordered_ids = { "core", "ui", "search", "tree", "git", "syntax", "lsp", "extras" }
local api = require("user.catalog").from(bundles, ordered_ids)

function M.get_default_minimal()
	return { "core" }
end

M.get_all = api.get_all
M.is_valid = api.is_valid

function M.resolve_plugins(enabled_ids, selected_languages, selected_qol)
	local specs = {}
	local seen = {}
	local resolved_languages = languages.resolve(selected_languages)
	local requested_ids = vim.deepcopy(enabled_ids or M.get_default_minimal())

	if #resolved_languages.languages > 0 and not vim.tbl_contains(requested_ids, "lsp") then
		requested_ids[#requested_ids + 1] = "lsp"
	end

	for _, id in ipairs(resolved_languages.required_features) do
		if not vim.tbl_contains(requested_ids, id) then
			requested_ids[#requested_ids + 1] = id
		end
	end

	for _, id in ipairs(requested_ids) do
		if bundles[id] and not seen[id] then
			seen[id] = true
			local bundle_specs = bundles[id].specs()
			for _, spec in ipairs(bundle_specs) do
				specs[#specs + 1] = spec
			end
		end
	end

	local resolved_qol = qol.resolve(selected_qol, selected_languages, requested_ids)
	for _, spec in ipairs(resolved_qol.specs) do
		specs[#specs + 1] = spec
	end

	return specs
end

return M
