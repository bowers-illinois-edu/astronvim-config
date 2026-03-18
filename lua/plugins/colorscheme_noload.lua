-- For catppuccin (repeat and adjust for others as needed)
return {
  { -- further customize the options set by the community
    "catppuccin",
    lazy = false,
    priority = 1000,
    opts = {
      integrations = {
        sandwich = false,
        noice = true,
        mini = true,
        leap = true,
        markdown = true,
        neotest = true,
        cmp = true,
        overseer = true,
        lsp_trouble = true,
        rainbow_delimiters = true,
      },
    },
  },
  {
    "loctvl842/monokai-pro.nvim",
    -- name = "monokai-pro-nvim",
    lazy = false,
    priority = 1000,
  },
  {
    "Tsuzat/NeoSolarized.nvim",
    -- name = "neosolarized-nvim",
    lazy = false,
    priority = 1000,
  },
  {
    "craftzdog/solarized-osaka.nvim",
    -- name = "solarized-osaka-nvim",
    lazy = false,
    priority = 1000,
  },
}
