-- if true then return {} end -- WARN: REMOVE THIS LINE TO ACTIVATE THIS FILE

-- Customize Treesitter

---@type LazySpec
return {
  "nvim-treesitter/nvim-treesitter",
  run = ":TSUpdate",
  opts = {
    ensure_installed = {
      "lua",
      "vim",
      "markdown",
      "markdown_inline",
      "r",
      "rnoweb",
      "yaml",
      "latex",
      "csv",
      -- add more arguments for adding more treesitter parsers
    },
  },
}

--           highlight = { enable = true },
