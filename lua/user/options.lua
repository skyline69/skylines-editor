-----------------------------------------------------------------------
-- 0. LEADER
-----------------------------------------------------------------------
vim.g.mapleader = ","
vim.g.maplocalleader = ","

-----------------------------------------------------------------------
-- 1. BASIC OPTIONS
-----------------------------------------------------------------------
vim.g.have_nerd_font = true
local opt = vim.opt

if
	vim.g.clipboard == nil
	and ((vim.env.SSH_TTY or "") ~= "" or (vim.env.SSH_CONNECTION or "") ~= "" or (vim.env.SSH_CLIENT or "") ~= "")
then
	local ok, osc52 = pcall(require, "vim.ui.clipboard.osc52")
	if ok then
		local function paste()
			return { vim.fn.getreg("", 1, true), vim.fn.getregtype("") }
		end
		vim.g.clipboard = {
			name = "OSC 52",
			copy = {
				["+"] = osc52.copy("+"),
				["*"] = osc52.copy("*"),
			},
			paste = {
				["+"] = paste,
				["*"] = paste,
			},
		}
	end
end

opt.breakindent = true
opt.clipboard = "unnamedplus"
opt.cursorline = false
opt.fillchars = { eob = " " }
opt.foldlevelstart = 200
opt.formatoptions:remove("t")
opt.ignorecase = true
opt.inccommand = "split"
opt.mouse = "a"
opt.number = true
opt.relativenumber = true
opt.scrolloff = 3
opt.shiftwidth = 4
opt.signcolumn = "yes"
opt.softtabstop = -1
opt.smartcase = true
opt.splitbelow = true
opt.splitright = true
opt.shada = "!,'50,<50,s10,h"
opt.sessionoptions = "blank,buffers,curdir,folds,help,tabpages,winsize,winpos,terminal,localoptions"
opt.tabstop = 4
opt.termguicolors = true
opt.timeoutlen = 400
opt.ttimeoutlen = 10
opt.undofile = true
opt.updatetime = 200
opt.synmaxcol = 300
opt.wrap = false
opt.laststatus = 3
opt.showmode = false

vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1
vim.g.loaded_2html_plugin = 1
vim.g.loaded_tutor_mode_plugin = 1
vim.g.loaded_gzip = 1
vim.g.loaded_tarPlugin = 1
vim.g.loaded_nvim_zip_plugin = true
vim.g.loaded_remote_plugins = 1
vim.g.loaded_spellfile_plugin = 1
vim.g.loaded_node_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_python3_provider = 0
vim.g.loaded_ruby_provider = 0

local mason_bin = vim.fn.stdpath("data") .. "/mason/bin"
local path_sep = vim.fn.has("win32") == 1 and ";" or ":"
if not (vim.env.PATH or ""):find(mason_bin, 1, true) then
	vim.env.PATH = mason_bin .. path_sep .. (vim.env.PATH or "")
end

vim.api.nvim_set_hl(0, "StatusLine", { fg = "#f2f4f8", bg = "#151b24" })
vim.api.nvim_set_hl(0, "StatusLineNC", { fg = "#8a8f98", bg = "#151b24" })
