vim.opt.runtimepath:prepend(vim.fn.getcwd())

local spawned, closed, callbacks, notices = {}, {}, {}, {}
local pane = "block:editor"
package.loaded["rex.core"] = {
  block = function()
    return pane
  end,
  cmd = function(name, fn, opts)
    vim.api.nvim_create_user_command(name, fn, opts or {})
  end,
  json = function(argv)
    table.insert(spawned, argv)
    return { block_ids = { "block:task" .. #spawned } }
  end,
  call = function(argv)
    if argv[1] == "capture" then
      assert(argv[5] == "block:task1")
      return "themes.lua:7:2: test error\n"
    end
    assert(argv[1] == "block" and argv[2] == "close")
    table.insert(closed, argv[#argv])
  end,
  notify = function(_, status)
    table.insert(notices, status)
  end,
}
vim.system = function(argv, _, callback)
  assert(argv[1] == "rex" and argv[2] == "wait" and argv[#argv] == "block:task" .. #spawned)
  table.insert(callbacks, callback)
end

local tasks = require("rex.tasks")
tasks.setup({ cwd = "tests" })
vim.cmd([[RexRun printf '%s' "two words" | cat]])
local args = spawned[1]
assert(args[3] == pane and args[5] == pane and vim.tbl_contains(args, "--focus=false"))
assert(args[#args] == [[printf '%s' "two words" | cat]])
assert(not pcall(tasks.run, "other"))
callbacks[1]({ code = 1, stdout = "{}" })
assert(vim.wait(500, function()
  return notices[2] == "error"
end))
local item = vim.fn.getqflist()[1]
assert(vim.api.nvim_buf_get_name(item.bufnr) == vim.fn.getcwd() .. "/tests/themes.lua")
assert(item.lnum == 7 and item.col == 2)

vim.cmd("RexRunLast")
assert(closed[1] == "block:task1" and vim.deep_equal(spawned[2], args))
vim.cmd("RexStop")
assert(closed[2] == "block:task2")
tasks.run("true")
callbacks[2]({ code = 1, stdout = "{}" })
callbacks[3]({ code = 0, stdout = "{}" })
assert(vim.wait(500, function()
  return closed[3] == "block:task3"
end))
assert(notices[6] == "done" and #notices == 6)
assert(not pcall(tasks.stop))
print("Rex task command, quickfix, rerun, stop, and completion passed")
