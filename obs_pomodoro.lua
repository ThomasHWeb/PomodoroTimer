local here = debug.getinfo(1, "S").source:match("@?(.*/)") or ""
local pomodoro = dofile(here .. 'pomodoro.lua')
local obs = obslua

function script_load(_)    obs.timer_add(pomodoro.update_timer, 1000) end
function script_unload()   obs.timer_remove(pomodoro.update_timer)  end

function script_description()
  return [[
    Pomodoro Timer with blinking progress bar.
    Use Start, Stop & Skip Session.
  ]]
end

function script_properties()
  local p = obs.obs_properties_create()
  obs.obs_properties_add_button(p, "start_btn", "Start Timer", pomodoro.on_start_button_clicked)
  obs.obs_properties_add_button(p, "pause_resume_btn",  "Pause / Resume Timer",  pomodoro.on_pause_resume_button_clicked)
  obs.obs_properties_add_button(p, "reset_btn",  "Reset Timer",  pomodoro.on_reset_button_clicked)
  obs.obs_properties_add_button(p, "skip_btn",  "Skip Session", pomodoro.on_skip_timer_button_clicked)
  obs.obs_properties_add_button(p, "add_minute_btn", "Add 1 minute to Timer", pomodoro.on_add_one_minute_to_timer)
  obs.obs_properties_add_button(p, "add_session_btn", "Add 1 additional session", pomodoro.on_add_one_session)
  obs.obs_properties_add_button(p, "remove_session_btn", "Remove 1 additional session", pomodoro.on_remove_additional_session)
  obs.obs_properties_add_bool(p, "fast_mode", "Fast Mode (Testing)")
  obs.obs_properties_add_text(p, "timer_source_name", "Timer Text Source", obs.OBS_TEXT_DEFAULT)
  obs.obs_properties_add_text(p, "session_source_name", "Session Text Source", obs.OBS_TEXT_DEFAULT)
  obs.obs_properties_add_text(p, "title_period_source_name", "Title period Text Source", obs.OBS_TEXT_DEFAULT)
  obs.obs_properties_add_text(p, "sound_source_name", "Alert Sound Source", obs.OBS_TEXT_DEFAULT)
  obs.obs_properties_add_text(p, "victory_fanfare_source_name", "Victory Fanfare Sound Source", obs.OBS_TEXT_DEFAULT)
  obs.obs_properties_add_int(p, "focus_duration",      "Focus Minutes",       1, 1440, 1)
  obs.obs_properties_add_int(p, "short_break_minutes", "Short Break Minutes", 1, 1440, 1)
  obs.obs_properties_add_int(p, "long_break_minutes",  "Long Break Minutes",  1, 1440, 1)
  obs.obs_properties_add_int(p, "session_limit",       "Session Limit per Cycle",       1, 100, 1)
  obs.obs_properties_add_int(p, "cycle_limit",       "Cycle Limit",       1, 100, 1)
  obs.obs_properties_add_text(p, "session_limit_reached_message", "Session-Limit Reached Message", obs.OBS_TEXT_DEFAULT)
  
  return p
end

function script_update(data)
  pomodoro.fast_mode      = obs.obs_data_get_bool(data, "fast_mode")
  pomodoro.time_multiplier = pomodoro.fast_mode and 60 or 1

  pomodoro.timer_source_name                    = obs.obs_data_get_string(data, "timer_source_name")
  pomodoro.session_source_name            = obs.obs_data_get_string(data, "session_source_name")
  pomodoro.title_period_source_name       = obs.obs_data_get_string(data, "title_period_source_name")
  pomodoro.sound_source_name              = obs.obs_data_get_string(data, "sound_source_name")
  pomodoro.victory_fanfare_source_name    = obs.obs_data_get_string(data, "victory_fanfare_source_name")
  pomodoro.focus_duration_minutes         = obs.obs_data_get_int(data, "focus_duration")
  pomodoro.short_break_minutes            = obs.obs_data_get_int(data, "short_break_minutes")
  pomodoro.long_break_minutes             = obs.obs_data_get_int(data, "long_break_minutes")
  pomodoro.session_limit                  = obs.obs_data_get_int(data, "session_limit")
  pomodoro.cycle_limit = obs.obs_data_get_int(data, "cycle_limit")
  pomodoro.session_limit_reached_message  = obs.obs_data_get_string(data, "session_limit_reached_message")
end

function script_defaults(data)
  obs.obs_data_set_default_bool(data, "fast_mode", false)
  obs.obs_data_set_default_string(data, "timer_source_name", pomodoro.timer_source_name)
  obs.obs_data_set_default_string(data, "session_source_name", pomodoro.session_source_name)
  obs.obs_data_set_default_string(data, "title_period_source_name", pomodoro.title_period_source_name)
  obs.obs_data_set_default_string(data, "sound_source_name", pomodoro.sound_source_name)
  obs.obs_data_set_default_string(data, "victory_fanfare_source_name", pomodoro.victory_fanfare_source_name)
  obs.obs_data_set_default_int(data, "focus_duration", pomodoro.focus_duration_minutes)
  obs.obs_data_set_default_int(data, "short_break_minutes", pomodoro.short_break_minutes)
  obs.obs_data_set_default_int(data, "long_break_minutes", pomodoro.long_break_minutes)
  obs.obs_data_set_default_int(data, "session_limit", pomodoro.session_limit)
  obs.obs_data_set_default_int(data, "cycle_limit", pomodoro.cycle_limit)
  obs.obs_data_set_default_string(data, "session_limit_reached_message", pomodoro.session_limit_reached_message)
end

function script_save(_) end

