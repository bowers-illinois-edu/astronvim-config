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
      parenblock = false,
    },
    config = function(_, opts)
      vim.g.rout_follow_colorscheme = true
      require("r").setup(opts)
      require("r.pdf.generic").open = vim.ui.open

      -- nvim 0.12.x has a _changetracking.lua crash on didChange when
      -- a client attaches without completing the LSP initialize
      -- handshake. rnvimserver does exactly that, so any buffer
      -- attached as r_ls crashes the editor on the first edit.
      -- (nvim issue 37814.) The workaround keeps the r_ls client
      -- alive --- rnvimserver also drives R session startup via
      -- client/exeRnvimCmd, advancing vim.g.R_Nvim_status from 2 to 3
      -- and unblocking \rf --- but stops any buffer from being attached.
      --
      -- Only apply on nvim 0.12+ where the bug exists. On older
      -- versions, leave R.nvim's LSP behavior untouched: the wrapper
      -- would otherwise pass opts.attach = false (a no-op pre-0.10)
      -- and we would lose r_ls completion for no reason.
      --
      -- Delete this whole block once nvim ships the upstream fix
      -- and downgrade-supporting versions are no longer in use.
      local v = vim.version()
      if v.major > 0 or v.minor >= 12 then
        local orig_start = vim.lsp.start
        vim.lsp.start = function(cfg, lsp_opts, ...)
          if type(cfg) == "table" and cfg.name == "r_ls" then
            lsp_opts = lsp_opts or {}
            lsp_opts.attach = false
            return orig_start(cfg, lsp_opts, ...)
          end
          return orig_start(cfg, lsp_opts, ...)
        end

        -- Stop R.nvim from queueing buffer attaches. attach_to_all,
        -- called at the end of r.lsp.start, then finds nothing to do.
        local rlsp = require "r.lsp"
        rlsp.attach_to_buffer = function() end

        -- send_msg uses vim.lsp.buf_notify(buf, ...) which iterates
        -- clients attached to buf and returns false when none are.
        -- Client:notify does not need a buffer, so route around it.
        rlsp.send_msg = function(params)
          local clients = vim.lsp.get_clients { name = "r_ls" }
          if #clients == 0 then return end
          clients[1]:notify("exeRnvimCmd", params)
        end
      end

      -- Override R.nvim's \d (send line + move) after its buffer-local maps are set.
      -- R.nvim's default double-advances (line+1 then skip blanks), so we replace
      -- it with send-line-stay + plain j.
      vim.api.nvim_create_autocmd("FileType", {
        pattern = { "r", "rmd", "quarto", "rnoweb" },
        callback = function()
          -- vim.schedule ensures this runs after R.nvim's maps.create()
          vim.schedule(
            function()
              vim.api.nvim_buf_set_keymap(
                0,
                "n",
                "<LocalLeader>d",
                "<Cmd>lua require('r.send').line('stay')<CR>j",
                { silent = true, desc = "Send line to R, move down one line" }
              )
            end
          )
        end,
      })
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
