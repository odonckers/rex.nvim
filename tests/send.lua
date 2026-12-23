vim.opt.runtimepath:prepend(vim.fn.getcwd())
local sent = {}
local pane, pid = "python", 10
local answer
package.loaded["rex.core"] = {
  cmd = function(name, fn, opts)
    vim.api.nvim_create_user_command(name, fn, opts or {})
  end,
  pick_pane = function(_, cb)
    if pane then
      cb(pane)
    end
  end,
  input = function(_, cb)
    if answer then
      cb(answer)
    end
  end,
  block = function()
    return "editor"
  end,
  json = function(args)
    assert(args[4] == "editor" and args[7] == "process")
    assert(pid, "pane closed")
    return { foreground = { pid = pid } }
  end,
  send = function(id, text, submit)
    table.insert(sent, { id, text, submit })
  end,
}
local repl = require("rex.repl")
local agent = require("rex.agent")
repl.setup()
agent.setup({ submit = false })
vim.api.nvim_buf_set_lines(0, 0, -1, false, { "# %%", "x = 1", "print(x)", "# %% next", "y = 2" })
vim.api.nvim_win_set_cursor(0, { 2, 0 })
vim.cmd.RexSendCell()
assert(vim.deep_equal(sent[1], { "python", "x = 1\nprint(x)", true }))
pane = "assistant"
vim.cmd("2,3RexExplain")
assert(
  vim.deep_equal(sent[2], { "assistant", "Explain this code.\n\n[No Name]:2-3\nx = 1\nprint(x)", false })
)
vim.cmd.RexSendLine()
assert(sent[3][1] == "python" and sent[3][2] == "x = 1")
vim.cmd.RexAsk()
assert(#sent == 3)
answer = "Why?"
vim.cmd.RexAsk()
assert(sent[4][2] == "Why?\n\n[No Name]:2-2\nx = 1")
vim.cmd("normal! 0v2l\27")
vim.cmd("'<,'>RexSend")
assert(sent[5][2] == "x =")
vim.cmd("normal! 0" .. repl.operator() .. "iw")
assert(sent[6][2] == "x")
pid = 11
assert(not pcall(repl.send, "oops"))
assert(#sent == 6)
pane = nil
vim.cmd.RexSendBuffer()
assert(#sent == 6)
pane = "new"
vim.cmd.RexReplTarget()
vim.cmd.RexSendBuffer()
assert(sent[7][1] == "new" and sent[7][2]:match("y = 2$"))
vim.api.nvim_win_set_cursor(0, { 4, 3 })
vim.cmd.RexSendCell()
assert(sent[8][2] == "y = 2")
local ns = vim.api.nvim_create_namespace("fixture")
vim.diagnostic.set(ns, 0, {
  { lnum = 1, col = 0, message = "unrelated" },
  { lnum = 4, col = 0, message = "unused" },
})
agent.setup({ diagnostics = true })
vim.cmd.RexAgentTarget()
vim.cmd("5RexFix")
assert(sent[9][2]:match("unused") and not sent[9][2]:match("unrelated"))
pid = nil
assert(not pcall(repl.send, "closed pane"))
pane, pid = "replacement", 12
repl.send("retry")
assert(sent[10][1] == "replacement")
local proposal = vim.fn.tempname()
vim.fn.writefile({ "proposed change" }, proposal)
vim.cmd.RexDiff(proposal)
assert(vim.wo.diff and vim.api.nvim_get_current_line() == "proposed change")
print("Rex REPL, agent sends, retargeting and diff passed")
