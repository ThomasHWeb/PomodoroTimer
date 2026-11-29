# Minuteur Pomodoro pour OBS — Guide de l'utilisateur

Le Minuteur Pomodoro est un script pour **OBS Studio** qui enchaîne pour vous des sessions de concentration et des pauses, pendant que vous streamez ou enregistrez. Il affiche le compte à rebours, l'avancement de vos sessions et le nom de la période en cours directement dans les sources texte de votre scène, et il joue des sons au moment de changer de période.

Le rythme Pomodoro classique est : **25 minutes de concentration → pause courte de 5 minutes → on recommence, avec une pause longue de 15 minutes après plusieurs sessions.** Ce script suit ce rythme, mais chaque durée et chaque message sont réglables.

---

## Ce qui s'affiche à l'écran

Le script met à jour **cinq sources OBS** (texte ou média) — vous choisissez lesquelles par leur nom :

| Source | Ce qu'elle affiche | Exemple |
|---|---|---|
| Source texte du minuteur | Le compte à rebours | `24:59` |
| Source texte de session | La session en cours sur le total | `POMO 2/8` |
| Source texte du titre de période | Le nom de la période en cours | `Focus`, `Pause`, `The end` |
| Source média d'alerte | Un son joué à chaque transition (concentration ↔ pause) | 🔔 |
| Source média de fanfare | Un son joué quand toutes les sessions sont terminées | 🎉 |

Si un nom de source est vide ou n'existe pas dans votre scène, le script l'ignore simplement — vous ne créez que les sources qui vous intéressent.
> Créez une source Texte FreeType 2 dans OBS, donnez-lui le nom définie dans les réglages du script (par ex. `PomodoroTimer`).

---

## Installation

1. Enregistrez ce répertoire courant et son contenu sur votre ordinateur. Les fichiers `obs_pomodoro.lua` et `pomdoro.lua` doivent se trouver au même endroit.
2. Ouvrez OBS Studio et allez dans **Outils → Scripts**.
3. Cliquez sur le bouton **+** et sélectionnez le fichier `obs_pomodoro.lua`.
4. Dans les réglages du script, indiquez les noms de vos sources texte OBS (minuteur, compteur de sessions, titre de période) et de vos sources média (son d'alerte, fanfare).
5. Ajustez les durées à votre convenance (voir plus bas).

---

## Contrôles / Réglages
### Les boutons

Tous les contrôles du pomo se trouvent dans le panneau de réglages du script (**Outils → Scripts**) :

| Bouton | Ce qu'il fait |
|---|---|
| **Start Timer** | Démarre une nouvelle série depuis le début d'une session de concentration. |
| **Pause / Resume Timer** | Met le compte à rebours en pause, puis le reprend là où il s'était arrêté. |
| **Reset Timer** | Arrête tout et remet le compteur à zéro. |
| **Skip Session** | Termine immédiatement la période en cours et passe à la suivante. |
| **Add 1 minute to Timer** | S'octroye une minute supplémentaire sur le compte à rebours en cours. |
| **Add 1 additional session** | Prolonge la journée : une session de concentration de plus avant « The end ». |
| **Remove 1 additional session** | Retire cette session supplémentaire. |
| **Fast Mode (Testing)** | Fait avancer le temps 60× plus vite (1 seconde réelle = 1 minute du minuteur). Pratique pour tester. |

---

### Les réglages

| Réglage | Valeur par défaut | Signification |
|---|---|---|
| Focus Minutes | 25 | Durée d'une session de concentration. |
| Short Break Minutes | 5 | La pause courte après chaque session de concentration. |
| Long Break Minutes | 15 | La pause plus longue après toutes les sessions d'un cycle. |
| Session Limit per Cycle | 4 | Nombre de sessions de concentration avant une pause longue. |
| Cycle Limit | 2 | Nombre de cycles concentration/pause dans une série complète. |
| Session-Limit Reached Message | `The end` | Texte affiché dans le titre de période quand tout est terminé. |
| Fast Mode | Désactivé | Multiplicateur de vitesse 60×, pour les tests uniquement. |
| Sources texte (minuteur / session / titre de période) | `PomodoroTimer`, `PomodoroSession`, `PomodoroTitlePeriod` | Noms des sources texte OBS à mettre à jour. |
| Sources média (alerte / fanfare) | `AlertSound`, `VictoryFanfare` | Noms des sources média OBS à jouer. |

---

## Une série type

Avec les réglages par défaut (25 min de concentration, 5 min de pause courte, 15 min de pause longue, 4 sessions par cycle, 2 cycles) :

```
Focus 25' → Pause 5' → Focus 25' → Pause 5'
→ Focus 25' → Pause 5' → Focus 25' → Pause longue 15'
→ (le cycle 2 recommence pareil) → « The end » 🎉
```

- Le compteur de sessions affiche `POMO 1/8` … `POMO 8/8` au fil du temps.
- Un court son d'alerte retentit à chaque changement de période.
- Quand la dernière session se termine, le minuteur s'arrête, affiche votre message de fin et joue la fanfare.
- Appuyez sur **Reset Timer** pour repartir de zéro.

Besoin de prolonger un peu ? Cliquez sur **Add 1 additional session** — le total (par ex. `POMO x/9`) augmente et la série se termine une session plus tard.

---

