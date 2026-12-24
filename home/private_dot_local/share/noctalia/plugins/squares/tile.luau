-- One 62px tile: label top left, value bottom right, history bars behind.
-- `max` is the reading that fills the tile, as in the Rainmeter originals.
local STATS = {
  cpu       = { label = "CPU",      unit = "%", max = 100 },
  ram       = { label = "RAM",      unit = "%", max = 100 },
  cpu_temp  = { label = "CPU Temp", unit = "C", max = 100 },
  gpu       = { label = "GPU",      unit = "%", max = 100, gpu = true },
  gpu_temp  = { label = "GPU Temp", unit = "C", max = 110, gpu = true },
  gpu_power = { label = "GPU Pwr",  unit = "W", max = 300 },
  coolant   = { label = "H2O Temp", unit = "C", max = 50 },
}

local SIZE, INNER, BARS, BAR_W = 62, 60, 30, 2
local FONT, FONT_SIZE = "Code Bold", 10.67 -- 8pt at 96 dpi

local id = noctalia.getConfig("stat") or "cpu"
local stat = STATS[id] or STATS.cpu
local history = {}
local coolantPath = nil
local powerPending = false
local gpuRequested = false

local function text(key, str, justify, y)
  return ui.row({ key = key, width = INNER, height = 14, paddingH = 3,
    justify = justify, align = "center", translateY = y }, {
    ui.label({ text = str, fontFamily = FONT, fontSize = FONT_SIZE,
      color = "#ffffff", shadow = true, maxLines = 1, baseline = "textFixedHeight" }),
  })
end

local function render(value)
  local bars = {}
  for i = 1, BARS do
    local v = history[#history - BARS + i]
    local h = v and math.floor(math.clamp(v / stat.max, 0, 1) * INNER + 0.5) or 0
    bars[i] = ui.box({ key = "b" .. i, width = BAR_W, height = math.max(h, 1),
      fill = "#ffffff4d", opacity = h > 0 and 1 or 0 })
  end
  local shown = value and (string.format("%.0f", value) .. stat.unit) or "--"
  desktopWidget.render(ui.column({
    width = SIZE, height = SIZE, padding = 1, gap = 0, clip = true,
    fill = "#ffffff1f", border = "#ffffff33", borderWidth = 1, align = "start",
  }, {
    ui.row({ key = "bars", width = INNER, height = INNER, gap = 0, align = "end" }, bars),
    -- Drawn over the bars: these offsets paint without affecting layout.
    text("label", stat.label, "start", -INNER + 5),
    text("value", shown, "end", -INNER + 28),
  }))
end

local function push(value)
  if value then
    table.insert(history, value)
    if #history > BARS then table.remove(history, 1) end
  end
  render(value)
end

-- hwmon numbering changes between boots, so look the pump up by name.
local function findCoolant()
  for _, dir in ipairs(noctalia.listDir("/sys/class/hwmon") or {}) do
    local base = "/sys/class/hwmon/" .. dir
    local name = noctalia.readFile(base .. "/name")
    if name and string.find(name, "d5next", 1, true) then
      return base .. "/temp1_input"
    end
  end
  return nil
end

local function readCoolant()
  coolantPath = coolantPath or findCoolant()
  local raw = coolantPath and noctalia.readFile(coolantPath)
  local milli = raw and tonumber((string.gsub(raw, "%s", "")))
  if not milli then
    coolantPath = nil
    return nil
  end
  return milli / 1000
end

local function readPower()
  if powerPending then return end
  powerPending = noctalia.runAsync(
    { "nvidia-smi", "--query-gpu=power.draw", "--format=csv,noheader,nounits" },
    function(result)
      powerPending = false
      push(result.exitCode == 0 and tonumber(string.match(result.stdout, "[%d%.]+")) or nil)
    end)
  if not powerPending then push(nil) end
end

function update()
  if id == "gpu_power" then return readPower() end
  if id == "coolant" then return push(readCoolant()) end
  if stat.gpu and not gpuRequested then
    gpuRequested = noctalia.setGpuMonitoring(true)
  end
  local s = noctalia.systemStats()
  if not s then return push(nil) end
  local value
  if id == "ram" then value = s.ram and s.ram.usagePercent
  elseif id == "cpu_temp" then value = s.cpu and s.cpu.tempC
  elseif id == "gpu" then value = s.gpu and s.gpu.usagePercent
  elseif id == "gpu_temp" then value = s.gpu and s.gpu.tempC
  else value = s.cpu and s.cpu.usagePercent end
  push(value)
end

noctalia.setUpdateInterval(2000)
update()
