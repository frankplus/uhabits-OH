// The data layer's contract, from the AppSpec: The action boundary: the five actions the original exposed to automation apps, applied to today's entry, and the editor preset that authors them. It is also where a card tap lands, because a card posts the same loop_action parameters.
// Written by the factory's data work item. The screens are written against these signatures.
import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { fileIo } from '@kit.CoreFileKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AutomationSetting } from './AutomationSetting';
import { Entry } from './Entry';
import { Habit } from './Habit';
import { HabitStore } from './HabitStore';
import { SettingsStore } from './SettingsStore';
import { todayWithDelay } from '../common/DateUtils';
import { computedEntries, entryValueAt, nextToggleValue, NO, UNKNOWN, YES_MANUAL } from '../common/HabitMath';

const TAG = 'Automation';
const PREFS_NAME = 'loop_automation';
const FILE_NAME = 'automation.json';
const KEY_HABIT = 'habitId';
const KEY_ACTION = 'action';
const ACTION_CHECK = 'check';
const ACTION_UNCHECK = 'uncheck';
const ACTION_TOGGLE = 'toggle';
const ACTION_INCREMENT = 'increment';
const ACTION_DECREMENT = 'decrement';
const ACTION_TOGGLE_ENTRY = 'toggle_entry';
const ACTION_OPEN_HABIT = 'open_habit';
const STEP = 1000;

/** The want parameters another app (or a card tap) delivers as JSON: loop_action, habit_id or habit, and day. */
interface WantParameters {
  loop_action?: string;
  habit_id?: number | string;
  habit?: string;
  day?: number;
}

/** The preset file's shape, so files/automation.json reads back with the same plain field names. */
interface AutomationFile {
  habitId: number;
  action: string;
}

function isApplyAction(action: string): boolean {
  return action === ACTION_CHECK || action === ACTION_UNCHECK || action === ACTION_TOGGLE ||
    action === ACTION_INCREMENT || action === ACTION_DECREMENT;
}

export class AutomationStore {
  private static instance: AutomationStore | null = null;
  private prefs: preferences.Preferences | null = null;
  private context: common.Context | null = null;
  private loaded: boolean = false;

  static getInstance(): AutomationStore {
    if (AutomationStore.instance === null) {
      AutomationStore.instance = new AutomationStore();
    }
    return AutomationStore.instance;
  }

  /** Opens what the store keeps (a database, a preferences file) and loads it. Awaited once by the entry ability; a second call does nothing. */
  async init(context: common.Context): Promise<void> {
    if (this.loaded) {
      return;
    }
    this.context = context;
    try {
      this.prefs = preferences.getPreferencesSync(context, { name: PREFS_NAME });
      this.loaded = true;
    } catch (err) {
      hilog.error(0x0001, TAG, 'init failed: %{public}s', JSON.stringify(err));
      this.prefs = null;
      throw err as Error;
    }
  }

  private requirePrefs(): preferences.Preferences {
    if (this.prefs === null) {
      throw new Error('AutomationStore.init must complete before use');
    }
    return this.prefs;
  }

  private filePath(): string {
    if (this.context === null) {
      throw new Error('AutomationStore.init must complete before use');
    }
    return `${this.context.filesDir}/${FILE_NAME}`;
  }

  /** The preset mirror under files/automation.json, so the editor's choice survives even a preferences reset. */
  private readFile(): AutomationSetting | null {
    try {
      const path = this.filePath();
      if (!fileIo.accessSync(path)) {
        return null;
      }
      const raw = fileIo.readTextSync(path);
      if (raw.length === 0) {
        return null;
      }
      const data = JSON.parse(raw) as AutomationFile;
      const setting = new AutomationSetting();
      setting.habitId = typeof data.habitId === 'number' ? data.habitId : 0;
      setting.action = typeof data.action === 'string' && data.action.length > 0 ? data.action : 'toggle';
      return setting;
    } catch (err) {
      hilog.warn(0x0001, TAG, 'read preset file failed: %{public}s', JSON.stringify(err));
      return null;
    }
  }

  private writeFile(setting: AutomationSetting): void {
    const path = this.filePath();
    const data: AutomationFile = { habitId: setting.habitId, action: setting.action };
    try {
      const file = fileIo.openSync(path,
        fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
      fileIo.writeSync(file.fd, JSON.stringify(data));
      fileIo.closeSync(file);
    } catch (err) {
      hilog.error(0x0001, TAG, 'write preset file failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  /** The computed value for the day: for a measurable habit an unentered day counts as zero, as the widget's step does. */
  private computedValue(habit: Habit, entries: Entry[], day: number): number {
    const value = entryValueAt(computedEntries(habit, entries), day);
    return habit.type === 1 ? Math.max(0, value) : value;
  }

  /** Apply an action to a given day (today when the override is null). The one path both apply and the want use. */
  private async applyOn(action: string, habitId: number, dayOverride: number | null): Promise<number> {
    const habits = await HabitStore.getInstance().listHabits();
    const habit = habits.find((item: Habit) => item.id === habitId);
    if (habit === undefined || !isApplyAction(action)) {
      hilog.info(0x0001, TAG, 'Automation ignore action=%{public}s habit=%{public}d', action, habitId);
      return -1;
    }
    const settings = await SettingsStore.getInstance().get();
    const day = dayOverride === null ? todayWithDelay(settings.midnightDelayHours) : dayOverride;
    const entries = await HabitStore.getInstance().listEntries(habitId);
    const existing = entries.find((item: Entry) => item.day === day);
    const notes = existing === undefined ? '' : existing.notes;
    let value = YES_MANUAL;
    if (action === ACTION_CHECK) {
      value = YES_MANUAL;
    } else if (action === ACTION_UNCHECK) {
      value = NO;
    } else if (action === ACTION_TOGGLE) {
      const current = existing === undefined ? UNKNOWN : existing.value;
      value = nextToggleValue(current, settings.skipEnabled, settings.unknownEnabled);
    } else if (action === ACTION_INCREMENT) {
      value = this.computedValue(habit, entries, day) + STEP;
    } else {
      value = this.computedValue(habit, entries, day) - STEP;
    }
    await HabitStore.getInstance().setEntry(habitId, day, value, notes);
    hilog.info(0x0001, TAG, 'Automation want action=%{public}s habit=%{public}d day=%{public}d value=%{public}d',
      action, habitId, day, value);
    return value;
  }

  /** Apply one action to today (DateUtils.today() with the midnight offset): check writes YES_MANUAL, uncheck writes NO, toggle writes nextToggleValue of the current value with Settings.skipEnabled/unknownEnabled, increment adds 1000 to the computed value, decrement subtracts 1000; keep the day's existing note. Log `Automation want action=<a> habit=<id> day=<d> value=<new value>` and resolve with the stored value. An unknown action or an unknown habit changes nothing, logs `Automation ignore action=<a> habit=<id>` and resolves -1. */
  async apply(action: string, habitId: number): Promise<number> {
    try {
      return await this.applyOn(action, habitId, null);
    } catch (err) {
      hilog.error(0x0001, TAG, 'apply failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  /** The habit id a want names: habit_id as a number or a numeric string, otherwise habit as text. */
  private habitIdOf(parameters: WantParameters): number {
    const rawId = parameters.habit_id;
    if (typeof rawId === 'number' && Number.isFinite(rawId)) {
      return Math.trunc(rawId);
    }
    if (typeof rawId === 'string') {
      const parsed = Number.parseInt(rawId, 10);
      if (Number.isFinite(parsed)) {
        return parsed;
      }
    }
    if (typeof parameters.habit === 'string') {
      const parsed = Number.parseInt(parameters.habit, 10);
      if (Number.isFinite(parsed)) {
        return parsed;
      }
    }
    return 0;
  }

  /** Parse JSON.stringify(want.parameters) from another app or a card tap: read loop_action (check, uncheck, toggle, increment, decrement, toggle_entry, open_habit) and habit_id (number, or habit as text), then apply it through apply for today (toggle_entry uses the day parameter when present). open_habit only resolves the habit id and logs, so EntryAbility can push the detail page. A malformed JSON is ignored with `Automation ignore action= habit=0`. */
  async applyWant(parameters: string): Promise<number> {
    try {
      let parsed: WantParameters | null = null;
      try {
        parsed = JSON.parse(parameters) as WantParameters;
      } catch (err) {
        hilog.warn(0x0001, TAG, 'malformed want: %{public}s', JSON.stringify(err));
        parsed = null;
      }
      if (parsed === null) {
        hilog.info(0x0001, TAG, 'Automation ignore action= habit=0');
        return -1;
      }
      const action = typeof parsed.loop_action === 'string' ? parsed.loop_action : '';
      const habitId = this.habitIdOf(parsed);
      if (action.length === 0 || habitId <= 0) {
        hilog.info(0x0001, TAG, 'Automation ignore action=%{public}s habit=%{public}d', action, habitId > 0 ? habitId : 0);
        return -1;
      }
      if (action === ACTION_OPEN_HABIT) {
        hilog.info(0x0001, TAG, 'Automation open habit=%{public}d', habitId);
        return habitId;
      }
      if (action === ACTION_TOGGLE_ENTRY) {
        const day = typeof parsed.day === 'number' && Number.isFinite(parsed.day) ? Math.trunc(parsed.day) : null;
        return await this.applyOn(ACTION_TOGGLE, habitId, day);
      }
      return await this.applyOn(action, habitId, null);
    } catch (err) {
      hilog.error(0x0001, TAG, 'applyWant failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  /** Persist the editor's preset into AutomationSetting, rewrite files/automation.json and log `Automation save habit=<id> action=<a>`. Used by the automation dialog; the fire path never depends on it. */
  async save(habitId: number, action: string): Promise<void> {
    try {
      const p = this.requirePrefs();
      p.putSync(KEY_HABIT, habitId);
      p.putSync(KEY_ACTION, action);
      await p.flush();
      const setting = new AutomationSetting();
      setting.habitId = habitId;
      setting.action = action;
      this.writeFile(setting);
      hilog.info(0x0001, TAG, 'Automation save habit=%{public}d action=%{public}s', habitId, action);
    } catch (err) {
      hilog.error(0x0001, TAG, 'save failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  /** Read the saved preset, falling back to habit 0 and action toggle when nothing was saved; the automation dialog opens with these values selected. */
  async get(): Promise<AutomationSetting> {
    try {
      const p = this.requirePrefs();
      const action = p.getSync(KEY_ACTION, '') as string;
      const habitId = p.getSync(KEY_HABIT, -1) as number;
      if (action.length > 0 && habitId >= 0) {
        const setting = new AutomationSetting();
        setting.habitId = habitId;
        setting.action = action;
        return setting;
      }
      const fromFile = this.readFile();
      return fromFile === null ? new AutomationSetting() : fromFile;
    } catch (err) {
      hilog.error(0x0001, TAG, 'get failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }
}
