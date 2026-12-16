# Loop Habit Tracker for OpenHarmony

A port of [Loop Habit Tracker](https://github.com/iSoron/uhabits), Álinson S. Xavier's open-source Android app for creating and keeping good habits, to OpenHarmony and Oniro. It is written in ArkTS with ArkUI and runs on API 23. Habits and entries are kept on the device in an OpenHarmony relational database and settings in preferences; there is no web runtime, account or remote service.

| Android original | This port |
|---|---|
| <img src="screenshots/android-original.jpg" width="270" alt="A habit's detail screen in Loop on Android"> | <img src="screenshots/port.jpg" width="270" alt="The same screen in the port on an Oniro phone"> |

<img src="screenshots/habits.jpg" width="200" alt="The habit list"> <img src="screenshots/new-habit.jpg" width="200" alt="Choosing a yes/no or measurable habit"> <img src="screenshots/history.jpg" width="200" alt="History chart and calendar"> <img src="screenshots/measurable.jpg" width="200" alt="A measurable habit with its target card">

<img src="screenshots/intro.jpg" width="200" alt="First-run intro"> <img src="screenshots/settings-dark.jpg" width="200" alt="Settings in dark mode">

## What it does

The port follows Loop Habit Tracker 2.3.2 (commit `7afc799`):

- yes/no and measurable habits, with name, question, notes, colour, unit and an "at least" or "at most" target;
- flexible schedules: every day, every N days, N times per week or per month;
- the habit list with score rings and the last five days: check a day, skip it, mark it unknown or add a note; long-press a habit to select it, then edit, recolour, move, archive, unarchive or delete it;
- the original's habit-strength score, streaks and entry states, ported from its model and checked by unit tests against the original's score vectors;
- the detail screen: overview, score, history, calendar, best streaks, frequency and target charts, with the chosen intervals remembered;
- filter and sort (manual, name, colour, score, status), the checkmark and calendar preferences, light and dark themes, pure black, confetti on a check;
- reminders at a chosen time and on chosen weekdays through the system's reminder agent, with snooze;
- CSV export, full backup and restore, and import from Loop, HabitBull, Rewire and Tickmate files; a bug report and database repair;
- the first-run intro, Help & FAQ, and the About page;
- home-screen cards for checkmark, score, streaks, history, frequency and target, picked from Settings → Widget cards;
- an automation entry point that other apps can call to check, uncheck or toggle a habit, and the original's hidden developer settings.

Every change to the data is tested across a re-created store. The unit tests (Hypium) cover the score, entry-state transitions, schedules, streaks, the relational store, CSV export, the importers, backups, the settings and the home-screen cards.

## What differs from the original

Left out because OpenHarmony has no counterpart, or it was out of the port's scope:

- the Google Play rating row: "Rate this app" on the About page opens the project website instead;
- sticky (unremovable) reminder notifications, which need system signing; reminders can always be dismissed;
- the Yes/No buttons on a reminder: under normal app signing a reminder offers Snooze and Close, and tapping it opens the app;
- the translations: the port is in English;
- the landscape and tablet layouts: the list always shows five days;
- Tasker and Locale: automation is a Want with `loop_action` and `habit_id` parameters that other OpenHarmony apps can send;
- sync: the developer settings keep the original's sync server and key fields, but nothing is synced.

Known rough edges:

- the app asks for the notification permission only from Settings → Customize notifications; until it is granted, a reminder is saved but does not ring;
- the system allows a regular app 30 scheduled reminders at a time;
- export and backup are handed to other apps with a plain send Want, as this SDK has no share sheet API, so what is offered depends on the apps installed;
- drag-and-drop reordering is replaced by move up and move down in the selection bar;
- the home-screen cards are covered by unit tests, but the factory's device checks did not place them on a launcher.

## Build and install

You need the OpenHarmony SDK (API 23), the OpenHarmony command-line tools, and the [`oniro-app`](https://www.npmjs.com/package/@oniroproject/oniro-app) CLI.

```sh
oniro-app build          # builds a signed HAP under entry/build/default/outputs/default/
oniro-app app install    # installs it on the connected device or emulator
oniro-app app launch
```

The repository carries no signing material. Before the first build, run `oniro-app sign --bootstrap` to generate development keys; it fills `signingConfigs` in `build-profile.json5` and writes the keys to `signatures/` (git-ignored). Keep that local change to `build-profile.json5` out of commits.

The unit tests are under `entry/src/ohosTest`; run them with `oniro-app test`.

## Releasing

Releases go to the [Oniro App Store](https://store.iparo.app) from GitHub Actions ([`.github/workflows/oniro-store.yml`](.github/workflows/oniro-store.yml)). The shared [`oniro-app-store-actions`](https://github.com/eclipse-oniro4openharmony/oniro-app-store-actions) workflow builds the HAP from the tagged commit, attaches it to a GitHub release and registers it with the store, which marks it *Built from source*. No secrets are stored in the repository.

1. Raise `versionCode` (and `versionName`) in `AppScope/app.json5`; the store accepts only a higher `versionCode` than the last published one.
2. Commit and push to `main`.
3. Tag and push: `git tag v1.0.1 && git push origin v1.0.1`.

CI signs with the SDK's development key. The first release creates the store listing, owned by the GitHub account that pushed the tag, which must have signed in to the store once. The bundle name is `com.oniro.factory.uhabits`.

## How it was made

The port was produced by an automated app factory: it reads the Android source and records the app on an emulator, writes a specification (`.factory/appspec.json`) and a scope (`.factory/scope.json`), and has coding agents implement it in the factory's port loop, one slice at a time: the habit list, detail screen and score; habit management, settings and reminders; export, backup, help and the intro; home-screen cards, automation and developer mode. Each slice was checked on a device against the original's recorded behaviour and screenshots before the next began, and the decisions made on the way are kept in `.factory/brief.md`. The commit history is the factory's own, one commit per slice or fix (see `git log`). No code was written by hand.

## Licence and credits

Loop Habit Tracker is by [Álinson S. Xavier](https://github.com/iSoron) and its [contributors](https://github.com/iSoron/uhabits/graphs/contributors), licensed under the GNU General Public License v3.0. This port is a derivative work under the same licence; see [LICENSE.txt](LICENSE.txt). The copyright notices of the third-party code and assets the original uses are in [NOTICE.md](NOTICE.md). The launcher icon and the intro artwork are the original's.
