-- luacheck: globals obslua script_properties script_load script_unload script_save script_update script_defaults
local obs = obslua

----------------------------------------------------------
-- Configuration Defaults
----------------------------------------------------------
local timer_source_name             = "PomodoroTimer"
local session_source_name           = "PomodoroSession"
local title_period_source_name      = "PomodoroTitlePeriod"
local sound_source_name             = "AlertSound"
local break_bgm_source_name         = "BreakBGM"
local session_limit_bgm_source_name = "SessionLimitMusic"

local focus_duration_minutes = 25
local short_break_minutes    = 5
local long_break_minutes     = 15
local session_limit          = 4
local cycle_limit = 2

local focus_message              = "Focus"
local short_break_message        = "Pause"
local long_break_message = "Pause"
local session_limit_reached_message = "The end"

local fast_mode      = false
local time_multiplier = 1

----------------------------------------------------------
-- Timer State
----------------------------------------------------------
local timer_active             = false
local time_left                = focus_duration_minutes * 60
local session_count            = 0
local cycle_count = 0
local mode                     = "focus"
local session_progress_minutes = 0
local is_paused = false

----------------------------------------------------------
-- Utility: Set Timer Text
----------------------------------------------------------
local function set_text_by_source_name(text, timer_source_name)
  local src = obs.obs_get_source_by_name(timer_source_name)
  if not src then return end

  local data = obs.obs_data_create()
  obs.obs_data_set_string(data, "text", text)
  obs.obs_source_update(src, data)
  obs.obs_data_release(data)
  obs.obs_source_release(src)
end

local function set_timer_text(text)
  set_text_by_source_name(text, timer_source_name)
end


local function set_session_text(text)
  set_text_by_source_name(text, session_source_name)
end

local function set_title_period_text(text)
  set_text_by_source_name(text, title_period_source_name)
end

----------------------------------------------------------
-- Utility: Media Controls
----------------------------------------------------------
local function play_media(name)
  if name == "" then return end
  local s = obs.obs_get_source_by_name(name)
  if not s then return end
  local d = obs.obs_source_get_settings(s)
  obs.obs_data_set_bool(d, "is_muted", false)
  obs.obs_source_update(s, d)
  obs.obs_data_release(d)
  obs.obs_source_media_restart(s)
  obs.obs_source_release(s)
end

local function stop_media(name)
  if name == "" then return end
  local s = obs.obs_get_source_by_name(name)
  if not s then return end
  local d = obs.obs_source_get_settings(s)
  obs.obs_data_set_bool(d, "is_muted", true)
  obs.obs_source_update(s, d)
  obs.obs_data_release(d)
  obs.obs_source_release(s)
end

local function play_alert_sound()
  play_media(sound_source_name)
end

----------------------------------------------------------
-- Timer Logic (called every second)
----------------------------------------------------------
local function update_timer()
  if not timer_active then return end

  -- countdown
  time_left = time_left - time_multiplier

  -- minute‐by‐minute track
  if mode == "focus" then
    local elapsed = (focus_duration_minutes * 60 - time_left) / 60
    local pm = math.floor(elapsed)
    if pm > session_progress_minutes then
      session_progress_minutes = pm
    end
  end

  -- phase transitions
  if time_left <= 0 then
    if mode == "focus" then
      session_count = session_count + 1
      if session_count >= session_limit and cycle_count >= cycle_limit - 1 then
      	set_title_period_text(session_limit_reached_message)
      	set_timer_text("")
        timer_active = false
        play_media(session_limit_bgm_source_name)
        return
      elseif session_count >= session_limit then
	mode = "long_break"
	time_left = long_break_minutes * 60
	cycle_count = cycle_count + 1
	session_count = 0
	set_title_period_text(long_break_message)
	play_alert_sound()
	play_media(break_bgm_source_name)
	session_progress_minutes = 0
      else
        mode = "short_break"
        time_left = short_break_minutes * 60
        set_title_period_text(short_break_message)
        play_alert_sound()
        play_media(break_bgm_source_name)
        session_progress_minutes = 0
      end
    else
      stop_media(break_bgm_source_name)
      play_alert_sound()
      mode = "focus"
      time_left = focus_duration_minutes * 60
      set_title_period_text(focus_message)
    end
  end

  -- update timer text
  if mode == "focus" then
    local m, s = math.floor(time_left/60), time_left%60
    set_timer_text(string.format(
      "%02d:%02d", m, s
    ))
    set_title_period_text(focus_message)
    set_session_text(string.format(
      "POMO %d/%d", session_count+1, session_limit
    ))
  elseif mode == "long_break" then
    local m, s = math.floor(time_left/60), time_left%60
    set_title_period_text(long_break_message)
    set_timer_text(string.format("%02d:%02d", m, s))
  else
    local m, s = math.floor(time_left/60), time_left%60
    set_title_period_text(short_break_message)
    set_timer_text(string.format("%02d:%02d", m, s))
  end
end

----------------------------------------------------------
-- Start/Pause/Stop Timer
----------------------------------------------------------
function start_timer()
  if not timer_active then
    time_left = focus_duration_minutes * 60
    session_progress_minutes = 0
    timer_active = true
  end
end

function pause_timer()
  if timer_active then
    timer_active = false
  else
    timer_active = true
  end
end

function stop_timer()
  if timer_active then timer_active = false end
  -- full reset
  time_left = focus_duration_minutes * 60
  session_count = 0
  cycle_count = 0
  session_progress_minutes = 0
  local m, s = focus_duration_minutes, 0
  set_timer_text(string.format(
    "%02d:%02d", m, s
  ))
  set_title_period_text(focus_message)
  set_session_text(string.format(
    "POMO 1/%d", session_limit
  ))
end

----------------------------------------------------------
-- Button Handlers
----------------------------------------------------------
local function on_start_button_clicked()  start_timer() return false end
local function on_pause_button_clicked()  pause_timer() return false end
local function on_stop_button_clicked()   stop_timer()  return false end

local function on_skip_timer_button_clicked()
  if mode == "focus" then
    session_count = session_count + 1
    if session_count >= session_limit and cycle_count >= cycle_limit - 1 then
      set_title_period_text(session_limit_reached_message)
      set_timer_text("")
      timer_active = false
      play_media(session_limit_bgm_source_name)
    elseif session_count >= session_limit then
      cycle_count = cycle_count + 1
      session_count = 0
      mode = "long_break"
      time_left = long_break_minutes * 60
      set_title_period_text(long_break_message)
      play_media(break_bgm_source_name)
    else
      mode = "short_break"
      time_left = short_break_minutes * 60
      set_title_period_text(short_break_message)
      play_alert_sound()
      play_media(break_bgm_source_name)
    end
    session_progress_minutes = 0
  else
    stop_media(break_bgm_source_name)
    play_alert_sound()
    mode = "focus"
    time_left = focus_duration_minutes * 60
    set_title_period_text(focus_message)
    session_progress_minutes = 0
  end
  return false
end

----------------------------------------------------------
-- OBS Script Hooks & UI
----------------------------------------------------------
function script_load(_)    obs.timer_add(update_timer, 1000) end
function script_unload()   obs.timer_remove(update_timer)  end

function script_description()
  return [[
    Pomodoro Timer with blinking progress bar.
    Use Start, Stop & Skip Session.
  ]]
end

function script_properties()
  local p = obs.obs_properties_create()
  obs.obs_properties_add_button(p, "start_btn", "Start Timer", on_start_button_clicked)
  obs.obs_properties_add_button(p, "pause_btn",  "Pause Timer",  on_pause_button_clicked)
  obs.obs_properties_add_button(p, "stop_btn",  "Stop Timer",  on_stop_button_clicked)
  obs.obs_properties_add_button(p, "skip_btn",  "Skip Session", on_skip_timer_button_clicked)
  obs.obs_properties_add_bool(p, "fast_mode", "Fast Mode (Testing)")
  obs.obs_properties_add_text(p, "timer_source_name", "Timer Text Source", obs.OBS_TEXT_DEFAULT)
  obs.obs_properties_add_text(p, "session_source_name", "Session Text Source", obs.OBS_TEXT_DEFAULT)
  obs.obs_properties_add_text(p, "sound_source_name", "Alert Sound Source", obs.OBS_TEXT_DEFAULT)
  obs.obs_properties_add_text(p, "break_bgm_source_name", "Break BGM Source", obs.OBS_TEXT_DEFAULT)
  obs.obs_properties_add_text(p, "session_limit_bgm_source_name", "Session-Limit Music Source", obs.OBS_TEXT_DEFAULT)
  obs.obs_properties_add_int(p, "focus_duration",      "Focus Minutes",       1, 1440, 1)
  obs.obs_properties_add_int(p, "short_break_minutes", "Short Break Minutes", 1, 1440, 1)
  obs.obs_properties_add_int(p, "long_break_minutes",  "Long Break Minutes",  1, 1440, 1)
  obs.obs_properties_add_int(p, "session_limit",       "Session Limit",       1, 100, 1)
  obs.obs_properties_add_int(p, "cycle_limit",       "Cycle Limit",       1, 100, 1)
  obs.obs_properties_add_text(p, "session_limit_reached_message", "Session-Limit Reached Message", obs.OBS_TEXT_DEFAULT)
  return p
end

function script_update(data)
  fast_mode      = obs.obs_data_get_bool(data, "fast_mode")
  time_multiplier = fast_mode and 60 or 1

  timer_source_name                    = obs.obs_data_get_string(data, "timer_source_name")
  session_source_name            = obs.obs_data_get_string(data, "session_source_name")
  title_period_source_name       = obs.obs_data_get_string(data, "title_period_source_name")
  sound_source_name              = obs.obs_data_get_string(data, "sound_source_name")
  break_bgm_source_name          = obs.obs_data_get_string(data, "break_bgm_source_name")
  session_limit_bgm_source_name  = obs.obs_data_get_string(data, "session_limit_bgm_source_name")
  focus_duration_minutes         = obs.obs_data_get_int(data, "focus_duration")
  short_break_minutes            = obs.obs_data_get_int(data, "short_break_minutes")
  long_break_minutes             = obs.obs_data_get_int(data, "long_break_minutes")
  session_limit                  = obs.obs_data_get_int(data, "session_limit")
  cycle_limit = obs.obs_data_get_int(data, "cycle_limit")
  session_limit_reached_message  = obs.obs_data_get_string(data, "session_limit_reached_message")
end

function script_defaults(data)
  obs.obs_data_set_default_bool(data, "fast_mode", false)
  obs.obs_data_set_default_string(data, "timer_source_name", timer_source_name)
  obs.obs_data_set_default_string(data, "session_source_name", session_source_name)
  obs.obs_data_set_default_string(data, "title_period_source_name", title_period_source_name)
  obs.obs_data_set_default_string(data, "sound_source_name", sound_source_name)
  obs.obs_data_set_default_string(data, "break_bgm_source_name", break_bgm_source_name)
  obs.obs_data_set_default_string(data, "session_limit_bgm_source_name", session_limit_bgm_source_name)
  obs.obs_data_set_default_int(data, "focus_duration", focus_duration_minutes)
  obs.obs_data_set_default_int(data, "short_break_minutes", short_break_minutes)
  obs.obs_data_set_default_int(data, "long_break_minutes", long_break_minutes)
  obs.obs_data_set_default_int(data, "session_limit", session_limit)
  obs.obs_data_set_default_int(data, "cycle_limit", cycle_limit)
  obs.obs_data_set_default_string(data, "session_limit_reached_message", session_limit_reached_message)
end

function script_save(_) end

