-- Runs in Rex so listing a whole session takes one CLI call.
local session = assert(rex.session.view({}))
local items = {}
for _, window in ipairs(session.windows) do
  for _, layer in ipairs(window.layers) do
    for _, pane in ipairs(layer.blocks) do
      local terminal = pane.creator_name == "com.superlogical.terminal"
      if pane.block_id ~= rex.block_id and (terminal or not rex.args.terminals) then
        local handle = terminal and rex.block(pane.block_id)
        local process = handle and handle:process()
        local foreground = process and process.foreground
        local title = handle and handle:title()
        local label = pane.label
        if label == "shell" and foreground then
          label = foreground.name
        end
        if title and title.title ~= "" then
          label = label .. " · " .. title.title
        end
        if foreground or not rex.args.terminals then
          table.insert(items, {
            id = pane.block_id,
            title = label,
            subtitle = window.label .. " · " .. pane.block_id:sub(-6),
            detail = foreground and foreground.cwd,
            pid = foreground and foreground.pid,
          })
        end
      end
    end
  end
end
return { items = items }
