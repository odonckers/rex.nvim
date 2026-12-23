vim.opt.runtimepath:prepend(vim.fn.getcwd())
local rex = require("rex")
local core = require("rex.core")
local id = "block:abcd"
local calls, response = {}, {}
vim.env.REX_CLIENT = nil
local executable = vim.fn.executable
vim.fn.executable = function(cmd)
  if cmd == "rex" then
    return 1
  end
  return executable(cmd)
end
vim.env.REX_BLOCK = nil
rex.setup({ integrations = true })
assert(vim.fn.exists(":RexPanes") == 0)
local defaults = 0
vim.ui.select = function(items, _, done)
  defaults = defaults + 1
  done(items[1], 1)
end
vim.system = function(argv, opts, callback)
  assert(argv[1] == "rex")
  table.insert(calls, argv)
  if callback then
    assert(argv[6] == id and argv[8] == id)
    assert(vim.json.decode(opts.stdin).title)
    callback({ code = 0, stdout = vim.json.encode(response) })
  else
    return {
      wait = function()
        return { code = 0, stdout = "{}" }
      end,
    }
  end
end
rex.setup({ block = id, client = "demo", pickers = { select = true, input = true } })
assert(vim.fn.exists(":RexRun") == 0)
for cmd, action in pairs({
  Rex = "client.palette.toggle",
  RexSessions = "session.switch",
  RexHosts = "client.host.switch",
  RexThemes = "client.theme.change",
  RexActivity = "pane.view_activity",
}) do
  vim.cmd(cmd)
  assert(
    vim.deep_equal(
      calls[#calls],
      { "rex", "--timeout", "3s", "-C", "demo", "do", "-s", id, "-b", id, action }
    )
  )
end
local items = { { name = "same" }, { name = "same" } }
local function choose(reply, expected)
  response = reply
  local called = false
  vim.ui.select(items, {
    format_item = function(x)
      return x.name
    end,
  }, function(choice, i)
    assert(choice == items[expected] and i == expected)
    called = true
  end)
  assert(vim.wait(500, function()
    return called
  end))
end
choose({ value = "2" }, 2)
choose({ reason = "cancelled" }, nil)
assert(defaults == 0)
choose({ reason = "no_client" }, 1)
assert(defaults == 1)
local text
response = { value = "Rex" }
vim.ui.input({ prompt = "Title" }, function(value)
  text = value
end)
assert(vim.wait(500, function()
  return text == "Rex"
end))
assert(not pcall(rex.send, id, "text", true))
print("Rex actions, module selection, native UI, cancellation and fallback passed")
