local cwd = vim.fn.getcwd()
vim.opt.rtp:prepend(cwd)
package.path = table.concat({
	cwd .. "/lua/?.lua",
	cwd .. "/lua/?/init.lua",
	package.path,
}, ";")

local function reload_options()
	package.loaded["user.options"] = nil
	require("user.options")
end

-- Local session should not force OSC 52 clipboard
vim.env.SSH_TTY = nil
vim.env.SSH_CONNECTION = nil
vim.env.SSH_CLIENT = nil
vim.g.clipboard = nil
reload_options()
assert(vim.g.clipboard == nil, "local sessions should leave g:clipboard unset for native provider detection")

-- SSH session should configure OSC 52 copy with unnamed-register paste
vim.env.SSH_TTY = "/dev/pts/0"
vim.g.clipboard = nil
reload_options()
assert(type(vim.g.clipboard) == "table", "SSH sessions should configure g:clipboard")
assert(vim.g.clipboard.name == "OSC 52", "SSH clipboard provider should be OSC 52")
assert(type(vim.g.clipboard.copy["+"]) == "function", "OSC 52 copy for + register should be a function")
assert(type(vim.g.clipboard.paste["+"]) == "function", "SSH paste for + register should be a function")

vim.fn.setreg("", { "hello", "world" }, "V")
local pasted = vim.g.clipboard.paste["+"]()
assert(vim.deep_equal(pasted, { { "hello", "world" }, "V" }), "SSH paste should return unnamed register contents")

-- Existing g:clipboard override should be preserved
local custom = { name = "custom" }
vim.g.clipboard = custom
reload_options()
assert(vim.g.clipboard.name == "custom", "existing g:clipboard setting should not be overwritten")
