local core = require("rex.core")
local M = {}
local defaults, last = {}, nil

local function close(task)
  core.call({ "block", "close", "-s", task.id, task.id })
  task.id = nil
end

local function quickfix(task)
  local output = core.call({ "capture", "-s", task.id, "-b", task.id, "--trim", "--unwrap" })
  local lines = vim.split(output, "\n", { plain = true })
  table.insert(lines, 1, "Rex directory " .. task.cwd)
  local items = vim.fn.getqflist({ lines = lines, efm = "%DRex directory %f," .. task.efm }).items
  items = vim.tbl_filter(function(item)
    return item.valid == 1
  end, items)
  if #items > 0 then
    vim.fn.setqflist({}, " ", { title = "Rex: " .. task.command, items = items })
  end
end

local function finish(task, result)
  if task ~= last or not task.id then
    return
  end
  task.running = false
  if result.stdout == "" then
    task.id = nil
    core.notify("Rex wait: " .. vim.trim(result.stderr), "error")
  elseif result.code == 0 then
    if task.opts.close_on_success ~= false then
      pcall(close, task)
    end
    core.notify("Task finished", "done")
  else
    core.notify("Task exited with status " .. result.code, "error")
    if task.opts.quickfix ~= false then
      local ok, err = pcall(quickfix, task)
      if not ok then
        vim.notify(tostring(err), vim.log.levels.WARN)
      end
    end
  end
end

function M.run(command, opts)
  assert(not (last and last.running), "A task is running. Use :RexStop first")
  assert(command and command:find("%S"), "Provide a task command")
  opts = vim.tbl_extend("force", defaults, opts or {})
  local editor = core.block()
  local task = {
    command = command,
    opts = opts,
    cwd = vim.fn.fnamemodify(opts.cwd or vim.fn.getcwd(), ":p"),
    efm = vim.o.errorformat,
    running = true,
  }
  local result = core.json({
    "run",
    "-s",
    editor,
    "-b",
    editor,
    "--split",
    opts.direction or "below",
    "--ratio",
    tostring(math.floor((opts.size or 0.3) * 100)),
    "--focus=" .. tostring(opts.focus == true),
    "--cwd",
    task.cwd,
    "--json",
    "--keep-open",
    "--env",
    "PATH",
    "--shell=none",
    "--",
    vim.o.shell,
    "-c",
    command,
  })
  task.id = assert(result.block_ids[1], "Rex did not return a task pane")
  if last and last.id then
    pcall(close, last)
  end
  last = task
  task.wait = vim.system(
    { "rex", "wait", "-s", task.id, "--json", task.id },
    { text = true },
    vim.schedule_wrap(function(exit)
      finish(task, exit)
    end)
  )
  core.notify("Task running", "working")
  return task.id
end

function M.stop()
  assert(last and last.id, "No Rex task pane")
  close(last)
  last.running = false
  core.notify("Task stopped", "done")
end

function M.setup(opts)
  defaults = opts or {}
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = vim.api.nvim_create_augroup("RexTask", { clear = true }),
    callback = function()
      if last and last.wait and not last.wait:is_closing() then
        last.wait:kill(15)
      end
    end,
  })
  core.cmd("RexRun", function(cmd)
    if cmd.args ~= "" then
      return M.run(cmd.args)
    end
    -- A shared Rex prompt can be answered by another client.
    local command = vim.fn.input("Run in Rex: ", "", "shellcmd")
    if command:find("%S") then
      M.run(command)
    end
  end, { nargs = "*", complete = "shellcmd" })
  core.cmd("RexRunLast", function()
    assert(last, "No previous task")
    M.run(last.command, vim.tbl_extend("force", last.opts, { cwd = last.cwd }))
  end)
  core.cmd("RexStop", M.stop)
end

return M
