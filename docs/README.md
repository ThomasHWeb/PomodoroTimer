# Pomodoro Timer for OBS — User Guide

The Pomodoro Timer is a script for **OBS Studio** that runs focus sessions and breaks for you while you stream or record. It writes the countdown, your session progress, and the current period name directly into the text sources on your scene, and it plays sounds when it is time to switch.

The classic Pomodoro rhythm is: **25 minutes of focus → 5-minute short break → repeat, with a longer 15-minute break every few sessions.** This script follows that rhythm, but you can set every duration and message.

---

## How it works on screen

The script updates **five OBS text/media sources** (you choose which ones by name):

| Source | What it shows | Example |
|---|---|---|
| Timer text source | The countdown clock | `24:59` |
| Session text source | Which session you are on, out of the total | `POMO 2/8` |
| Title period source | The name of the current period | `Focus`, `Pause`, `The end` |
| Alert sound source | A sound played at each transition (focus ↔ break) | 🔔 |
| Victory fanfare source | A sound played when all sessions are done | 🎉 |

If a source name is empty or does not exist in your scene, the script simply skips it — you only need the sources you actually want.
> Create a Text FreeType 2 source in OBS, give it that exact name defined into the script settings (e.g. `PomodoroTimer`).

---

## Installation

1. Save this current directory and its content to your computer. `obs_pomodoro.lua` and `pomodoro.lua` files must be in the same location.
2. Open OBS Studio and go to **Tools → Scripts**.
3. Click the **+** button and select `obs_pomodoro.lua` file from that directory.
4. In the script settings, type the names of your OBS text sources (timer, session counter, period title) and your media sources (alert sound, victory fanfare).
5. Adjust the durations to your liking (see below).

---

## Controls / Settings
### The buttons

All controls are buttons at the top of the script's settings panel (**Tools → Scripts**):

| Button | What it does |
|---|---|
| **Start Timer** | Starts a fresh run from the beginning of a focus session. |
| **Pause / Resume Timer** | Freezes the countdown, then resumes where it left off. |
| **Reset Timer** | Stops everything and puts the counter back to zero. |
| **Skip Session** | Ends the current period immediately and moves to the next one. |
| **Add 1 minute to Timer** | Gives yourself one extra minute on the current countdown. |
| **Add 1 additional session** | Extends your day: one more focus session before "The end". |
| **Remove 1 additional session** | Takes that extra session back. |
| **Fast Mode (Testing)** | Makes time run 60× faster (1 real second = 1 timer minute). Great for testing your setup. |

---

### The settings

| Setting | Default | Meaning |
|---|---|---|
| Focus Minutes | 25 | Length of one focus session. |
| Short Break Minutes | 5 | The short pause after each focus session. |
| Long Break Minutes | 15 | The longer pause after completing all sessions of a cycle. |
| Session Limit per Cycle | 4 | Number of focus sessions before a long break. |
| Cycle Limit | 2 | Number of focus/break cycles in a full run. |
| Session-Limit Reached Message | `The end` | Text shown in the period title when everything is finished. |
| Fast Mode | Off | 60× speed multiplier, for testing only. |
| Timer / Session / Title period Text Source | `PomodoroTimer`, `PomodoroSession`, `PomodoroTitlePeriod` | Names of the OBS text sources to update. |
| Alert Sound / Victory Fanfare Sound Source | `AlertSound`, `VictoryFanfare` | Names of the OBS media sources to play. |

---

## A typical run

With the default settings (25 min focus, 5 min short break, 15 min long break, 4 sessions per cycle, 2 cycles):

```
Focus 25' → Break 5' → Focus 25' → Break 5'
→ Focus 25' → Break 5' → Focus 25' → Long break 15'
→ (cycle 2 repeats the same pattern) → "The end" 🎉
```

- The session counter shows `POMO 1/8` … `POMO 8/8` as you go.
- A short alert sound plays every time the period changes.
- When the last session finishes, the timer stops, shows your end message, and plays the victory fanfare.
- Press **Reset Timer** to start over.

Need to stay a bit longer? Click **Add 1 additional session** — the total (e.g. `POMO x/9`) grows and the run ends one session later.

---

