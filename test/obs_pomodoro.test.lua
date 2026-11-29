local here = debug.getinfo(1, "S").source:match("@?(.*/)") or ""

local mock_obs = dofile(here .. "mock_obs.lua")
_G.obslua = mock_obs.obs

local TIMER, SESSION, TITLE, ALERT, FANFARE =
  "PomodoroTimer", "PomodoroSession", "PomodoroTitlePeriod",
  "AlertSound", "VictoryFanfare"

describe("obs_pomodoro.lua wiring", function()
  local main
  local pomodoro

  before_each(function()
    mock_obs._reset()
    pomodoro = dofile(here .. "../pomodoro.lua")
    main = dofile(here .. "../obs_pomodoro.lua") or _G  -- obs_pomodoro.lua defines globals, returns nothing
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
