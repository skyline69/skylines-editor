if vim.loader then
	vim.loader.enable()
end

require("user.options")
require("user.setup").setup()
require("user.keymaps")
require("user.autocmds")
require("user.plugins")
