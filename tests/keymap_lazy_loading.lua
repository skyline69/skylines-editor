local cwd = vim.fn.getcwd()
vim.opt.rtp:prepend(cwd)
package.path = table.concat({
	cwd .. "/lua/?.lua",
	cwd .. "/lua/?/init.lua",
	package.path,
}, ";")

package.loaded["user.keymaps"] = nil

local loaded_plugins = {}
package.loaded["lazy"] = {
	load = function(opts)
		loaded_plugins[#loaded_plugins + 1] = opts.plugins[1]
		if opts.plugins[1] == "telescope.nvim" then
			package.loaded["telescope.builtin"] = {
				find_files = function()
					_G.skyline_test_picker = "find_files"
				end,
			}
		elseif opts.plugins[1] == "nvim-tree.lua" then
			vim.api.nvim_create_user_command("NvimTreeToggle", function()
				_G.skyline_tree_opened = true
			end, {})
		end
	end,
}

require("user.keymaps")

local ff = vim.fn.maparg("<leader>ff", "n", false, true)
assert(type(ff.callback) == "function", "find files mapping should expose a callback")
ff.callback()
assert(loaded_plugins[1] == "telescope.nvim", "find files should load telescope on demand")
assert(_G.skyline_test_picker == "find_files", "find files should invoke telescope after loading")

local tree = vim.fn.maparg("<leader>t", "n", false, true)
assert(type(tree.callback) == "function", "tree mapping should expose a callback")
tree.callback()
assert(loaded_plugins[2] == "nvim-tree.lua", "tree mapping should load nvim-tree on demand")
assert(_G.skyline_tree_opened == true, "tree mapping should execute NvimTreeToggle after loading")

local diffview = vim.fn.maparg("<leader>dv", "n", false, true)
assert(
	diffview.rhs == "<cmd>DiffviewOpen<CR>",
	"diffview mapping should stay command-based so Lazy cmd stubs can load the plugin"
)

local noice_calls = {}
local notify_dismissed = false
vim.api.nvim_create_user_command("Noice", function(args)
	noice_calls[#noice_calls + 1] = args.args
end, { nargs = "?" })
package.loaded["notify"] = {
	dismiss = function(opts)
		notify_dismissed = opts and opts.silent == true and opts.pending == true
	end,
}

local md = vim.fn.maparg("<leader>md", "n", false, true)
assert(type(md.callback) == "function", "message dismiss mapping should expose a callback")
md.callback()
assert(noice_calls[1] == "dismiss", "message dismiss should invoke :Noice dismiss when available")
assert(notify_dismissed == true, "message dismiss should also dismiss nvim-notify popups")

local ml = vim.fn.maparg("<leader>ml", "n", false, true)
assert(type(ml.callback) == "function", "last message mapping should expose a callback")
ml.callback()
assert(noice_calls[2] == "last", "last message should invoke :Noice last when available")

local mh = vim.fn.maparg("<leader>mh", "n", false, true)
assert(type(mh.callback) == "function", "message history mapping should expose a callback")
mh.callback()
assert(noice_calls[3] == "history", "message history should invoke :Noice history when available")

package.loaded["notify"] = nil
pcall(vim.api.nvim_del_user_command, "Noice")
pcall(vim.api.nvim_del_user_command, "NvimTreeToggle")
