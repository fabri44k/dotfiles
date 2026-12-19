--!nonstrict
-- Bar widget (fork di faminec/clock, comportamento come il plugin "timer" di noctalia v4):
-- a riposo mostra solo un'icona; con cronometro o timer attivi mostra icona + tempo.

local Time = require("./lib/time.luau")

local PLUGIN_ID = "fabri/clock"
local PANEL_ID = PLUGIN_ID .. ":panel"
local RINGING_PANEL_ID = PLUGIN_ID .. ":ringing"

local STATE = {
  timer = "clock.timer",
  stopwatch = "clock.stopwatch",
  ringing = "clock.ringing",
  nextAlarm = "clock.nextAlarm",
  config = "clock.config",
  requestedTab = "clock.requestedTab",
  lastTab = "clock.lastTab",
}

local READOUT_FONT = "monospace"

-- isVertical() vale solo nel contesto di render dell'entry (nei callback di
-- state.watch restituisce false): lo leggo una volta al caricamento.
local isVertical = barWidget.isVertical()

local timer = { state = "idle" }
local stopwatch = { running = false, elapsedMs = 0 }
local ringing = nil
local nextAlarm = nil
local config = {}

-- Il tempo del cronometro va ridisegnato ogni secondo.
noctalia.setUpdateInterval(1000)

local function readOptions()
  local glyph = noctalia.getConfig("idle_glyph")
  if type(glyph) ~= "string" or glyph == "" then
    glyph = "clock"
  end
  return {
    idleGlyph = glyph,
    showStopwatch = noctalia.getConfig("show_stopwatch") ~= false,
    showTimer = noctalia.getConfig("show_timer") ~= false,
    showAlarm = noctalia.getConfig("show_alarm") ~= false,
  }
end

-- HH:MM:SS sopra l'ora, altrimenti MM:SS (come la v4)
local function formatHms(ms)
  local total = math.max(0, math.floor((ms or 0) / 1000))
  local hours = math.floor(total / 3600)
  local minutes = math.floor(total / 60) % 60
  local seconds = total % 60
  if hours > 0 then
    return string.format("%02d:%02d:%02d", hours, minutes, seconds)
  end
  return string.format("%02d:%02d", minutes, seconds)
end

local function stopwatchMs()
  local total = stopwatch.elapsedMs or 0
  if stopwatch.running then
    local now = noctalia.nowMs()
    total = total + math.max(0, now - (stopwatch.startedAtMs or now))
  end
  return total
end

local function stopwatchActive()
  return stopwatch.running == true or (stopwatch.elapsedMs or 0) > 0
end

local function timerActive()
  return timer.state == "running" or timer.state == "paused"
end

local function timerMs()
  if timer.state == "running" then
    return math.max(0, (timer.endAtMs or 0) - noctalia.nowMs())
  end
  return math.max(0, timer.remainingMs or 0)
end

local function alarmText(alarm)
  local text, suffix = Time.formatClock(alarm.hour, alarm.minute, config.is12h)
  if suffix then
    return text .. " " .. suffix
  end
  return text
end

local function tooltipText()
  local lines = {}
  if ringing then
    if ringing.kind == "alarm" then
      local label = ringing.label and ringing.label ~= "" and ringing.label or noctalia.tr("alarms.default_label")
      lines[#lines + 1] = noctalia.tr("widget.ringing_alarm", { label = label })
    else
      lines[#lines + 1] = noctalia.tr("widget.ringing_timer")
    end
  end
  if stopwatchActive() then
    local status = noctalia.tr(stopwatch.running and "stopwatch.running" or "stopwatch.paused")
    lines[#lines + 1] = noctalia.tr("tabs.stopwatch") .. " " .. formatHms(stopwatchMs()) .. " · " .. status
  end
  if timerActive() then
    if (timer.count or 0) > 1 then
      lines[#lines + 1] = noctalia.tr("widget.timers_running", { count = timer.count, time = formatHms(timerMs()) })
    else
      lines[#lines + 1] = noctalia.tr("widget.timer_running", { time = formatHms(timerMs()) })
    end
  end
  if nextAlarm then
    local remaining = math.max(0, nextAlarm.atMs - noctalia.nowMs())
    local label = nextAlarm.label and nextAlarm.label ~= "" and nextAlarm.label or noctalia.tr("alarms.default_label")
    lines[#lines + 1] = noctalia.tr("widget.next_alarm", {
      time = alarmText(nextAlarm),
      remaining = Time.formatCompact(remaining),
      label = label,
    })
  end
  if #lines == 0 then
    lines[1] = "Clock"
  end
  return table.concat(lines, "\n")
end

-- Elementi da mostrare: { glyph, text, color } per ogni contatore attivo
local function segments(options)
  local out = {}
  if ringing then
    out[#out + 1] = { glyph = "bell-ringing", color = "error" }
    return out
  end
  if options.showStopwatch and stopwatchActive() then
    out[#out + 1] = {
      glyph = "stopwatch",
      text = formatHms(stopwatchMs()),
      color = stopwatch.running and "primary" or "on_surface_variant",
    }
  end
  if options.showTimer and timerActive() then
    local text = formatHms(timerMs())
    if (timer.count or 0) > 1 then
      text = tostring(timer.count) .. "× " .. text
    end
    out[#out + 1] = {
      glyph = "hourglass",
      text = text,
      color = timer.state == "running" and "primary" or "on_surface_variant",
    }
  end
  return out
end

local function idleGlyph(options)
  if options.showAlarm and nextAlarm then
    return "alarm"
  end
  return options.idleGlyph
end

local function renderVertical(options)
  local segs = segments(options)
  local glyph = idleGlyph(options)
  local color = "on_surface"
  if #segs > 0 then
    glyph = segs[1].glyph
    color = segs[1].color
  end
  barWidget.render(ui.column({
    align = "center",
    justify = "center",
    tooltip = tooltipText(),
  }, {
    ui.glyph({ name = glyph, size = 16, color = color }),
  }))
end

local function renderHorizontal(options)
  local segs = segments(options)
  local children = {}

  if #segs == 0 then
    children[1] = ui.glyph({ name = idleGlyph(options), size = 16, color = "on_surface" })
  else
    for _, seg in ipairs(segs) do
      children[#children + 1] = ui.glyph({ name = seg.glyph, size = 14, color = seg.color })
      if seg.text then
        children[#children + 1] = ui.label({
          text = seg.text,
          fontSize = 13,
          fontWeight = "bold",
          fontFamily = READOUT_FONT,
          color = seg.color,
        })
      end
    end
  end

  barWidget.render(ui.row({
    gap = 6,
    align = "center",
    tooltip = tooltipText(),
  }, children))
end

local function render()
  local options = readOptions()
  if isVertical or barWidget.isVertical() then
    renderVertical(options)
  else
    renderHorizontal(options)
  end
end

function update()
  render()
end

function onClick()
  if ringing then
    noctalia.togglePanel(RINGING_PANEL_ID)
    return
  end
  local tab = noctalia.state.get(STATE.lastTab) or "stopwatch"
  noctalia.state.set(STATE.requestedTab, tab)
  noctalia.togglePanel(PANEL_ID)
end

function onRightClick()
  if ringing then
    noctalia.togglePanel(RINGING_PANEL_ID)
    return
  end
  noctalia.state.set(STATE.requestedTab, "timer")
  noctalia.togglePanel(PANEL_ID)
end

function onIpc(event, payload)
  local name = tostring(event or ""):lower()
  if name == "open" then
    onClick()
  elseif name == "timer" then
    noctalia.state.set(STATE.requestedTab, "timer")
    noctalia.togglePanel(PANEL_ID)
  end
end

config = noctalia.state.get(STATE.config) or {}
timer = noctalia.state.get(STATE.timer) or { state = "idle" }
stopwatch = noctalia.state.get(STATE.stopwatch) or { running = false, elapsedMs = 0 }
ringing = noctalia.state.get(STATE.ringing)
nextAlarm = noctalia.state.get(STATE.nextAlarm)

noctalia.state.watch(STATE.timer, function(value)
  timer = value or { state = "idle" }
  render()
end)
noctalia.state.watch(STATE.stopwatch, function(value)
  stopwatch = value or { running = false, elapsedMs = 0 }
  render()
end)
noctalia.state.watch(STATE.ringing, function(value)
  ringing = value
  render()
end)
noctalia.state.watch(STATE.nextAlarm, function(value)
  nextAlarm = value
  render()
end)
noctalia.state.watch(STATE.config, function(value)
  config = value or {}
  render()
end)

render()
