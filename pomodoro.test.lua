-- Tests for pomodoro.lua (a module returning a `pomodoro` table).
-- Run from the repository root with: busted pomodoro.test.lua

local here = debug.getinfo(1, "S").source:match("@?(.*/)") or ""

local mock_obs = dofile(here .. "test/mock_obs.lua")
_G.obslua = mock_obs.obs

-- Sources used by pomodoro.lua
local TIMER, SESSION, TITLE, ALERT, FANFARE =
  "PomodoroTimer", "PomodoroSession", "PomodoroTitlePeriod",
  "AlertSound", "VictoryFanfare"

-- The module under test, reloaded with fresh internal state for each test.
local pomodoro

local function load_pomodoro()
  mock_obs._reset()
  pomodoro = dofile(here .. "pomodoro.lua")
end

local function tick(n)
  for _ = 1, n do
    pomodoro.update_timer()
  end
end

-- Defaults in pomodoro.lua: 25 min focus, 5 min short break,
-- 15 min long break, 4 sessions, 2 cycles, 0 additional.
local FOCUS = 25 * 60
local SHORT = 5 * 60
local LONG = 15 * 60

describe("pomodoro", function()

  describe("start", function()
    it("renders a focus timer on the first tick", function()
      load_pomodoro()
      pomodoro.on_start_button_clicked()
      tick(1)
      assert.are.equal("24:59", mock_obs.text(TIMER))
      assert.are.equal("Focus", mock_obs.text(TITLE))
      assert.are.equal("POMO 1/8", mock_obs.text(SESSION))
    end)

    it("does not count down while inactive", function()
      load_pomodoro()
      tick(10)
      assert.is_nil(mock_obs.text(TIMER))
    end)
  end)

  describe("countdown", function()
    it("decrements by one second per tick", function()
      load_pomodoro()
      pomodoro.on_start_button_clicked()
      tick(1)
      assert.are.equal("24:59", mock_obs.text(TIMER))
      tick(59)
      assert.are.equal("24:00", mock_obs.text(TIMER))
      tick(1)
      assert.are.equal("23:59", mock_obs.text(TIMER))
    end)
  end)

  describe("phase transitions", function()
    it("switches to a short break after one focus session", function()
      load_pomodoro()
      pomodoro.on_start_button_clicked()
      tick(FOCUS)
      assert.are.equal("Pause", mock_obs.text(TITLE))
      assert.are.equal("05:00", mock_obs.text(TIMER))
      assert.is_true(mock_obs.restart_count(ALERT) >= 1)
    end)

    it("returns to focus after the short break", function()
      load_pomodoro()
      pomodoro.on_start_button_clicked()
      tick(FOCUS + SHORT)
      assert.are.equal("Focus", mock_obs.text(TITLE))
      assert.are.equal("25:00", mock_obs.text(TIMER))
      assert.are.equal("POMO 2/8", mock_obs.text(SESSION))
    end)

    it("switches to a long break after session_limit focus sessions", function()
      load_pomodoro()
      pomodoro.on_start_button_clicked()
      -- 3 full (focus + short break) cycles
      tick((FOCUS + SHORT) * 3)
      assert.are.equal("POMO 4/8", mock_obs.text(SESSION))
      -- 4th focus session ends -> long break
      tick(FOCUS)
      assert.are.equal("Pause", mock_obs.text(TITLE))
      assert.are.equal("15:00", mock_obs.text(TIMER))
    end)

    it("reaches the end state exactly when the last session is passed", function()
      load_pomodoro()
      pomodoro.on_start_button_clicked()
      local ticks = 0
      while mock_obs.text(TITLE) ~= "The end" and ticks < 50000 do
        pomodoro.update_timer()
        ticks = ticks + 1
      end
      assert.are.equal("The end", mock_obs.text(TITLE))
      assert.are.equal("", mock_obs.text(TIMER))
      assert.is_true(mock_obs.restart_count(FANFARE) >= 1)
      -- defaults: 2 cycles x 4 sessions = 8 focus sessions,
      -- 6 short breaks between them, 1 long break after cycle 1
      assert.are.equal(8 * FOCUS + 6 * SHORT + LONG, ticks)
    end)

    it("extends the run by one session when an additional session is set", function()
      load_pomodoro()
      pomodoro.on_add_one_session() -- total = 9 focus sessions
      pomodoro.on_start_button_clicked()
      local ticks = 0
      while mock_obs.text(TITLE) ~= "The end" and ticks < 50000 do
        pomodoro.update_timer()
        ticks = ticks + 1
      end
      -- 9 focus sessions + 7 short breaks + 1 long break
      assert.are.equal(9 * FOCUS + 7 * SHORT + LONG, ticks)
    end)

    it("reaches the end state when every session is skipped", function()
      load_pomodoro()
      pomodoro.on_start_button_clicked()
      -- 8 focus sessions skipped; skip in a break returns to focus
      for _ = 1, 20 do
        if mock_obs.text(TITLE) == "The end" then break end
        pomodoro.on_skip_timer_button_clicked()
      end
      assert.are.equal("The end", mock_obs.text(TITLE))
      assert.are.equal("", mock_obs.text(TIMER))
    end)
  end)

  describe("skip button", function()
    it("skips a focus session into a break", function()
      load_pomodoro()
      pomodoro.on_start_button_clicked()
      pomodoro.on_skip_timer_button_clicked()
      assert.are.equal("Pause", mock_obs.text(TITLE))
      tick(1)
      assert.are.equal("04:59", mock_obs.text(TIMER))
    end)

    it("skips a break back to focus", function()
      load_pomodoro()
      pomodoro.on_start_button_clicked()
      pomodoro.on_skip_timer_button_clicked()
      pomodoro.on_skip_timer_button_clicked()
      assert.are.equal("Focus", mock_obs.text(TITLE))
      tick(1)
      assert.are.equal("24:59", mock_obs.text(TIMER))
    end)
  end)

  describe("pause / resume", function()
    it("freezes the countdown while paused", function()
      load_pomodoro()
      pomodoro.on_start_button_clicked()
      tick(1) -- text is only rendered on ticks
      pomodoro.on_pause_resume_button_clicked()
      tick(10)
      assert.are.equal("24:59", mock_obs.text(TIMER))
    end)

    it("resumes the countdown after a pause", function()
      load_pomodoro()
      pomodoro.on_start_button_clicked()
      pomodoro.on_pause_resume_button_clicked()
      tick(10)
      pomodoro.on_pause_resume_button_clicked()
      tick(1)
      assert.are.equal("24:59", mock_obs.text(TIMER))
    end)
  end)

  describe("reset", function()
    it("restores the initial state and stops the timer", function()
      load_pomodoro()
      pomodoro.on_start_button_clicked()
      pomodoro.on_add_one_session()
      tick(120)
      pomodoro.on_reset_button_clicked()
      assert.are.equal("25:00", mock_obs.text(TIMER))
      assert.are.equal("Focus", mock_obs.text(TITLE))
      -- additional_sessions is reset too
      assert.are.equal("POMO 1/8", mock_obs.text(SESSION))
      tick(60)
      assert.are.equal("25:00", mock_obs.text(TIMER))
    end)
  end)

  describe("add one minute", function()
    it("extends the remaining time by 60 seconds", function()
      load_pomodoro()
      pomodoro.on_start_button_clicked()
      tick(30)
      assert.are.equal("24:30", mock_obs.text(TIMER))
      pomodoro.on_add_one_minute_to_timer()
      tick(1)
      assert.are.equal("25:29", mock_obs.text(TIMER))
    end)
  end)

  describe("additional sessions", function()
    it("increases the displayed session limit", function()
      load_pomodoro()
      pomodoro.on_add_one_session()
      assert.are.equal("POMO 1/9", mock_obs.text(SESSION))
    end)

    it("does not go below zero additional sessions", function()
      load_pomodoro()
      pomodoro.on_start_button_clicked()
      tick(1)
      pomodoro.on_remove_additional_session()
      assert.are.equal("POMO 1/8", mock_obs.text(SESSION))
    end)

    it("removes an added session", function()
      load_pomodoro()
      pomodoro.on_add_one_session()
      pomodoro.on_remove_additional_session()
      assert.are.equal("POMO 1/8", mock_obs.text(SESSION))
    end)
  end)

  describe("fast mode", function()
    it("counts down 60 seconds per tick when time_multiplier is 60", function()
      load_pomodoro()
      pomodoro.time_multiplier = 60
      pomodoro.on_start_button_clicked()
      tick(1)
      assert.are.equal("24:00", mock_obs.text(TIMER))
    end)
  end)

  describe("main.lua wiring", function()
    local main

    before_each(function()
      mock_obs._reset()
      pomodoro = dofile(here .. "pomodoro.lua")
      main = dofile(here .. "main.lua") or _G  -- main.lua defines globals, returns nothing
    end)

    local function settings(overrides)
      local s = {
        fast_mode = false,
        timer_source_name = TIMER,
        session_source_name = SESSION,
        title_period_source_name = TITLE,
        sound_source_name = ALERT,
        victory_fanfare_source_name = FANFARE,
        focus_duration = 25,
        short_break_minutes = 5,
        long_break_minutes = 15,
        session_limit = 4,
        cycle_limit = 2,
      }
      for k, v in pairs(overrides or {}) do s[k] = v end
      return s
    end

    it("loads script_defaults, script_properties and script_update without errors", function()
      main.script_defaults({})
      local p = main.script_properties()
      assert.is_function(p.props["start_btn"].callback)
      assert.is_function(p.props["remove_session_btn"].callback)
      main.script_update(settings())
    end)

    it("registers the module tick callback on script_load", function()
      main.script_load({})
      assert.are.equal(1000, mock_obs._timer_ms)
      assert.is_function(mock_obs._timer_cb)
    end)

    it("drives the timer through the registered callback in fast mode", function()
      main.script_load({})
      main.script_update(settings({ fast_mode = true }))
      main.script_properties().props["start_btn"].callback()
      mock_obs._timer_cb()
      assert.are.equal("24:00", mock_obs.text(TIMER))
      main.script_unload()
      assert.is_nil(mock_obs._timer_cb)
    end)
  end)

end)
