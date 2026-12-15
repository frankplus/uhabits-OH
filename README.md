# Loop Habit Tracker for OpenHarmony

Native ArkTS/ArkUI port of [Loop Habit Tracker](https://github.com/iSoron/uhabits) **v2.3.2** (`7afc799cfb6959f8a9d892417d6427a262bfb13a`). The port preserves Loop's yes/no and measurable habits, daily notes and entry states, flexible schedules, habit-strength calculation, streaks, history and charts. Data is stored locally in an OpenHarmony relational database; no web runtime or remote service is used.

## Build and run

Requirements: OpenHarmony SDK, the HarmonyOS command-line tools, and [`oniro-app`](https://www.npmjs.com/package/@oniroproject/oniro-app).

```sh
oniro-app doctor
oniro-app sign --bootstrap   # only when signatures/ has not been generated
oniro-app build
oniro-app app apply
oniro-app app launch
```

To select a device explicitly, set `ONIRO_DEVICE_SERIAL` or pass the CLI's device option. The development verification device is `GS6EVCTU800927` (OpenHarmony API 26); the project itself compiles against API 23.

## Tests and port verification

```sh
oniro-app test
.factory/bin/factory verify --device GS6EVCTU800927
.factory/bin/factory verify --device GS6EVCTU800927 --full
```

The Hypium suites cover the original score vectors, entry-state transitions, computed schedules, streaks, and relational-store save/reload behavior. The factory specification and scope are in `.factory/`; the Android reference checkout is expected beside this project at `../uhabits-v2.3.2`.

## License

The original project and this derived port are distributed under **GNU GPL v3**. See `LICENSE.txt` and `NOTICE.md`. Original copyright notices remain with the corresponding Loop Habit Tracker authors.
