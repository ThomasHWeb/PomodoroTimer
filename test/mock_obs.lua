-- Minimal mock of the OBS (obslua) API surface used by pomodoro_v2.lua.
-- Sources are plain tables; text set via obs_source_update is stored on the
-- source so tests can assert on it.
local mock = {}

local sources = {}

function mock._reset()
  sources = {}
  mock._add_source("PomodoroTimer")
  mock._add_source("PomodoroSession")
  mock._add_source("PomodoroTitlePeriod")
  mock._add_source("AlertSound")
  mock._add_source("VictoryFanfare")
end

function mock._add_source(name)
  local src = { name = name, text = nil, settings = {}, restarts = 0 }
  sources[name] = src
  return src
end

function mock.text(source_name)
  local src = sources[source_name]
  return src and src.text or nil
end

function mock.restart_count(source_name)
  local src = sources[source_name]
  return src and src.restarts or 0
end

local obs = {}

function obs.obs_get_source_by_name(name)
  return sources[name]
end

function obs.obs_data_create()
  return {}
end

function obs.obs_data_release() end
function obs.obs_source_release() end

function obs.obs_data_set_string(data, key, value)
  data[key] = value
end

function obs.obs_data_set_bool(data, key, value)
  data[key] = value
end

function obs.obs_source_update(src, data)
  if data.text ~= nil then
    src.text = data.text
  end
  for k, v in pairs(data) do
    src.settings[k] = v
  end
end

function obs.obs_source_get_settings(src)
  return src.settings
end

function obs.obs_source_media_restart(src)
  src.restarts = src.restarts + 1
end

-- Timer registration (used by main.lua script_load/script_unload)
function obs.timer_add(fn, ms)
  mock._timer_cb = fn
  mock._timer_ms = ms
end

function obs.timer_remove(fn)
  mock._timer_cb = nil
end

-- Properties (used by main.lua script_properties)
obs.OBS_TEXT_DEFAULT = 0

function obs.obs_properties_create()
  return { props = {} }
end

function obs.obs_properties_add_button(p, id, label, cb)
  p.props[id] = { type = "button", callback = cb }
end

function obs.obs_properties_add_bool(p, id, label)
  p.props[id] = { type = "bool" }
end

function obs.obs_properties_add_text(p, id, label)
  p.props[id] = { type = "text" }
end

function obs.obs_properties_add_int(p, id, label)
  p.props[id] = { type = "int" }
end

-- Settings access (used by main.lua script_update/script_defaults)
function obs.obs_data_get_bool(data, key)
  return data[key] == true
end

function obs.obs_data_get_string(data, key)
  return data[key] or ""
end

function obs.obs_data_get_int(data, key)
  return data[key] or 0
end

function obs.obs_data_set_default_bool(data, key, value)
  if data[key] == nil then data[key] = value end
end

function obs.obs_data_set_default_string(data, key, value)
  if data[key] == nil then data[key] = value end
end

function obs.obs_data_set_default_int(data, key, value)
  if data[key] == nil then data[key] = value end
end

mock.obs = obs

return mock
