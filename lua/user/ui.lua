local M = {}

local function fast_slide_stages(top_down)
	return {
		function(state)
			local stages_util = require("notify.stages.util")
			local direction = top_down == false and stages_util.DIRECTION.BOTTOM_UP or stages_util.DIRECTION.TOP_DOWN
			local next_height = state.message.height + 2
			local next_row = stages_util.available_slot(state.open_windows, next_height, direction)
			if not next_row then
				return nil
			end
			return {
				relative = "editor",
				anchor = "NE",
				width = 1,
				height = state.message.height,
				col = vim.opt.columns:get(),
				row = next_row,
				border = "rounded",
				style = "minimal",
			}
		end,
		function(state)
			return {
				width = {
					state.message.width,
					frequency = 12,
					damping = 1,
					complete = function(cur_width)
						return cur_width >= state.message.width - 0.5
					end,
				},
				col = { vim.opt.columns:get() },
			}
		end,
		function(state)
			return {
				width = state.message.width,
				col = { vim.opt.columns:get() },
				time = true,
			}
		end,
		function()
			return {
				width = {
					1,
					frequency = 12,
					damping = 1,
					complete = function(cur_width)
						return cur_width < 2
					end,
				},
				col = { vim.opt.columns:get() },
			}
		end,
	}
end

function M.notify_opts()
	local top_down = true
	return {
		background_colour = "Normal",
		fps = 60,
		max_height = function()
			return math.max(5, math.floor(vim.o.lines * 0.25))
		end,
		max_width = function()
			return math.max(30, math.floor(vim.o.columns * 0.5))
		end,
		render = "wrapped-compact",
		stages = fast_slide_stages(top_down),
		timeout = 1500,
		top_down = top_down,
	}
end

function M.setup_notify(opts)
	local notify = require("notify")
	notify.setup(opts)
	vim.notify = notify
end

function M.noice_opts()
	return {
		lsp = {
			progress = { enabled = true },
			override = {
				["vim.lsp.util.convert_input_to_markdown_lines"] = true,
				["vim.lsp.util.stylize_markdown"] = true,
			},
		},
		views = {
			mini = {
				size = {
					max_height = 4,
					max_width = 60,
				},
			},
		},
		routes = {
			{
				filter = { event = "lsp", kind = "progress" },
				opts = { skip = true },
			},
			{
				filter = { event = "notify", min_height = 8 },
				view = "mini",
			},
		},
		presets = {
			bottom_search = true,
			command_palette = true,
			long_message_to_split = true,
			lsp_doc_border = true,
		},
	}
end

return M
