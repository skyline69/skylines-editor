local cwd = vim.fn.getcwd()
vim.opt.rtp:prepend(cwd)
package.path = table.concat({
	cwd .. "/lua/?.lua",
	cwd .. "/lua/?/init.lua",
	package.path,
}, ";")

local ui = require("user.ui")

local notify_opts = ui.notify_opts()
assert(notify_opts.background_colour == "Normal", "notify should blend against Normal instead of darker NormalFloat")
assert(notify_opts.render == "wrapped-compact", "notify should keep the compact render style")
assert(type(notify_opts.stages) == "table" and #notify_opts.stages == 4, "notify should use custom fast slide stages")
assert(notify_opts.top_down == true, "notify should stack from the top-right")
assert(notify_opts.timeout == 1500, "notify should use a shorter timeout for faster dismissal")

local open_stage = notify_opts.stages[2]({ message = { width = 60, height = 3 } })
assert(open_stage.width[1] == 60, "slide-in stage should expand to message width")
assert(open_stage.width.frequency >= 10, "slide-in stage should animate quickly")
assert(open_stage.opacity == nil, "slide-in stage should avoid opacity blending")
assert(open_stage.width.complete(59.6) == true, "slide-in stage should finish once rounded width reaches target")

local hold_stage = notify_opts.stages[3]({ message = { width = 60, height = 3 } })
assert(hold_stage.time == true, "hold stage should start the dismissal timer")
assert(hold_stage.width == 60, "hold stage should lock window to full message width")

local close_stage = notify_opts.stages[4]({ message = { width = 60, height = 3 } })
assert(close_stage.width[1] == 1, "slide-out stage should collapse window width")
assert(close_stage.width.frequency >= 10, "slide-out stage should close quickly")
assert(close_stage.opacity == nil, "slide-out stage should avoid opacity blending")
assert(close_stage.width.complete(1.9) == true, "slide-out stage should finish once width collapses")

local notifications = {}
local original_notify = vim.notify
package.loaded.notify = {
	setup = function(opts)
		notifications[#notifications + 1] = opts
	end,
}

ui.setup_notify(notify_opts)

assert(#notifications == 1, "setup_notify should configure nvim-notify once")
assert(vim.notify == package.loaded.notify, "setup_notify should replace vim.notify")

vim.notify = original_notify
package.loaded.notify = nil

local noice_opts = ui.noice_opts()
assert(noice_opts.lsp.progress.enabled == true, "noice should keep LSP progress tracking enabled")

local has_skip_route = false
for _, route in ipairs(noice_opts.routes or {}) do
	if route.filter and route.filter.event == "lsp" and route.filter.kind == "progress" then
		has_skip_route = route.opts and route.opts.skip == true
		break
	end
end

assert(has_skip_route, "noice should continue suppressing popup rendering for LSP progress")
assert(noice_opts.presets.command_palette == true, "noice should keep the command palette preset")
