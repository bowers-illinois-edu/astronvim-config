return {
  {
    "R-nvim/R.nvim",
    branch = "main",
    -- Only required if you also set defaults.lazy = true
    lazy = false,
    -- R.nvim is still young and we may make some breaking changes from time
    -- to time. For now we recommend pinning to the latest minor version
    -- like so:
    -- version = "~0.1.0",
    opts = {
      -- Create a table with the options to be passed to setup()
      -- R_app = "radian",
      -- R_app = "R",
      -- R_cmd = "R",
      -- R_hl_term = 0,
      -- for radian bracketed_paste = true,
      -- R_args = {},
      -- R_args = { "--quiet", "--no-save" },
      -- assignment_keymap = "",
      -- active_window_warn = false,
      pdfviewer = "",
      parenblock = true,
    },
    config = function(_, opts)
      vim.g.rout_follow_colorscheme = true
      require("r").setup(opts)
      require("r.pdf.generic").open = vim.ui.open
    end,
  },
  {
    "nvim-neotest/neotest",
    optional = true,
    dependencies = {
      "shunsambongi/neotest-testthat",
      "nvim-neotest/nvim-nio",
      "nvim-lua/plenary.nvim",
      "antoinemadec/FixCursorHold.nvim",
      "nvim-treesitter/nvim-treesitter",
    },
  },
  {
    "shunsambongi/neotest-testthat",
  },
}
