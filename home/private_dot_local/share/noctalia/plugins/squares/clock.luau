-- One-line clock after the "mínimo" Rainmeter skin: time | day, with weekday over month.
-- Fixed-width slots, so the divider stays put as the digits change.
local BIG, SMALL = "Montserrat Ultra Light", "Montserrat Light"
local SCALE = 1.25 -- 1 is the size on the Windows desktop
local function px(n) return math.floor(n * SCALE + 0.5) end
local WIDTH, HEIGHT = px(432), px(80)
local shown = nil

local function slot(key, width, height, justify, y, label)
  return ui.row({ key = key, width = width, height = height, justify = justify,
    align = "center", translateY = y }, { ui.label(label) })
end

local function big(text)
  return { text = text, fontFamily = BIG, fontSize = px(64), color = "#ffffffcc", maxLines = 1 }
end

local function small(text, color)
  return { text = text, fontFamily = SMALL, fontSize = px(25), color = color, maxLines = 1 }
end

function update()
  local stamp = os.date("%H:%M|%d|%a|%b")
  if stamp == shown then return end
  shown = stamp
  local time, day, weekday, month = string.match(stamp, "(.-)|(.-)|(.-)|(.*)")
  desktopWidget.render(ui.row({ width = WIDTH, height = HEIGHT, gap = 0, align = "center" }, {
    slot("time", px(190), HEIGHT, "end", px(-2), big(time)),
    ui.box({ key = "gap", width = px(37), height = 1, opacity = 0 }),
    ui.box({ key = "divider", width = px(4), height = px(78), fill = "#ffffffcc" }),
    ui.box({ key = "gap2", width = px(38), height = 1, opacity = 0 }),
    slot("day", px(90), HEIGHT, "start", px(-2), big(day)),
    ui.column({ key = "names", width = px(73), height = HEIGHT, gap = 0, justify = "center", align = "start" }, {
      slot("weekday", px(73), px(28), "start", px(-3), small(string.upper(weekday), "#ffffffcc")),
      slot("month", px(73), px(28), "start", px(-3), small(string.upper(month), "#ffffff80")),
    }),
  }))
end

noctalia.setUpdateInterval(1000)
update()
