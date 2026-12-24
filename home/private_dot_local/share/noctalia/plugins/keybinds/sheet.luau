-- Reads the binds block of the niri config on every open, so the sheet always matches it.
local COLUMNS, COLUMN_WIDTH = 3, 344

-- Lua pattern on the niri action -> group, label. First match wins; related actions share a row.
-- Actions not listed here still appear, under "Other", with their niri name.
local ACTIONS = {
  { "^close%-window",                          "Windows", "Close window" },
  { "^focus%-column%-first",                   "Windows", "First window" },
  { "^focus%-column%-last",                    "Windows", "Last window" },
  { "^focus%-column%-",                        "Windows", "Move between windows" },
  { "^focus%-window%-",                        "Windows", "Move between windows" },
  { "^move%-column%-to%-first",                "Windows", "Send window to start" },
  { "^move%-column%-to%-last",                 "Windows", "Send window to end" },
  { "^move%-column%-left",                     "Windows", "Rearrange windows" },
  { "^move%-column%-right",                    "Windows", "Rearrange windows" },
  { "^move%-window%-down$",                    "Windows", "Rearrange windows" },
  { "^move%-window%-up$",                      "Windows", "Rearrange windows" },
  { "^toggle%-window%-floating",               "Windows", "Float or tile window" },
  { "^switch%-focus%-between%-floating",       "Windows", "Switch floating / tiled" },
  { "^consume%-or%-expel",                     "Windows", "Stack left / right" },
  { "^consume%-window",                        "Windows", "Add next to stack" },
  { "^expel%-window",                          "Windows", "Take out of stack" },
  { "^toggle%-column%-tabbed",                 "Windows", "Show stack as tabs" },
  { "^toggle%-overview",                       "Workspaces", "Overview" },
  { "^focus%-workspace%-",                     "Workspaces", "Next / previous" },
  { "^focus%-workspace %d",                    "Workspaces", "Go to workspace" },
  { "^move%-column%-to%-workspace%-",          "Workspaces", "Take window along" },
  { "^move%-column%-to%-workspace %d",         "Workspaces", "Send window to" },
  { "^move%-workspace%-",                      "Workspaces", "Reorder workspaces" },
  { "^focus%-monitor",                         "Monitors", "Move focus" },
  { "^move%-column%-to%-monitor",              "Monitors", "Send window" },
  { "^maximize%-column",                       "Size", "Full width" },
  { "^fullscreen%-window",                     "Size", "Full screen" },
  { "^expand%-column",                         "Size", "Fill free space" },
  { "^switch%-preset%-column%-width",          "Size", "Cycle widths" },
  { "^switch%-preset%-window%-height",         "Size", "Cycle heights" },
  { "^reset%-window%-height",                  "Size", "Reset height" },
  { "^set%-column%-width",                     "Size", "Narrower / wider" },
  { "^set%-window%-height",                    "Size", "Shorter / taller" },
  { "^center%-column",                         "Size", "Centre window" },
  { "^center%-visible",                        "Size", "Centre all visible" },
  { "^screenshot%-screen",                     "System", "Screenshot screen" },
  { "^screenshot%-window",                     "System", "Screenshot window" },
  { "^screenshot",                             "System", "Screenshot area" },
  { "^power%-off%-monitors",                   "System", "Turn screen off" },
  { "^quit",                                   "System", "Log out" },
  { "^toggle%-keyboard%-shortcuts%-inhibit",   "System", "Pass keys to app" },
}
local GROUPS = { "Apps and desktop", "Windows", "Workspaces", "Size", "System", "Monitors", "Other" }

local MODS = { Mod = "Super", Super = "Super", Ctrl = "Ctrl", Control = "Ctrl", Shift = "Shift", Alt = "Alt" }
local KEYS = {
  Left = "←", Down = "↓", Up = "↑", Right = "→", Page_Down = "PgDn", Page_Up = "PgUp",
  Slash = "/", grave = "`", BracketLeft = "[", BracketRight = "]", Comma = ",", Period = ".",
  Minus = "-", Equal = "=", Escape = "Esc", Print = "PrtSc", Delete = "Del",
  WheelScrollDown = "scroll", WheelScrollUp = "scroll", WheelScrollLeft = "scroll sideways",
  WheelScrollRight = "scroll sideways",
}

local rows, query, problem, opens = {}, "", nil, 0

local function classify(action, title)
  if title then return "Apps and desktop", title end
  for _, a in ACTIONS do
    if action:find(a[1]) then return a[2], a[3] end
  end
  return "Other", (action:gsub("%-", " "))
end

-- "alternate" keys do the same as an earlier key: vim letters and the scroll wheel.
local function parse(text)
  local found, byLabel, inBinds = {}, {}, false
  for line in text:gmatch("[^\n]+") do
    if line:find("^binds%s*{") then
      inBinds = true
    elseif inBinds and line:find("^}") then
      break
    elseif inBinds and not line:find("^%s*//") then
      local chord, props, action = line:match("^%s*(%S+)%s*(.-)%s*{%s*(.-)%s*;?%s*}%s*$")
      if chord and not chord:find("^XF86") then
        local group, label = classify(action, props:match('hotkey%-overlay%-title="([^"]*)"'))
        local parts = chord:split("+")
        local key = table.remove(parts)
        for i, m in parts do parts[i] = MODS[m] or m end
        local mods = table.concat(parts, "+")
        local row = byLabel[group .. label]
        if not row then
          row = { group = group, label = label, mods = mods, keys = {}, seen = {}, also = {}, search = "" }
          byLabel[group .. label] = row
          table.insert(found, row)
        end
        local shown = KEYS[key] or key
        local full = (mods ~= "" and mods .. "+" or "") .. shown
        if not row.seen[action] and mods == row.mods then
          row.seen[action] = true
          table.insert(row.keys, shown)
        elseif not table.find(row.also, full) then
          table.insert(row.also, full)
        end
        row.search ..= " " .. (label .. " " .. group .. " " .. full .. " " .. action):lower()
      end
    end
  end
  for _, row in found do
    local n = #row.keys
    if n > 4 then row.keys = { row.keys[1] .. " – " .. row.keys[n] } end
  end
  return found
end

local function cap(key, text)
  return ui.row({ key = key, paddingH = 7, height = 22, minWidth = 24, align = "center", justify = "center",
    fill = "surface_container_highest", radius = 6, border = "outline_variant", borderWidth = 1 }, {
    ui.label({ text = text, fontSize = 11, fontWeight = "medium", maxLines = 1 }),
  })
end

local function bindRow(row)
  local caps = {}
  if row.mods ~= "" then
    for i, m in row.mods:split("+") do table.insert(caps, cap("m" .. i, m)) end
  end
  for i, k in row.keys do table.insert(caps, cap("k" .. i, k)) end
  return ui.row({ key = row.label, height = 28, align = "center", justify = "space_between", gap = 8,
    tooltip = #row.also > 0 and "Also: " .. table.concat(row.also, ", ") or nil }, {
    ui.label({ text = row.label, fontSize = 13, maxLines = 1, flexGrow = 1 }),
    ui.row({ key = "caps", gap = 4, align = "center" }, caps),
  })
end

local function matches(row)
  for word in query:lower():gmatch("%S+") do
    if not row.search:find(word, 1, true) then return false end
  end
  return true
end

local function render()
  local sections, total = {}, 0
  for _, group in GROUPS do
    local items = {}
    for _, row in rows do
      if row.group == group and matches(row) then table.insert(items, bindRow(row)) end
    end
    if #items > 0 then
      table.insert(sections, { size = #items + 1.6, node = ui.column({ key = group, gap = 2, align = "stretch" }, {
        ui.label({ text = group, fontSize = 13, fontWeight = "bold", color = "primary" }),
        ui.column({ key = "items", gap = 0, align = "stretch" }, items),
      }) })
      total += #items + 1.6
    end
  end

  -- Each group goes into the shortest column so far, biggest group first.
  table.sort(sections, function(a, b) return a.size > b.size end)
  local columns, heights = {}, {}
  for i = 1, COLUMNS do columns[i], heights[i] = {}, 0 end
  for _, s in sections do
    local best = 1
    for i = 2, COLUMNS do if heights[i] < heights[best] then best = i end end
    table.insert(columns[best], s.node)
    heights[best] += s.size
  end
  local body = {}
  for i = 1, COLUMNS do
    body[i] = ui.column({ key = "col" .. i, width = COLUMN_WIDTH, gap = 14, align = "stretch" }, columns[i])
  end

  local message = problem or (total == 0 and "Nothing matches “" .. query .. "”") or nil
  panel.render(ui.column({ gap = 14, padding = 4, align = "stretch" }, {
    ui.row({ key = "head", align = "center", gap = 12 }, {
      ui.glyph({ name = "keyboard", size = 20, color = "primary" }),
      ui.label({ text = "Keybinds", fontSize = 17, fontWeight = "bold", flexGrow = 1 }),
      -- A new key per open: an input keeps its text for as long as its key stays the same.
      ui.input({ key = "search" .. opens, width = 300, value = query, placeholder = "Search, e.g. screenshot", focus = true,
        onChange = "onSearch" }),
    }),
    message and ui.label({ key = "message", text = message, color = "on_surface_variant" })
      or ui.row({ key = "body", gap = 24, align = "start" }, body),
  }))
end

function onSearch(value)
  query = value
  render()
end

-- `panel-open drae/keybinds:sheet <words>` opens it already filtered.
function onOpen(context)
  query = context or ""
  opens += 1
  local text, err = noctalia.readFile(noctalia.expandPath(noctalia.getConfig("config")))
  rows = text and parse(text) or {}
  problem = not text and "Could not read the niri config: " .. tostring(err) or nil
  render()
end
