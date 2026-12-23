local M = {}

function M.block()
  local id = M.block_id or vim.env.REX_BLOCK
  assert(id and id:match("^block:[%x%-]+$"), "Open Neovim in a Rex terminal or specify its full block ID")
  return id
end

function M.call(args, stdin)
  local cmd = vim.list_extend({ "rex", "--timeout", "3s" }, args)
  local result = vim.system(cmd, { text = true, stdin = stdin }):wait(4000)
  if result.code ~= 0 then
    error(vim.trim(result.stderr or "Rex timed out"), 0)
  end
  return result.stdout
end

function M.json(args, stdin)
  return vim.json.decode(M.call(args, stdin))
end

function M.safe(fn)
  return function(...)
    local ok, err = pcall(fn, ...)
    if not ok then
      vim.notify(tostring(err), vim.log.levels.ERROR, { title = "rex.nvim" })
    end
  end
end

function M.cmd(name, callback, opts)
  vim.api.nvim_create_user_command(name, M.safe(callback), opts or {})
end

function M.client()
  if M.client_id or vim.env.REX_CLIENT then
    return M.client_id or vim.env.REX_CLIENT
  end
  local session = M.json({ "session", "inspect", M.block(), "--json" })
  local id
  for _, client in ipairs(session.clients or {}) do
    if client.info and client.info.kind == "app" and client.connection_state == "connected" then
      assert(not id, "Multiple Rex apps attached. Set client in rex.setup()")
      id = client.client_id
    end
  end
  assert(id, "No Rex app attached to this session")
  return id
end

function M.action(name, args)
  local id = M.block()
  local cmd = { "-C", M.client(), "do", "-s", id, "-b", id, name }
  if args then
    vim.list_extend(cmd, { "--args", vim.json.encode(args) })
  end
  return M.call(cmd)
end

function M.send(target, text, submit)
  local id = M.block()
  assert(target ~= id and target:match("^block:[%x%-]+$"), "Choose another Rex terminal")
  local args = { "send", "-s", id, "-b", target }
  if submit then
    table.insert(args, "--submit")
  end
  M.call(args, text)
end

function M.notify(message, state)
  if M.activity then
    return require("rex.activity").notify(message, state)
  end
  vim.notify(message, state == "error" and vim.log.levels.ERROR or vim.log.levels.INFO)
end

function M.pick_pane(title, callback)
  require("rex.pickers").panes(title, callback, true)
end

function M.input(title, callback)
  require("rex.pickers").input({ prompt = title }, M.safe(callback))
end

return M
