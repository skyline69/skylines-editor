local cwd = vim.fn.getcwd()
vim.opt.rtp:prepend(cwd)
package.path = table.concat({
	cwd .. "/lua/?.lua",
	cwd .. "/lua/?/init.lua",
	package.path,
}, ";")

local bundles = require("user.bundles")

local function find_repo(specs, repo)
	for _, spec in ipairs(specs) do
		if spec == repo or spec[1] == repo then
			return spec
		end
	end
	return nil
end

local specs = bundles.resolve_plugins({ "core", "syntax" }, {}, {})
local spec = assert(find_repo(specs, "nvim-treesitter/nvim-treesitter"), "nvim-treesitter spec should exist")

local setup_opts
local installed
local updated
package.loaded["nvim-treesitter"] = {
	setup = function(opts)
		setup_opts = opts
	end,
	install = function(languages)
		installed = languages
		return {
			wait = function() end,
		}
	end,
	update = function()
		updated = true
	end,
}

local ts = require("user.treesitter")
local has_cli = true
ts.has_cli = function()
	return has_cli
end

assert(type(spec.config) == "function", "nvim-treesitter should use an explicit config function for the current API")
assert(type(spec.build) == "function", "nvim-treesitter build hook should guard missing tree-sitter CLI")
local ok, err = pcall(spec.config, spec, spec.opts)
assert(ok, ("nvim-treesitter config should not require removed configs module: %s"):format(err))
assert(type(setup_opts) == "table", "nvim-treesitter setup should be called through the current module")

installed = nil
local missing_opts = vim.tbl_extend("force", vim.deepcopy(spec.opts), {
	ensure_installed = { "lua", "skyline_missing_parser_test" },
})
local ok_missing, err_missing = pcall(spec.config, spec, missing_opts)
assert(ok_missing, ("nvim-treesitter config should install missing parsers cleanly: %s"):format(err_missing))
assert(
	installed and vim.tbl_contains(installed, "skyline_missing_parser_test"),
	"missing treesitter parsers should be installed through the current API"
)
assert(
	not vim.tbl_contains(installed, "lua"),
	"already-installed treesitter parsers should not be reinstalled on startup"
)

-- Missing tree-sitter CLI with lsp bundle active: defer until MasonToolsUpdateCompleted
installed = nil
updated = nil
has_cli = false
vim.g.skyline_active_bundles = { "core", "syntax", "lsp" }
vim.g.skyline_mason_tools_done = false
local notifications = {}
local original_notify = vim.notify
vim.notify = function(msg, level)
	notifications[#notifications + 1] = { msg = msg, level = level }
end

local ok_build, err_build = pcall(spec.build, spec)
assert(ok_build, ("build hook should not error when tree-sitter CLI is missing: %s"):format(err_build))
assert(updated == nil, "build hook should skip update when tree-sitter CLI is missing")

local ok_defer, err_defer = pcall(spec.config, spec, missing_opts)
assert(ok_defer, ("treesitter setup should not error when tree-sitter CLI is missing: %s"):format(err_defer))
assert(installed == nil, "treesitter should not attempt install while tree-sitter CLI is missing")
assert(#notifications == 0, "treesitter should defer quietly while Mason is still installing tools")

has_cli = true
vim.api.nvim_exec_autocmds("User", { pattern = "MasonToolsUpdateCompleted", modeline = false })
assert(
	installed and vim.tbl_contains(installed, "skyline_missing_parser_test"),
	"deferred treesitter parsers should install once Mason finishes installing tree-sitter-cli"
)

-- Missing tree-sitter CLI without lsp bundle: skip and warn once
installed = nil
has_cli = false
vim.g.skyline_active_bundles = { "core", "syntax" }
pcall(spec.config, spec, missing_opts)
assert(installed == nil, "treesitter should not install without tree-sitter CLI")
assert(#notifications == 1, "treesitter should emit one clear warning when tree-sitter CLI is unavailable")

-- Build hook updates when CLI is available
has_cli = true
updated = nil
local ok_build_ready, err_build_ready = pcall(spec.build, spec)
assert(ok_build_ready, ("build hook should succeed when tree-sitter CLI is available: %s"):format(err_build_ready))
assert(updated == true, "build hook should update parsers when tree-sitter CLI is available")

vim.notify = original_notify

package.loaded["user.treesitter"] = nil
package.loaded["nvim-treesitter"] = nil
local legacy_opts
package.loaded["nvim-treesitter.configs"] = {
	setup = function(opts)
		legacy_opts = opts
	end,
}

require("user.treesitter").setup(spec.opts)
assert(legacy_opts == spec.opts, "older nvim-treesitter checkouts should still use the legacy configs module")
