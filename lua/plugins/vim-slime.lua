-- vim-slime: send code regions from the editor to a REPL.
--
-- Defaults to tmux: <C-c><C-c> sends the current paragraph (or visual
-- selection) to the last-active tmux pane in the current window.
-- Switch to nvim's built-in :terminal at any time with :RTermStart,
-- and back to tmux with :SlimeUseTmux. <C-c>v opens vim-slime's own
-- interactive target picker.
--
-- Mappings (set globally by vim-slime once it loads):
--   <C-c><C-c>  send paragraph (normal) or selection (visual) to REPL
--   <C-c>l      send current line and move down one line
--   <C-c>v      reconfigure target interactively
--
-- Buffer-local in rmd/quarto:
--   <C-c>c      send the entire current ```{r ...} chunk
--
-- This file does not touch R.nvim. Its \d, \ss, \cc bindings remain
-- available and route to R.nvim's own R session, independent of slime.

---@type LazySpec
return {
  {
    "jpalardy/vim-slime",
    ft = { "r", "rmd", "quarto", "rnoweb", "python", "sh", "bash", "zsh", "lua", "tex" },
    init = function()
      vim.g.slime_target = "tmux"
      vim.g.slime_default_config = {
        socket_name = "default",
        target_pane = "{last}",
      }
      vim.g.slime_dont_ask_default = 1
      -- Bracketed paste: preserves indentation; required for radian.
      vim.g.slime_bracketed_paste = 1
    end,
    config = function()
      -- :RTermStart [cmd] -- open R (or arg) in a vertical :terminal
      -- split, capture its job id, and point this code buffer's
      -- slime config at it. Run again to spawn a fresh R session.
      vim.api.nvim_create_user_command("RTermStart", function(opts)
        local code_buf = vim.api.nvim_get_current_buf()
        local cmd = (opts.args ~= "" and opts.args) or "R"
        vim.cmd("rightbelow vsplit | terminal " .. cmd)
        local jobid = vim.b.terminal_job_id
        vim.cmd.wincmd "p"
        vim.api.nvim_buf_set_var(code_buf, "slime_target", "neovim")
        vim.api.nvim_buf_set_var(code_buf, "slime_config", { jobid = tostring(jobid) })
        vim.notify(("vim-slime: targeting :terminal job %d (%s)"):format(jobid, cmd))
      end, {
        nargs = "?",
        desc = "Open R in a :terminal split and target it for slime",
      })

      -- Clear this buffer's slime config so the global tmux default
      -- takes over again.
      vim.api.nvim_create_user_command("SlimeUseTmux", function()
        pcall(vim.api.nvim_buf_del_var, 0, "slime_target")
        pcall(vim.api.nvim_buf_del_var, 0, "slime_config")
        vim.notify "vim-slime: using global tmux target"
      end, { desc = "Reset slime to global tmux target" })

      -- Find the enclosing ```{r ...} ... ``` chunk by regex. Returns
      -- (start_line, end_line) bracketing the code body, both 1-indexed
      -- and inclusive; nil if cursor is not inside an R chunk.
      local function find_chunk_bounds()
        local cur_row = vim.api.nvim_win_get_cursor(0)[1]
        local total = vim.api.nvim_buf_line_count(0)
        local start_row
        for r = cur_row, 1, -1 do
          local line = vim.api.nvim_buf_get_lines(0, r - 1, r, false)[1] or ""
          if line:match "^%s*```%s*{[rR][^}]*}" then
            start_row = r + 1
            break
          end
          if line:match "^%s*```%s*$" and r ~= cur_row then return nil end
        end
        if not start_row then return nil end
        for r = start_row, total do
          local line = vim.api.nvim_buf_get_lines(0, r - 1, r, false)[1] or ""
          if line:match "^%s*```%s*$" then return start_row, r - 1 end
        end
        return nil
      end

      local function send_chunk()
        local s, e = find_chunk_bounds()
        if not s then
          vim.notify("Not inside an {r} chunk", vim.log.levels.WARN)
          return
        end
        local lines = vim.api.nvim_buf_get_lines(0, s - 1, e, false)
        vim.fn["slime#send"](table.concat(lines, "\n") .. "\n")
      end

      vim.api.nvim_create_user_command(
        "SlimeSendChunk",
        send_chunk,
        { desc = "Send current ```{r} chunk to slime" }
      )

      vim.api.nvim_create_autocmd("FileType", {
        pattern = { "rmd", "quarto" },
        callback = function(args)
          vim.keymap.set(
            "n",
            "<C-c>c",
            send_chunk,
            { buffer = args.buf, desc = "Slime: send current {r} chunk" }
          )
        end,
      })

      -- <C-c>l: send the current line and advance one line. Mirrors the
      -- R.nvim \d binding the user is used to.
      vim.keymap.set(
        "n",
        "<C-c>l",
        "<Plug>SlimeLineSend<Cmd>normal! j<CR>",
        { silent = true, desc = "Slime: send current line, move down" }
      )
    end,
  },
}
