local pickers = require("rex.pickers")
local M = {}
local active

local function search(query, fallback)
  if vim.fn.executable("rg") == 0 then
    if fallback then
      return fallback(query)
    end
    return vim.notify("Install ripgrep to search this project", vim.log.levels.WARN)
  end

  local args = { "rg", "--no-config", "--glob", "!.git", "--glob", "!.jj" }
  if query then
    local pattern, globs = query:match("^(.-)%s+%-%-(.+)$")
    for glob in (globs or ""):gmatch("%S+") do
      vim.list_extend(args, { "--iglob", glob })
    end
    vim.list_extend(args, { "--json", "--smart-case", "-e", pattern or query })
  else
    vim.list_extend(args, { "--files", "--hidden", "--null" })
  end
  table.insert(args, ".")

  local cwd, rows, locations = vim.fn.getcwd(), {}, {}
  local pending, separator = "", query and "\n" or "\0"
  local job, overflow
  local function collect(_, chunk)
    if not chunk or overflow then
      return
    end
    local records = vim.split(pending .. chunk, separator, { plain = true })
    pending = table.remove(records)
    for _, record in ipairs(records) do
      local event = query and vim.json.decode(record)
      if not event or event.type == "match" then
        if fallback and #rows == 2000 then
          overflow = true
          if not job:is_closing() then
            job:kill(15)
          end
          return
        end
        local data = event and event.data
        local path = data and (data.path.text or vim.base64.decode(data.path.bytes)) or record
        path = path:gsub("^%./", "")
        local row = { id = tostring(#rows + 1), title = path }
        local location = { path = vim.fs.joinpath(cwd, path) }
        if data then
          location.line, location.col = data.line_number, data.submatches[1].start + 1
          row.title = vim.trim(data.lines.text or "[binary match]")
          if #row.title > 300 then
            row.title = row.title:sub(1, 300):gsub("[\192-\255][\128-\191]*$", "") .. "…"
          end
          if row.title == "" then
            row.title = "[blank line]"
          end
          row.subtitle = ("%s:%d:%d"):format(path, location.line, location.col)
        end
        table.insert(rows, row)
        locations[row.id] = location
      end
    end
  end

  if active and not active:is_closing() then
    active:kill(15)
  end
  job = vim.system(
    args,
    { cwd = cwd, stdout = collect },
    vim.schedule_wrap(function(result)
      if job ~= active then
        return
      end
      active = nil
      if overflow then
        return fallback(query)
      end
      if result.code > 1 then
        return vim.notify(vim.trim(result.stderr), vim.log.levels.ERROR)
      end
      if #rows == 0 then
        return vim.notify(query and "No matches" or "No files")
      end
      pickers.pick({ title = query and "Search project" or "Open file", items = rows }, function(id)
        local loc = locations[id]
        if loc then
          require("rex.editor").open(loc.path, loc.line, loc.col)
        end
      end)
    end)
  )
  active = job
end

function M.files(fallback)
  search(nil, fallback)
end

function M.grep(fallback, query)
  search(query, fallback)
end

return M
