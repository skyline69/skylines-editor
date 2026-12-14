local cwd = vim.fn.getcwd()
vim.opt.rtp:prepend(cwd)
package.path = table.concat({
	cwd .. "/lua/?.lua",
	cwd .. "/lua/?/init.lua",
	package.path,
}, ";")

package.loaded["user.plugin_manager"] = nil
local manager = require("user.plugin_manager")

local original_pack = vim.pack
local original_has = vim.fn.has
local original_system = vim.fn.system
local original_rtp = vim.opt.rtp:get()
local original_notify = vim.notify

local added_specs
vim.pack = {
	add = function(specs, opts)
		added_specs = { specs = specs, opts = opts }
	end,
}

vim.fn.has = function(feature)
	if feature == "nvim-0.12" then
		return 1
	end
	return original_has(feature)
end

vim.notify = function() end

vim.env.SKYLINE_PLUGIN_MANAGER = "lazy"
assert(manager.native_supported() == false, "SKYLINE_PLUGIN_MANAGER=lazy should force the lazy.nvim fallback")
vim.env.SKYLINE_PLUGIN_MANAGER = nil

local specs = {
	{
		"nvim-telescope/telescope.nvim",
		cmd = "Telescope",
		dependencies = {
			"nvim-lua/plenary.nvim",
			{ "nvim-telescope/telescope-fzf-native.nvim", build = "make" },
		},
	},
	{ "nvim-lualine/lualine.nvim", event = "VeryLazy", opts = {} },
}

local native = manager.setup(specs)

assert(native == "pack", "Nvim 0.12+ with vim.pack should use the native package manager")
assert(added_specs ~= nil, "native setup should register plugins with vim.pack.add")
assert(added_specs.opts.confirm == false, "native setup should not prompt during startup")
assert(
	type(added_specs.opts.load) == "function",
	"native setup should pass a no-op loader so vim.pack does not packadd lazy plugins onto rtp"
)

local status_by_name = {}
for _, row in ipairs(manager.status()) do
	status_by_name[row.name] = row.state
end
assert(status_by_name["telescope.nvim"] == "pending", "cmd-triggered plugin should stay pending at startup")
assert(status_by_name["plenary.nvim"] == "pending", "dependency of a lazy plugin should not eagerly load at startup")
assert(
	status_by_name["telescope-fzf-native.nvim"] == "pending",
	"nested dependency of a lazy plugin should not eagerly load at startup"
)
assert(status_by_name["lualine.nvim"] == "pending", "VeryLazy plugin should stay pending at startup")

local by_name = {}
for _, spec in ipairs(added_specs.specs) do
	by_name[spec.name] = spec
end

assert(
	by_name["telescope.nvim"].src == "https://github.com/nvim-telescope/telescope.nvim.git",
	"GitHub shorthands should become full Git URLs"
)
assert(
	by_name["plenary.nvim"].src == "https://github.com/nvim-lua/plenary.nvim.git",
	"dependencies should be added to vim.pack"
)
assert(
	by_name["telescope-fzf-native.nvim"].src == "https://github.com/nvim-telescope/telescope-fzf-native.nvim.git",
	"nested dependency specs should be added"
)
assert(
	by_name["lualine.nvim"].src == "https://github.com/nvim-lualine/lualine.nvim.git",
	"top-level specs should be added"
)
assert(vim.g.skyline_plugin_manager == "pack", "native setup should expose the active manager")

vim.pack = nil
vim.fn.has = function(feature)
	if feature == "nvim-0.12" then
		return 0
	end
	return original_has(feature)
end

local cloned
vim.fn.system = function(args)
	cloned = args
	return ""
end

local lazy_setup
package.loaded["lazy"] = {
	setup = function(received_specs, opts)
		lazy_setup = { specs = received_specs, opts = opts }
	end,
}

local fallback = manager.setup_lazy(specs)

assert(fallback == "lazy", "fallback setup should keep using lazy.nvim")
if cloned then
	assert(cloned[1] == "git" and cloned[2] == "clone", "lazy fallback should bootstrap lazy.nvim when needed")
end
assert(lazy_setup.specs == specs, "lazy fallback should pass through existing specs unchanged")
assert(lazy_setup.opts.ui.border == "rounded", "lazy fallback should preserve the existing UI option")
assert(vim.g.skyline_plugin_manager == "lazy", "lazy setup should expose the active manager")

vim.pack = original_pack
vim.fn.has = original_has
vim.fn.system = original_system
vim.opt.rtp = original_rtp
vim.notify = original_notify

local main_module = manager._main_module
assert(type(main_module) == "function", "plugin manager should expose main_module for tests")

local cases = {
	{ name = "nvim-autopairs", expected = "nvim-autopairs" },
	{ name = "nvim-cokeline", main = "cokeline", expected = "cokeline" },
	{ name = "nvim-colorizer.lua", main = "colorizer", expected = "colorizer" },
	{ name = "nvim-tree.lua", expected = "nvim-tree" },
	{ name = "nvim-treesitter", expected = "nvim-treesitter" },
	{ name = "lualine.nvim", expected = "lualine" },
	{ name = "mason.nvim", expected = "mason" },
	{ name = "LuaSnip", main = "luasnip", expected = "luasnip" },
	{ name = "telescope.nvim", expected = "telescope" },
	{ name = "vim-illuminate", expected = "illuminate" },
	{ name = "blink.cmp", expected = "blink.cmp" },
}

for _, case in ipairs(cases) do
	local resolved = main_module({ name = case.name, main = case.main })
	assert(
		resolved == case.expected,
		("main_module(%s) should be %s, got %s"):format(case.name, case.expected, tostring(resolved))
	)
end

local explicit = main_module({ name = "guess-indent.nvim", main = "guess-indent" })
assert(explicit == "guess-indent", "main_module should honor explicit spec.main field")

-- Verify ft-lazy plugins handle Vimscript FileType autocmds (nil id) and replay new FileType autocmds.
vim.cmd("autocmd FileType skyline_ft_test let b:skyline_vimscript_ft = 1")
local ft_replay_fired = false
local original_packadd = vim.cmd.packadd
vim.pack = {
	add = function() end,
}
vim.fn.has = function(feature)
	if feature == "nvim-0.12" then
		return 1
	end
	return original_has(feature)
end
vim.cmd.packadd = function() end
manager.setup({
	{
		"example/ft-replay-test.nvim",
		ft = "skyline_ft_test",
		config = function()
			vim.api.nvim_create_autocmd("FileType", {
				group = vim.api.nvim_create_augroup("SkylineFtReplayTest", { clear = true }),
				pattern = "skyline_ft_test",
				callback = function()
					ft_replay_fired = true
				end,
			})
		end,
	},
})
local ft_buf = vim.api.nvim_create_buf(false, true)
vim.bo[ft_buf].filetype = "skyline_ft_test"
vim.wait(100, function()
	return ft_replay_fired
end)
assert(ft_replay_fired, "ft-lazy plugin FileType autocmd should replay for the triggering buffer")

-- Verify cmd-lazy plugins forward both zero-arg and multi-arg commands on first invocation.
local cmd_invocations = {}
manager.setup({
	{
		"example/cmd-loader-test.nvim",
		cmd = { "SkylineCmdNoArg", "SkylineCmdWithArgs" },
		config = function()
			vim.api.nvim_create_user_command("SkylineCmdNoArg", function()
				cmd_invocations[#cmd_invocations + 1] = "noarg"
			end, {})
			vim.api.nvim_create_user_command("SkylineCmdWithArgs", function(opts)
				cmd_invocations[#cmd_invocations + 1] = table.concat(opts.fargs, ",")
			end, { nargs = "*" })
		end,
	},
})
vim.cmd("SkylineCmdNoArg")
assert(cmd_invocations[1] == "noarg", "zero-arg cmd-lazy command should run on first invocation")
vim.cmd("SkylineCmdWithArgs foo bar")
assert(cmd_invocations[2] == "foo,bar", "cmd-lazy command should forward fargs on invocation")
pcall(vim.api.nvim_del_user_command, "SkylineCmdNoArg")
pcall(vim.api.nvim_del_user_command, "SkylineCmdWithArgs")

-- Verify interactive sessions with all plugins present defer vim.pack.add and stagger VeryLazy by priority.
local original_list_uis = vim.api.nvim_list_uis
local original_stdpath = vim.fn.stdpath
local fake_data = vim.fn.tempname()
vim.fn.mkdir(fake_data .. "/site/pack/core/opt/prio-low.nvim", "p")
vim.fn.mkdir(fake_data .. "/site/pack/core/opt/prio-high.nvim", "p")

local deferred_pack_calls = 0
local load_order = {}
vim.pack = {
	add = function()
		deferred_pack_calls = deferred_pack_calls + 1
	end,
}
vim.api.nvim_list_uis = function()
	return { { width = 120, height = 40 } }
end
vim.fn.stdpath = function(what)
	if what == "data" then
		return fake_data
	end
	return original_stdpath(what)
end

manager.setup({
	{
		"example/prio-low.nvim",
		event = "VeryLazy",
		priority = 10,
		config = function()
			load_order[#load_order + 1] = "low"
		end,
	},
	{
		"example/prio-high.nvim",
		event = "VeryLazy",
		priority = 900,
		config = function()
			load_order[#load_order + 1] = "high"
		end,
	},
})

assert(deferred_pack_calls == 0, "interactive startup should defer vim.pack.add when all plugins exist on disk")
vim.api.nvim_exec_autocmds("VimEnter", { modeline = false })
vim.wait(300, function()
	return deferred_pack_calls == 1 and #load_order == 2
end, 5)
assert(deferred_pack_calls == 1, "deferred vim.pack.add should run after VeryLazy queue completes")
assert(
	load_order[1] == "high" and load_order[2] == "low",
	"staggered VeryLazy queue should load higher-priority plugins first"
)

vim.api.nvim_list_uis = original_list_uis
vim.fn.stdpath = original_stdpath
vim.fn.delete(fake_data, "rf")

vim.cmd.packadd = original_packadd
vim.pack = original_pack
vim.fn.has = original_has
pcall(vim.api.nvim_del_augroup_by_name, "SkylineFtReplayTest")

-- Verify SkylinePackUpdate keeps lockfile entries for inactive plugins still installed on disk.
local update_mod = require("user.plugin_manager.update")
local fake_pack_dir = vim.fn.tempname()
vim.fn.mkdir(fake_pack_dir .. "/inactive-on-disk.nvim", "p")
local lock_data = {
	["active.nvim"] = { rev = "aaa", src = "https://example.com/active.nvim.git" },
	["inactive-on-disk.nvim"] = { rev = "bbb", src = "https://example.com/inactive-on-disk.nvim.git" },
	["deleted-from-disk.nvim"] = { rev = "ccc", src = "https://example.com/deleted-from-disk.nvim.git" },
}
local pruned = update_mod._prune_lock(lock_data, { ["active.nvim"] = true }, fake_pack_dir)
assert(pruned == true, "orphaned lock entries missing from disk should be pruned")
assert(lock_data["active.nvim"] ~= nil, "active plugins should stay in lockfile")
assert(
	lock_data["inactive-on-disk.nvim"] ~= nil,
	"inactive plugins still installed on disk should stay in lockfile so vim.pack does not flag them as corrupted"
)
assert(lock_data["deleted-from-disk.nvim"] == nil, "inactive plugins missing from disk should be removed from lockfile")
vim.fn.delete(fake_pack_dir, "rf")
