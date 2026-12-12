---
next: Work in a .qmd file with the radian console and tell Claude what goes wrong, if anything
kind: code
milestone: radian console in daily use on the laptop
sessions_to_milestone: 1
waiting_for:
---

# HANDOFF.md

## 2026-12-12: R console in radian

On machines where a program named `radian` is on the PATH (today only the
laptop), `lua/plugins/r-nvim.lua` now runs R.nvim's console in radian,
which gives the console a vi editing mode. Elsewhere R.nvim keeps its
defaults. The settings are in the `radian_opts` table at the top of the
file, each with a comment giving its reason. Esc in the console now goes
to radian, so Ctrl-\ Ctrl-n leaves terminal mode and Ctrl-h or Ctrl-k
moves back to the file. The decisions, the tests that were run, and the
open questions are in `~/repos/computing-workflow/HANDOFF.md` (section
dated 2026-12-12). The keys for leaving the console are in
`~/repos/computing-workflow/docs/r-in-neovim.md`. The uncommitted changes
to `lua/plugins/astrocore.lua` and `lua/plugins/treesitter.lua` are
Jake's and predate the 2026-12-12 session.

## Session summary (earlier)

Fixed `\rf` in `.qmd` / `.rmd` buffers under nvim 0.12.2. The R.nvim LSP
(`r_ls` / `rnvimserver`) crashes nvim's `_changetracking.lua:352`
(nvim issue 37814) on `didChange` because rnvimserver doesn't complete the
LSP initialize handshake (no `serverInfo.version`, no `buf_state`). The
fix in `lua/plugins/r-nvim.lua` lets rnvimserver start and serve as the
R-session controller, but prevents any buffer from being attached as an
LSP client.

Along the way: clarified that R.nvim is still in active use (not removed
in favor of vim-slime as the user briefly recalled), and confirmed the
default chunk-send bindings (`\cc` stay, `\cd` advance).

## Key decisions

1. **Keep R.nvim, do not fork.** The bug is in nvim 0.12.x's
   `_changetracking.lua`, not R.nvim. R.nvim has worked on 0.11.x and
   will work again when nvim ships the upstream fix. A monkey-patch we
   delete in one commit takes less work than keeping a fork current. User has a
   local clone at `~/src/R.nvim` and offered to fork; we agreed to defer
   unless upstream stays broken for a long time.

2. **Surgical patch in `lua/plugins/r-nvim.lua`, not at `vim.lsp.*`
   level.** Previous attempts (returning nil from `vim.lsp.start`,
   intercepting `buf_attach_client`, detaching on `LspAttach`) all
   leaked because the validate-before-wrapper sequence ate the nil and
   crashed with `client_id: expected number, got nil`. Better to keep
   the LSP client alive and well-formed; only stop it from attaching to
   a buffer.

3. **Three control points needed.** rnvimserver is dual-purpose: LSP and
   R-session controller. Killing the LSP wholesale broke R startup
   ("Cannot start R: rnvimserver not ready yet" because
   `build_cache_files`, which advances `R_Nvim_status` from 2 to 3, is
   triggered by rnvimserver's C side calling back via
   `client/exeRnvimCmd`). Killing buffer attach only was not enough
   either: `r.lsp.send_msg` uses `vim.lsp.buf_notify(buf, ...)`, which
   returns false when no client is attached to `buf` ("Failed to send
   message"). The final patch hits all three:

   - `vim.lsp.start` is wrapped to inject `opts.attach = false` for the
     `r_ls` client only. The client starts and registers handlers, but
     does not attach to the current buffer.
   - `r.lsp.attach_to_buffer` is stubbed to no-op. R.nvim's deferred
     attach queue stays empty; the `attach_to_all()` call at the end of
     `M.start` is a harmless no-op.
   - `r.lsp.send_msg` is replaced to look up the `r_ls` client by name
     via `vim.lsp.get_clients({name = "r_ls"})` and call
     `client:notify("exeRnvimCmd", params)` directly, bypassing
     `buf_notify`.

4. **Use `Client:notify` directly, not `buf_notify`.** Verified in
   `/opt/homebrew/Cellar/neovim/0.12.2/share/nvim/runtime/lua/vim/lsp/client.lua:829`
   that `Client:notify(method, params)` requires no buffer attachment.
   This is the cleanest way to send nvim->rnvimserver notifications
   while keeping buffer attach off.

5. **Verified `opts.attach = false` exists in nvim 0.12.2.** Checked
   `/opt/homebrew/Cellar/neovim/0.12.2/share/nvim/runtime/lua/vim/lsp.lua`
   lines 681, 754, 773. It is a documented option.

## Files changed

| File | State | Why |
|------|-------|-----|
| `lua/plugins/r-nvim.lua` | Committed (`77dc892`, then refactored in `06d4351`) | Replaced the old three-guard `vim.lsp.start` / `start_client` / `buf_attach_client` block and the `LspAttach` detach autocmd with the surgical patch described above. Comments in the file capture the rationale. Follow-up commit `06d4351` bundled all three workaround pieces inside one `if v.major > 0 or v.minor >= 12 then ... end` block (gated on nvim 0.12+ where the bug exists; dormant on 0.10/0.11). Setup runs before the conditional. |
| `~/.claude/projects/-Users-jwbowers--config-nvim/memory/r_repl_workflow.md` | Created earlier in session | Project memory recording that R.nvim is still active (LSP-only disabled), and vim-slime is an additive parallel send path. Predates the final patch, so the description of the workaround is stale; the file's comments are now the source of truth. A future session should update it. |
| `~/.claude/projects/-Users-jwbowers--config-nvim/memory/MEMORY.md` | Created earlier in session | One-line index pointing at `r_repl_workflow.md`. |
| `HANDOFF.md` | Rewritten (this file) | Old handoff was from a different session (initial GitHub repo setup). |

`lua/plugins/vim-slime.lua` is still untracked. It was added in a
previous session and is unchanged. The user's git status at session
start showed `?? HANDOFF.md` and `?? lua/plugins/vim-slime.lua` plus
`M lua/plugins/r-nvim.lua`.

## Current state

- `\rf` starts R successfully in a `.qmd` buffer.
- `\d`, `\ss`, `\cc`, `\cd`, `\pd` all work.
- No LSP attaches to any buffer (`r_ls` client exists but with no
  attached buffers; verify with `:LspInfo` or `:checkhealth lsp`).
- No `_changetracking.lua` crash because `didChange` never fires for
  `r_ls`.

User confirmed it works. Patch is now gated on nvim 0.12+ (commit
`06d4351`), so 0.10/0.11 boxes see upstream R.nvim LSP behavior
unchanged.

## What remains / open questions

1. **Upstream R.nvim PR.** A small PR could add a config
   option like `disable_lsp = true` (or `lsp_attach = false`) so we can
   configure this instead of monkey-patching three R.nvim internals.
   Until then, this patch stays in the user's config. Not urgent --- the
   patch is small and self-contained.

2. **nvim upstream fix for `_changetracking.lua` (issue 37814).** When
   that ships, delete the single `if v.major > 0 or v.minor >= 12 then
   ... end` block in `lua/plugins/r-nvim.lua`. Watch nvim 0.12.3+
   release notes.

3. **Update `r_repl_workflow.md` memory file.** Its current body
   describes an earlier exploration step ("R.nvim still active, vim-slime
   is parallel"). That is still true, but it is missing the final patch
   pattern (attach=false + attach_to_buffer stub + send_msg override).
   Either update the body to point at `lua/plugins/r-nvim.lua` for the
   current state, or add a second project memory specifically about the
   workaround. Low priority.

4. **`lua/plugins/r-nvim.lua` is uncommitted.** The user has not asked
   for a commit. If they do, the commit message should mention the nvim
   0.12.x `_changetracking.lua` bug, link to issue 37814, and say "patch
   is temporary --- delete when nvim ships the upstream fix."

5. **Reference dashboards / message logs.** User asked about seeing
   transient popup messages. Recommended `:messages`, `:Notifications`
   (Snacks notifier history), and `vim.lsp.log.get_filename()` for raw
   LSP traffic. Not memorized; user is fluent in nvim.

## Important context to preserve

- **The user, Jake Bowers, is a political-science faculty member at
  UIUC.** Primary language is R; this nvim config exists to support R
  development. The `\` local leader is deliberate to keep R.nvim
  bindings clear of the Space leader.

- **Two REPL-send paths coexist** in this config and are not in
  competition:
  - R.nvim (`\rf`, `\d`, `\ss`, `\cc`, `\cd`, `\ch`) targets its own R
    session.
  - vim-slime (`<C-c><C-c>`, `<C-c>l`, `<C-c>c`, `:RTermStart`,
    `:SlimeUseTmux`) targets tmux `{last}` by default, or an
    `:terminal` split. Defined in `lua/plugins/vim-slime.lua`.
  Both are first-class. Pick per buffer.

- **`<LocalLeader>d` override on R.nvim's `\d`.** Lines 49--74 of
  `r-nvim.lua` install a `FileType` autocmd that overrides R.nvim's
  default `\d` (which double-advances by skipping blank lines) with
  send-line-stay + plain `j`. Do not remove.

- **PDF viewer disabled** (`pdfviewer = ""` in opts; line 53 redirects
  `r.pdf.generic.open` to `vim.ui.open`). User's preference.

- **rnvimserver's dual role.** It is not just an LSP. It is the
  controller process for R session state. C source at
  `~/.local/share/nvim/lazy/R.nvim/rnvimserver/data_structures.c:433`
  calls back into nvim Lua via `client/exeRnvimCmd` to invoke things
  like `require('r.server').build_cache_files()`. Any future attempt
  to disable the LSP entirely will rebreak this chain.

- **State machine that gates `\rf`** (in `lua/r/run.lua` lines 205--223
  of the installed R.nvim copy):
  - status 1: rnvimserver process started, LSP not started yet
  - status 2: LSP started, not ready (waiting for handshake / cache)
  - status 3: ready to start R
  - status 4: TCP server starting
  - status 5: R starting
  - status 6: R already running

  Status advances 2->3 inside `r.server.build_cache_files`
  (`lua/r/server.lua:412`), called via the LSP `exeRnvimCmd` channel.

- **CLAUDE.md (project)** has accurate notes about leader keys,
  R.nvim, treesitter parsers, none-ls / write_good, etc. Trust it.

## Quick-start for a fresh Claude instance

If `\rf` ever stops working again:

1. `:messages` --- look at the most recent warnings.
2. If "Cannot start R: rnvimserver not ready yet": the LSP client did
   not start, or `r.lsp.start` got broken / not called. Check that the
   `vim.lsp.start` wrapper still passes `r_ls` calls through to the
   original (not returning nil) and that `r.lsp.start` is not stubbed.
3. If "Failed to send message to r_ls": the `send_msg` override either
   ran before the client was up, or the override was lost. Check
   `vim.lsp.get_clients({name = "r_ls"})` in `:lua = ...`.
4. If `client_id: expected number, got nil` in a stack trace through
   `R.nvim/lua/r/lsp/init.lua`: the `vim.lsp.start` wrapper returned
   nil for `r_ls` instead of forwarding. This is the bug pattern from
   the original (pre-session) version of the file; do not regress to
   it.
5. If a fresh `_changetracking.lua:352 buf_state` crash on typing:
   the `attach = false` did not take effect, and an `r_ls` client is
   attached to a buffer. Check `:LspInfo` --- `r_ls` should list
   zero attached buffers.
