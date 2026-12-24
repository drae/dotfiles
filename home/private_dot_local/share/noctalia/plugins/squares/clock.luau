-- One-line clock after the "mínimo" Rainmeter skin: time | day, with weekday over month.
-- Fixed-width slots, so the divider stays put as the digits change.
local BIG, SMALL = "Montserrat Ultra Light", "Montserrat Light"
local WIDTH, HEIGHT = 432, 80
local shown = nil

local function slot(key, width, height, justify, y, label)
  return ui.row({ key = key, width = width, height = height, justify = justify,
    align = "center", translateY = y }, { ui.label(label) })
end

local function big(text)
  return { text = text, fontFamily = BIG, fontSize = 64, color = "#ffffffcc", maxLines = 1 }
end

local function small(text, color)
  return { text = text, fontFamily = SMALL, fontSize = 25, color = color, maxLines = 1 }
end

function update()
  local stamp = os.date("%H:%M|%d|%a|%b")
  if stamp == shown then return end
  shown = stamp
  local time, day, weekday, month = string.match(stamp, "(.-)|(.-)|(.-)|(.*)")
  desktopWidget.render(ui.row({ width = WIDTH, height = HEIGHT, gap = 0, align = "center" }, {
    slot("time", 190, HEIGHT, "end", -2, big(time)),
    ui.box({ key = "gap", width = 37, height = 1, opacity = 0 }),
    ui.box({ key = "divider", width = 4, height = 78, fill = "#ffffffcc" }),
    ui.box({ key = "gap2", width = 38, height = 1, opacity = 0 }),
    slot("day", 90, HEIGHT, "start", -2, big(day)),
    ui.column({ key = "names", width = 73, height = HEIGHT, gap = 0, justify = "center", align = "start" }, {
      slot("weekday", 73, 28, "start", -3, small(string.upper(weekday), "#ffffffcc")),
      slot("month", 73, 28, "start", -3, small(string.upper(month), "#ffffff80")),
    }),
  }))
end

noctalia.setUpdateInterval(1000)
update()
