-- One 62px tile: label top left, value bottom right, history bars behind.
-- `max` is the reading that fills the tile, as in the Rainmeter originals.
local STATS = {
  cpu        = { label = "CPU",      unit = "%", max = 100, decimals = 0 },
  ram        = { label = "RAM",      unit = "%", max = 100, decimals = 0 },
  cpu_temp   = { label = "CPU TEMP", unit = "C", max = 100, decimals = 1 },
  cpu_power  = { label = "CPU PWR",  unit = "W", max = 150, decimals = 1 },
  gpu        = { label = "GPU",      unit = "%", max = 100, decimals = 0, gpu = true },
  gpu_temp   = { label = "GPU TEMP", unit = "C", max = 110, decimals = 1 },
  gpu_power  = { label = "GPU PWR",  unit = "W", max = 300, decimals = 1 },
  coolant    = { label = "H2O TEMP", unit = "C", max = 75,  decimals = 1 },
  pump_power = { label = "PUMP PWR", unit = "W", max = 12,  decimals = 3 },
}

local SIZE, INNER, BARS, BAR_W = 62, 60, 30, 2
local FONT, FONT_SIZE = "Code Bold", 10.67 -- 8pt at 96 dpi

local id = noctalia.getConfig("stat") or "cpu"
local stat = STATS[id] or STATS.cpu
local history = {}
local pumpDir = nil
local lastEnergy, lastTime = nil, nil
local smiPending = false
local gpuRequested = false

local function text(key, str, justify, y)
  return ui.row({ key = key, width = INNER, height = 14, paddingH = 3,
    justify = justify, align = "center", translateY = y }, {
    ui.label({ text = str, fontFamily = FONT, fontSize = FONT_SIZE,
      color = "#ffffffcc", shadow = true, maxLines = 1, baseline = "textFixedHeight" }),
  })
end

local function render(value)
  local bars = {}
  for i = 1, BARS do
    local v = history[#history - BARS + i]
    local h = v and math.floor(math.clamp(v / stat.max, 0, 1) * INNER + 0.5) or 0
    bars[i] = ui.box({ key = "b" .. i, width = BAR_W, height = math.max(h, 1),
      fill = "#ffffff3d", opacity = h > 0 and 1 or 0 })
  end
  local shown = value and (string.format("%." .. stat.decimals .. "f", value) .. stat.unit) or "--"
  desktopWidget.render(ui.column({
    width = SIZE, height = SIZE, padding = 1, gap = 0, clip = true,
    fill = "#ffffff17", border = "#ffffffcc", borderWidth = 1, align = "start",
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

local function readNumber(path)
  local raw = noctalia.readFile(path)
  return raw and tonumber((string.gsub(raw, "%s", ""))) or nil
end

-- hwmon numbering changes between boots, so look the pump up by name.
local function findPump()
  for _, dir in ipairs(noctalia.listDir("/sys/class/hwmon") or {}) do
    local base = "/sys/class/hwmon/" .. dir
    local name = noctalia.readFile(base .. "/name")
    if name and string.find(name, "d5next", 1, true) then return base end
  end
  return nil
end

local function readPump(file, divisor)
  pumpDir = pumpDir or findPump()
  local raw = pumpDir and readNumber(pumpDir .. "/" .. file)
  if not raw then
    pumpDir = nil
    return nil
  end
  return raw / divisor
end

-- Package power, from the change in the energy counter (microjoules).
-- The counter is root-only by default; /etc/udev/rules.d/99-cpu-power.rules lets the wheel group read it.
local function readCpuPower()
  local energy = readNumber("/sys/class/powercap/intel-rapl:0/energy_uj")
  local now = os.clock()
  local watts = nil
  if energy and lastEnergy and energy >= lastEnergy and now > lastTime then
    watts = (energy - lastEnergy) / 1e6 / (now - lastTime)
  end
  lastEnergy, lastTime = energy, now
  return watts
end

-- Noctalia rounds the GPU temperature and has no power reading, so ask nvidia-smi.
local function readSmi(field)
  if smiPending then return end
  smiPending = noctalia.runAsync(
    { "nvidia-smi", "--query-gpu=" .. field, "--format=csv,noheader,nounits" },
    function(result)
      smiPending = false
      push(result.exitCode == 0 and tonumber(string.match(result.stdout, "[%d%.]+")) or nil)
    end)
  if not smiPending then push(nil) end
end

function update()
  if id == "gpu_power" then return readSmi("power.draw") end
  if id == "gpu_temp" then return readSmi("temperature.gpu") end
  if id == "coolant" then return push(readPump("temp1_input", 1000)) end
  if id == "pump_power" then return push(readPump("power1_input", 1e6)) end
  if id == "cpu_power" then return push(readCpuPower()) end
  if stat.gpu and not gpuRequested then
    gpuRequested = noctalia.setGpuMonitoring(true)
  end
  local s = noctalia.systemStats()
  if not s then return push(nil) end
  local value
  if id == "ram" then value = s.ram and s.ram.usagePercent
  elseif id == "cpu_temp" then value = s.cpu and s.cpu.tempC
  elseif id == "gpu" then value = s.gpu and s.gpu.usagePercent
  else value = s.cpu and s.cpu.usagePercent end
  push(value)
end

noctalia.setUpdateInterval(2000)
update()
