vim.opt.runtimepath:prepend(vim.fn.getcwd())
vim.env.XDG_STATE_HOME = vim.fn.tempname()
local rex = require("rex")
local core = require("rex.core")
local palette = require("rex.palette")
core.block_id = "block:123"
rex.is_available = function()
  return true
end
local picked, external, custom
local callbacks = {}
local answer
package.loaded["rex.pickers"] = {
  input = function(_, done)
    done(answer)
  end,
}
package.loaded["rex.sources"] = {
  buffers = function()
    picked = "buffers"
  end,
}
package.loaded["rex.search"] = {
  files = function(fallback)
    fallback()
  end,
  grep = function(_, query)
    picked = query or "grep"
  end,
}
local opts = {
  fallback = function(name)
    external = name
  end,
  actions = {
    test = function()
      custom = true
    end,
  },
}
palette.setup(opts)
palette.setup(opts)
rex.pick("buffers")
assert(picked == "buffers")
picked = nil
rex.pick("resume")
assert(picked == "buffers")
rex.pick("grep")
picked = nil
rex.pick("resume")
assert(picked == "buffers", "cancelled grep changed the previous picker")
answer = "needle"
rex.pick("grep")
assert(picked == "needle")
picked = nil
rex.pick("resume")
assert(picked == "needle")
rex.pick("files")
assert(external == "files")
rex.pick("resume")
assert(external == "resume")
rex.pick("live_grep")
assert(external == "live_grep")
local foreground = { name = "nvim", pid = vim.uv.os_getppid() }
_G.rex = {
  action = function(spec)
    callbacks[spec.name] = spec.run
  end,
  block = function()
    return {
      process = function()
        return { foreground = foreground }
      end,
    }
  end,
  exec = function(argv)
    assert(argv[3]:find("123-" .. foreground.pid .. ".sock", 1, true))
    assert(argv[5]:find("dispatch('test')", 1, true))
    vim.fn.eval(argv[5])
    return { ok = true }
  end,
}
local register = assert(loadfile("rex/prompt.lua"))
register({ test = "Test" })
assert(callbacks.rex_nvim_buffers and callbacks.rex_nvim_workspace_symbols)
local ctx = { block_id = core.block_id }
callbacks.rex_nvim_test(ctx)
assert(vim.wait(500, function()
  return custom
end))
foreground.name = "zsh"
assert(not pcall(callbacks.rex_nvim_test, ctx))
assert(not pcall(register, { ["bad'"] = "Fail" }))
print("Rex palette dispatch, selection resume and external fallback passed")
