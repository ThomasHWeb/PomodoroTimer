-- luacheck: globals obslua script_properties script_load script_unload script_save script_update script_defaults
local obs = obslua
local pomodoro = {}

----------------------------------------------------------
-- Configuration Defaults
----------------------------------------------------------
pomodoro.timer_source_name             = "PomodoroTimer"
pomodoro.session_source_name           = "PomodoroSession"
pomodoro.title_period_source_name      = "PomodoroTitlePeriod"
pomodoro.sound_source_name             = "AlertSound"
pomodoro.victory_fanfare_source_name   = "VictoryFanfare"

pomodoro.focus_duration_minutes = 25
pomodoro.short_break_minutes    = 5
pomodoro.long_break_minutes     = 15
pomodoro.session_limit          = 4
pomodoro.additional_sessions    = 0
pomodoro.cycle_limit = 2

pomodoro.focus_message              = "Focus"
pomodoro.short_break_message        = "Pause"
pomodoro.long_break_message = "Pause"
pomodoro.session_limit_reached_message = "The end"

pomodoro.fast_mode      = false
pomodoro.time_multiplier = 1

----------------------------------------------------------
-- Timer State
----------------------------------------------------------
local timer_active             = false
local time_left                = pomodoro.focus_duration_minutes * 60
local session_count            = 0
local session_count_displayed  = 0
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
  set_text_by_source_name(text, pomodoro.timer_source_name)
end


local function update_session_text()
  local text = string.format(
    "POMO %d/%d", session_count_displayed + 1, pomodoro.session_limit * pomodoro.cycle_limit + pomodoro.additional_sessions
  )
  set_text_by_source_name(text, pomodoro.session_source_name)
end

local function set_title_period_text(text)
  set_text_by_source_name(text, pomodoro.title_period_source_name)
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

local function play_victory_fanfare()
  play_media(pomodoro.victory_fanfare_source_name)
end

local function play_alert_sound()
  play_media(pomodoro.sound_source_name)
end

local function set_end_state()
  set_title_period_text(pomodoro.session_limit_reached_message)
  set_timer_text("")
  timer_active = false
  play_victory_fanfare()
  session_progress_minutes = 0
end

local function set_short_break_state()
  mode = "short_break"
  time_left = pomodoro.short_break_minutes * 60
  set_title_period_text(pomodoro.short_break_message)
  play_alert_sound()
  session_progress_minutes = 0
end

local function set_long_break_state()
  mode = "long_break"
  time_left = pomodoro.long_break_minutes * 60
  cycle_count = cycle_count + 1
  session_count = 0
  set_title_period_text(pomodoro.long_break_message)
  play_alert_sound()
  session_progress_minutes = 0
end

local function set_focus_state()
  play_alert_sound()
  mode = "focus"
  time_left = pomodoro.focus_duration_minutes * 60
  set_title_period_text(pomodoro.focus_message)
  session_progress_minutes = 0
end

local function is_end()
  -- The pomodoro is over once the last session has been passed: completed
  -- full cycles * sessions per cycle, plus sessions done in the current
  -- cycle, must reach the configured total (extra sessions included).
  local completed_sessions = cycle_count * pomodoro.session_limit + session_count
  local total_sessions = pomodoro.session_limit * pomodoro.cycle_limit + pomodoro.additional_sessions

  return completed_sessions >= total_sessions
end

-- Shared by the tick callback and the skip button: counts a finished focus
-- session and moves to the next phase. Returns true when the run is over.
local function complete_session()
  session_count = session_count + 1
  session_count_displayed = session_count_displayed + 1

  if is_end() then
    set_end_state()
    return true
  elseif session_count >= pomodoro.session_limit then
    if cycle_count >= pomodoro.cycle_limit - 1 then
      -- Extra sessions in the last cycle: no long break before the end.
      set_short_break_state()
    else
      set_long_break_state()
    end
  else
    set_short_break_state()
  end
end

----------------------------------------------------------
-- Timer Logic (called every second)
----------------------------------------------------------
function pomodoro.update_timer()
  if not timer_active then return end

  -- countdown
  time_left = time_left - pomodoro.time_multiplier

  -- minute‐by‐minute track
  if mode == "focus" then
    local elapsed = (pomodoro.focus_duration_minutes * 60 - time_left) / 60
    local pm = math.floor(elapsed)
    if pm > session_progress_minutes then
      session_progress_minutes = pm
    end
  end

  -- phase transitions
  if time_left <= 0 then
    if mode == "focus" then
      if complete_session() then return end
    else
      set_focus_state()
    end
  end

  -- update timer text
  if mode == "focus" then
    local m, s = math.floor(time_left/60), time_left%60
    set_timer_text(string.format(
      "%02d:%02d", m, s
    ))
    set_title_period_text(pomodoro.focus_message)
    update_session_text()
  elseif mode == "long_break" then
    local m, s = math.floor(time_left/60), time_left%60
    set_title_period_text(pomodoro.long_break_message)
    set_timer_text(string.format("%02d:%02d", m, s))
  else
    local m, s = math.floor(time_left/60), time_left%60
    set_title_period_text(pomodoro.short_break_message)
    set_timer_text(string.format("%02d:%02d", m, s))
  end
end

----------------------------------------------------------
-- Start/Pause/Stop Timer
----------------------------------------------------------
local function start_timer()
  if not timer_active then
    time_left = pomodoro.focus_duration_minutes * 60
    session_progress_minutes = 0
    timer_active = true
  end
end

local function pause_resume_timer()
  if timer_active then
    timer_active = false
  else
    timer_active = true
  end
end

local function reset_timer()
  if timer_active then timer_active = false end

  -- full reset
  time_left = pomodoro.focus_duration_minutes * 60
  session_count = 0
  session_count_displayed = 0
  cycle_count = 0
  pomodoro.additional_sessions = 0
  session_progress_minutes = 0

  local m, s = pomodoro.focus_duration_minutes, 0
  set_timer_text(string.format(
    "%02d:%02d", m, s
  ))
  set_title_period_text(pomodoro.focus_message)
  update_session_text()
end


----------------------------------------------------------
-- Button Handlers
----------------------------------------------------------
function pomodoro.on_start_button_clicked()  start_timer() return false end
function pomodoro.on_pause_resume_button_clicked()  pause_resume_timer() return false end
function pomodoro.on_reset_button_clicked()  reset_timer()  return false end

function pomodoro.on_skip_timer_button_clicked()
  if mode == "focus" then
    complete_session()
  else
    set_focus_state()
  end

  return false
end

function pomodoro.on_add_one_minute_to_timer()
  timer_active = false
  time_left = time_left + 60
  timer_active = true
end

function pomodoro.on_add_one_session()
  pomodoro.additional_sessions = pomodoro.additional_sessions + 1
  update_session_text()
end

function pomodoro.on_remove_additional_session()
  if pomodoro.additional_sessions == 0 then
    return
  end

  pomodoro.additional_sessions = pomodoro.additional_sessions - 1
  update_session_text()
end

return pomodoro
