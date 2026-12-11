return {
	{
		"nxhung2304/rails-tools.nvim",
		dir = "~/Dev/personal/rails-tools.nvim",
		lazy = false,
		config = function()
			require("rails-tools").setup({
				modules = {
						schema = true,
						rspec = true,
						generators = true,
						grape = true,
						test_marker = true,
						gf = true,
						controller_view = true,
					},
					cmp = { dedupe_with_lsp = { "ruby-lsp", "ruby_lsp" } },
			})
		end,
	},
}
