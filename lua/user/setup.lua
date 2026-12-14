local M = {}

local function open_setup(opts)
	local profile = require("user.profile")
	require("user.setup_tui").open({
		profile = profile.load() or profile.default_minimal(),
		first_run = opts and opts.first_run or false,
	})
end

function M.setup()
	if vim.fn.exists(":SkylineFormatInfo") == 0 then
		vim.api.nvim_create_user_command("SkylineFormatInfo", function()
			pcall(vim.api.nvim_del_user_command, "SkylineFormatInfo")
			local formatting = require("user.formatting")
			formatting.setup()
			vim.cmd("SkylineFormatInfo")
		end, { desc = "Show active formatter resolution for the current buffer" })
	end

	vim.api.nvim_create_user_command("SkylineSetup", function()
		open_setup()
	end, { desc = "Open Skyline setup" })

	vim.api.nvim_create_autocmd("VimEnter", {
		once = true,
		callback = function()
			if vim.g.skyline_bootstrap_pending and #vim.api.nvim_list_uis() > 0 then
				vim.schedule(function()
					open_setup({ first_run = true })
				end)
			end
		end,
	})
end

return M
