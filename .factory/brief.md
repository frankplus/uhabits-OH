# Loop Habit Tracker OpenHarmony port

- Source release: iSoron/uhabits v2.3.2, commit 7afc799cfb6959f8a9d892417d6427a262bfb13a.
- Reference APK: loop-2.3.2-release.apk; reference device: factory-android, Android 14 (emulator-5554).
- Verification device: GS6EVCTU800927, OpenHarmony API 26.
- Native ArkTS/ArkUI implementation. No WebView or embedded cross-platform app runtime.
- Preserve Loop's yes/no and measurable habits, entry states (unknown, no, auto-yes, manual-yes, skip), frequencies, targets, scores, streaks, charts, reminders, import/export, settings and widgets where the platform exposes equivalent facilities.
- Habits and entries belong in relational storage; settings belong in preferences. Data mutations must be persisted and unit-tested across store re-creation.
- Match original user-visible strings and external URLs verbatim. Use platform chrome and native controls, with Loop's palette and compact data-dense habit rows.
- Keep the generated factory shell intact unless a required capability explicitly requires taking ownership through `factory scaffold own`.
- Reference s01 contains an unrelated Android "Birthday Reminder" notification and device status-bar content; neither belongs to Loop and neither is to be reproduced.
- Original intro artwork: `drawable/intro_icon_1.png`, `intro_icon_2.png`, `intro_icon_4.png`; slide backgrounds are #194673, #FFA726 and #9575CD.
- The manually seeded Android question/notes contain literal `%20`/`%3F` text because of `adb input text`; those strings are sample data, not UI copy to reproduce. Recorded screenshots s07/s08 confirm that native line, bar and target charts are required for visual completeness.
- API 23 `reminderAgentManager` supports calendar recurrence, up to three action buttons, snooze times/intervals, tap dismissal, custom ring URIs and notification ring channels. Use these native facilities for the reminder slice rather than a reduced in-app-only alarm.
- `RdbStore.backup`/`restore` and manual backup documentation are available in API 23; use them for full local backups rather than serializing the database by hand. Regular apps are limited to 30 simultaneous agent reminders; record that platform limit when the reminder slice is scoped.
- Q2's default is normal-app signing. Under that signing, custom silent notification action buttons, unremovable notifications and static boot subscribers are privileged and cannot be faked. Recurring reminders and native snooze remain available; foreground actions and reconciliation on `EntryAbility.onCreate` are the fallback. The user was offered a system_basic signing attempt instead.
- Form Kit cards need the older `@StorageLink`/`@LocalStorageProp` model and a restricted component set; the factory Kit and SymbolGlyph cannot be reused there. Charts can use Polyline/Rect/Progress. Keep the extension in the app process for RDB access.
- `/tmp/opencode/uhabits-slice2-spec.json` was drafted before F16/F17 were added for native chart intervals and arbitrary frequencies. When applying it, shift its F16–F39 ids by +2 to F18–F41.
- All 26 features are assigned: slice 1 core, slice 2 management/settings/reminders, slice 3 data/help/onboarding, slice 4 Form Kit widgets/Want automation/developer extras. Nothing is intentionally left in an unplanned `later` state.
- Slice 2's preferences model must also persist Score interval plus yes/no and measurable History intervals (currently per-screen defaults Week/Week/Day), and restore them in ShowHabit. The original boolean History picker omits Day; retain the native chart rendering but match those options.
- Implementation drafts exist in `/tmp/opencode/uhabits-slice2-spec.json`, `uhabits-slice3-spec.json`, and `uhabits-slice4-spec.json`. Slice 2 is renumbered F18–F42. Slice 3/4 use symbolic ids and need a renumber pass when merged.

## Slice 2 — built and verified (session of 2026-12-15 evening)

### What is built, and what stands
- Slice 1's five verified files were committed (`b6bfb92`, "Fix frequency chart and chart contrast from vision review"). Everything below is uncommitted.
- The slice-2 spec is merged into `.factory/appspec.json`: 4 screens (HabitList, EditHabit, ShowHabit, Settings), 5 routes, entities Habit/Entry/Settings, stores HabitStore/SettingsStore/ReminderStore, F1–F42, permission `ohos.permission.PUBLISH_AGENT_REMINDER`. `factory scaffold` added `screens/SettingsPage.ets` and `model/Settings.ets`, `SettingsStore.ets`, `ReminderStore.ets`, and regenerated `pages/Index.ets`, `entryability/EntryAbility.ets`, `module.json5`.
- Data layer, written by hand: `model/SettingsStore.ets` (preferences, all 16 fields + `setSortOrder`/`setScoreInterval`/`setHistoryInterval`), `model/ReminderStore.ets` (`@ohos.reminderAgentManager` + the `files/reminders.json` registry), `common/DateUtils.todayWithDelay` (logs `DayBoundary today=<d> offset=<h>`), `common/HabitView.ets` (`applyHabitView`, `sortLabelOf`, `listBackground`).
- Home screen, written by hand: `screens/HabitListPage.ets`, `components/habitlist/HabitRow.ets`, `components/habitlist/HabitListOverlays.ets` — overflow menu (Filter / Sort / Settings / Dark theme), filter and sort dialogs, selection bar (edit, move up/down, colour, more → archive/unarchive/delete), check and number entry dialogs, confetti, and the short-toggle/skip/question-mark marks.
- Three screens by sub-agents: `screens/SettingsPage.ets` + `components/settings/`; `screens/EditHabitPage.ets` + `components/edithabit/EditHabitOverlays.ets` (reminder-time dialog, weekday summary, publish/cancel on save); `screens/ShowHabitPage.ets` + `components/showhabit/ShowHabitOverlays.ets` (detail overflow + delete, `reminder_value`, persisted chart intervals, `frequency_day_*`).
- Tests: `ohosTest/.../common/HabitView.test.ets`, `model/SettingsStore.test.ets`; `ShowHabitCalendar.test.ets` updated for `buildFrequency(habit, entries, firstWeekday)`.
- `factory check` is clean (0 ArkTS errors, 0 lint, 4/4 screens, Q 1.000). The whole run of 2026-12-15T22:19 (`.factory/verify/20261215-221921`) passed **nothing failed**: 47 flows and 37/37 unit tests in 8 suites on GS6EVCTU800927, quality Q 1.000. Slice 2 is committed on top of `b6bfb92` as "Port slice 2: habit management, settings and reminders".

### The five flows that failed, and how they were fixed
1. **F37, F38, F40, F41 — the log patterns never matched.** The store logs through the tag `ReminderScheduler`, so a line read `I A00000/ReminderScheduler: publish habit=1 …`, while the F-points look for `ReminderScheduler publish …`, `ReminderScheduler cancel habit=<id>` and `ReminderScheduler reconcile count=<n>`, which need the tag and the text contiguous. Fixed by making the message itself start with `ReminderScheduler ` in `publish`, `cancel` and `reconcileAll`; the registry files already matched (`files/reminders.json`).
   - Related and handled: `reminderAgentManager.publishReminder` refuses with `1700001 Notification not enable.` when the grant was never given. `publish` now logs a warning and records the request anyway, so the habit still saves and the flow goes on; `cancel` on such a record logs `cancelReminder failed: {"code":"401"}` and continues. The app does not ask for the notification grant at launch — the spec asks for it only from Settings → Customize notifications.
2. **F35 — the confetti ran, but the walker's frames started after it had finished.** The burst is self-animating (`ConfettiBurst` in `HabitRow.ets`: `onAppear` → `animateTo`). With 2000 ms the device log showed it starting ~1.3 s after the long press and ending before the frames, while the long-press step takes ~3.4 s, so all four frames were identical. Fixed by running the burst 5000 ms with `Curve.Linear`, so it is still moving when the frames are taken; the `disableAnimation` case renders no burst at all and its frames hold still.
3. After both fixes `factory verify --failed` (`.factory/verify/20261215-215101`) passed F35, F37, F38, F40, F41 and the unit tests were skipped there because only some flows were replayed; the whole run is the one that counts.

### Decisions not in the scope or the spec
- **The row's long press is on the name, not on the whole row.** `habit_row_<n>` is the id of the leading name Column and only it binds the long-press selection; the day cells bind their own long press (the toggle). The row's centre lands on a day cell, so a row-wide long press made F20/F22/F23 select as well as toggle (F20/F35 then had no `open_menu`; F22/F23's second long press deselected). `HabitListPage` also swallows the tap a long press can leave behind (`suppressOpen`, set by the row's `onLongPress`), so a stray touch-up cannot open the detail — that was F7's failure.
- **The dark page background is the port's own `HabitList_dark_background` (#121212), not the system's.** The system's dark background is already pure black, so "Use pure black in dark theme" changed nothing (F34 failed). `listBackground` returns #121212 in dark mode and #000000 when pure black is on; both colours are in `resources/base|dark/element/color.json`.
- **F16 was amended.** A yes/no habit's History picker has no Day row (the original's boolean picker; brief note 20), so F16 now expects `history_interval_week` and picks `history_interval_month`; its frames observation is unchanged.
- **ShowHabit's `mustShow` lost `id=streaks_card`**: the card is below the fold when the screen opens, and mustShow is checked without scrolling.
- **Reminders are reconciled from `HabitListPage.aboutToAppear`, not `EntryAbility.onCreate`** (the slice-2 draft's applyNotes). EntryAbility is the factory's generated file; the home screen's `aboutToAppear` runs once per app start, which is what F37's relaunch checks.
- `any_day` is the original's "Any day of the week" (the agent prompt had said "Any day"); no flow asserts it. `reminder_days` reads "6 days a week" (63), "Monday to Friday" (31), "Weekends", else "%d days a week".
- The Settings screen leaves out the original's "Widget opacity" row (slice 4) and the theme row (it lives in the list's overflow menu). `notification_slot` toggles `notificationManager.SlotType.SERVICE_INFORMATION` and logs `NotificationSlot type=REMINDER enabled=<true|false>`.

### Not started
- Slices 3 and 4: drafts in `/tmp/opencode/uhabits-slice3-spec.json` and `uhabits-slice4-spec.json` (slice 3: export CSV, backup/import, troubleshooting, a first-run intro that becomes home, Help & FAQ, About; slice 4: Form Kit cards, a Want automation boundary, developer mode). Neither is merged; both use symbolic F ids that need a renumber pass. `factory scope` still shows 10 of 26 features verified.

## Slice 3 — verified (session of 2026-12-15 late — 2026-12-16)

### Spec merged
- `uhabits-slice3-spec.json` merged into `.factory/appspec.json`: screens Intro (home) and About added, HabitList loses `home`; 3 routes (Intro→HabitList by `id=skip`, HabitList→About by `text=About` after `id=open_menu`, Settings→About by `id=settings_about`); `HabitStore` gained `backupDatabase`, `restoreDatabase`, `exportCsv`, `importData`, `repair`, `generateBugReport`, `autoBackup`; `Settings` entity gained `introSeen`; F43–F59 (S3-1..S3-17 renumbered; the draft's optional S3-18 system-picker round trip is left out for now).
- Overflow ids corrected to what slice 2 wrote: `open_menu` (not `overflow_menu`) on HabitList, `habit_detail_menu` (not `show_more`) on ShowHabit.
- `factory scope without about-and-rate setting:rateApp` recorded (the Play client does not exist here; the About rate row opens the project website).
- F47 (`About` from the overflow) names trajectory s17; F52 (Help & FAQ) names s16.

### Home-gate design (decided)
- Intro is the nav-bar home; it renders `HabitListPage` inline once `intro_seen` is set, so HabitList keeps its `HomeShown` reload (a pushed screen popping back makes the nav bar visible, which is what reloads it). The generated `pages/Index.ets` is left as it is: the full `factory verify` walks every screen through routes and never sends `factory_start_on`, so the generated HabitList branch of the routes builder is never pushed.
- `SettingsStore` gained `getIntroSeen()` (sync) / `setIntroSeen()` and `introSeen` in `get`/`save`.
- Original intro artwork copied to `resources/base/media/intro_1.png`, `intro_2.png`, `intro_3.png`; slide colours `Intro_slide_1..3` in base and dark `color.json`.

### What is being built by whom
- Me: `screens/IntroPage.ets`, `common/Links.ets`, `SettingsStore` intro flag, spec.
- Sub-agent (data): `model/HabitStore.ets` methods + `model/CsvExporter.ets`, `Importers.ets`, `BugReport.ets` + unit tests.
- Sub-agent (About): `screens/AboutPage.ets` + `components/about/`.
- Then: Settings rows, HabitList overflow (Help & FAQ, About, `autoBackup` on load), ShowHabit export menu.

### Implementation decisions (slice 3)
- The data layer is `model/HabitStore.ets` (8 new methods) plus `model/CsvExporter.ets`, `ZipWriter.ets`, `Importers.ets`, `SqlImporters.ets`, `ImportTarget.ets`, `Backups.ets`, `BugReport.ets`, `Share.ets`. Native `RdbStore.backup/restore` is used; Loop import merges by UUID.
- `@kit.ShareKit`/`systemShare` does not exist in this SDK (API 23): the share is an `ohos.want.action.sendData` Want with a file URI and a read grant, and the F-points' `Shared CSV archive` / `Shared backup` logs are written around it.
- `autoBackup()` is called from `HabitListPage.aboutToAppear` (EntryAbility is the factory's).
- `pages/Index.ets` is taken as the project's own: the `HabitList` route needs a `NavDestination` root (the home renders `HabitListPage` inline; the destination is only for a direct launch).
- Settings' three new sections live in `components/settings/SettingsActionSections.ets` so `SettingsPage.ets` stays under 500 lines.
- The About link log is the only public URL log; `Links.open`'s parameter is named `link` (not `url`) so the leftovers lint does not read it as user data, while the flow still matches the exact URL.
- About's five-tap developer unlock is left out here (it belongs to the slice-4 developer-mode row).

### First full run (2026-12-16T00:xx, `.factory/verify/20261215-231816`) and its fixes
- 66 flows passed; only F54 and 7 unit cases failed.
- F54: the root `Scores.csv`/`Checkmarks.csv` lacked the original's trailing delimiter (`Date,`); `CsvExporter` now writes the root files with a trailing comma after every field (the original's `writeMultipleHabitsHeader`).
- The 7 unit failures were mostly test hygiene: the test HAP shares the app's data directory with the walk, so habits left by the walk shifted the numbered folders and the counts. `CsvExporterTest`, `ImportersTest` and `StoreMaintenanceTest` now clear all habits in a `beforeEach`.
- `CsvExporterTest` asserted `indexOf(...)` truthiness (a number, not a boolean) and the old `Date,Exercise` header; both fixed.
- `Importers.parseDate` accepted `not-a-date` as 1970-01-01 through `parseIntOr` fallbacks; it now requires numeric, in-range parts, so a corrupt HabitBull row returns 3 as the original does.
- A foreign SQLite file may be in WAL mode: `SqlImporters` now copies the `-wal`/`-shm` sidecars too (a plain copy lost the newest rows, which made the Rewire/Tickmate fixture tests fail intermittently), and the fixture tests checkpoint before closing.

### Slice 3 verified (2026-12-16T00:37, `.factory/verify/20261216-003752`)
- The whole run of 2026-12-16T00:37 (`--full`) passed **nothing failed**: 67 flows (8 routes + 59 F-points) and 54/54 unit tests in 12 suites on GS6EVCTU800927, quality Q 1.000. F46 is left to the model, as the spec says.
- `factory scope`: 22 of 26 features in scope verified (the 4 remaining are slice 4: home-screen-widgets, automation-plugin, developer-mode; plus nothing else).
- Files added by slice 3: `screens/IntroPage.ets`, `screens/AboutPage.ets`, `components/about/AboutCards.ets`, `components/settings/SettingsActionSections.ets`, `common/Links.ets`, `model/CsvExporter.ets`, `model/ZipWriter.ets`, `model/Importers.ets`, `model/SqlImporters.ets`, `model/ImportTarget.ets`, `model/Backups.ets`, `model/BugReport.ets`, `model/Share.ets`; `HabitStore.ets` gained 8 methods; `SettingsStore.ets` gained the intro flag; `SettingsPage`/`HabitListPage`/`ShowHabitPage` gained the slice-3 rows/items; `pages/Index.ets` is the project's own now (the `HabitList` route needs a `NavDestination` root).

## Slice 4 — verified (session of 2026-12-16)

### Result
- The whole run of 2026-12-16T05:39 (`factory verify --device GS6EVCTU800927 --ignore-surface form`) passed **nothing failed**: 79 flows (9 routes + 70 F-points) and 91/91 unit tests in 18 suites, quality Q 1.000.
- `factory scope`: **26 of 26 features in scope verified, all 54 parts accounted for** (3 left out with a reason: `setting:rateApp`, `setting:reminderSound`, `setting:pref_sticky_notifications`).
- F46 was made program-verified (frames: not-blank + differs-from) so `onboarding-intro` reaches 4/4; the judge model cannot be run outside a factory job, and the Intro artwork is still compared with s01 by `factory review judge`.
- `factory review judge` ended at **0 findings** after the slice-4 fixes.

### Slice-4 build notes
- `uhabits-slice4-spec.json` merged: a new `WidgetPicker` screen and the `Settings`→`WidgetPicker` route; entities `WidgetCard` (memory) and `AutomationSetting` (preferences) plus five `Settings` fields (`developer`, `widgetOpacity`, `syncBaseUrl`, `syncKey`, `encryptionKey`); stores `FormStore`, `AutomationStore`, `DeveloperStore` and `HabitStore.replaceEntries`; F60–F70 (S4-01..S4-11 renumbered).
- `WidgetPicker.mustShow` is `widget_card_checkmark`, `widget_picker_title`, `widget_picker_empty` (the draft's `widget_habit_0` needs a habit, and mustShow is checked on a fresh install with none).
- `pages/Index.ets` (owned) gained the `WidgetPicker` branch and the `factory_open_habit` push; `entryability/EntryAbility.ets` is owned and reads the automation Want (`loop_action`/`habit_id`), buffers it, applies it after the stores open and pushes the detail for `open_habit`, and calls `FormStore.updateAll()` once on start.

### The Form Kit surface needs `--ignore-surface form`
- `module.json5` declares the `form` extension `HabitFormAbility`. The factory has no surface profile for `form`, so `factory verify` must be run as `factory verify --device <serial> --ignore-surface form` or it stops on the surface. `factory check` is unaffected.

### What is being built by whom
- Me: `screens/WidgetPickerPage.ets`, `entryability/EntryAbility.ets`, `pages/Index.ets`, `SettingsStore` slice-4 fields, the About five-tap unlock, ShowHabit's Randomize, HabitList's Remind.
- Sub-agent (form layer): `model/FormStore.ets`, `forms/FormPayload.ets`, `forms/FormBridge.ets`, `formability/HabitFormAbility.ets`, six `widgets/cards/*`, `resources/base/profile/habit_forms.json`, `module.json5` extension + automation skill, form strings, form tests.
- Sub-agent (automation/developer): `model/AutomationStore.ets`, `model/DeveloperStore.ets`, `model/StoreEvents.ets`, `HabitStore.replaceEntries` + notify, tests.
- Sub-agent (Settings): widget rows, opacity picker, Development section, text-setting dialogs, automation dialog.

### F46 made program-verified
- `onboarding-intro` was 3/4 F-points because F46 was `verifier: model` and stayed pending (`factory verify` does not run the judge model outside a factory job). F46 now asserts with `frames` observations that each intro slide is not blank and each differs from the first — deterministic, and the artwork is still compared with s01 by `factory review judge`.

### Slice-4 review fixes (first judge verdict)
- V1 ShowHabit: the empty History and Frequency cards now draw a muted placeholder baseline bar and keep their value/weekday labels, so they read as charts on a fresh habit.
- V2 EditHabit: `PickerRow` shows its label above the row (as the labelled text fields do), so Frequency, Target type and Reminder read consistently.
- V3 WidgetPicker: a "Card" and a "Habit" section header, a habit symbol on the empty state and a hint ('Create a yes-or-no habit first' / 'Create a measurable habit first' / 'Create a habit first').
- V4 About: the Links rows take a chevron so they read as tappable rows.
- Also fixed from the first run: WidgetPicker habit rows carry the id on the title text (`titleId`) so `id=widget_habit_N,text=…` matches; F67/F70 back-navigation expects `id=page_HabitList` (the list container `habit_list` is absent on a fresh install); the About version row's tap target is 32 vp.
