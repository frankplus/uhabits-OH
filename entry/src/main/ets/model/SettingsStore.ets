// The data layer's contract, from the AppSpec: The preferences layer: every setting the list, the form and the Settings screen read, kept in @ohos.data.preferences so it survives a relaunch.
// Written by the factory's data work item. The screens are written against these signatures.
import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Settings } from './Settings';

const TAG = 'SettingsStore';
const PREFS_NAME = 'loop_settings';

export class SettingsStore {
  private static instance: SettingsStore | null = null;
  private prefs: preferences.Preferences | null = null;

  static getInstance(): SettingsStore {
    if (SettingsStore.instance === null) {
      SettingsStore.instance = new SettingsStore();
    }
    return SettingsStore.instance;
  }

  /** Opens the preferences file. Awaited once by the entry ability; a second call does nothing. */
  async init(context: common.Context): Promise<void> {
    if (this.prefs !== null) {
      return;
    }
    try {
      this.prefs = preferences.getPreferencesSync(context, { name: PREFS_NAME });
    } catch (err) {
      hilog.error(0x0001, TAG, 'init failed: %{public}s', JSON.stringify(err));
      this.prefs = null;
      throw err as Error;
    }
  }

  private requirePrefs(): preferences.Preferences {
    if (this.prefs === null) {
      throw new Error('SettingsStore.init must complete before use');
    }
    return this.prefs;
  }

  /** Read every preference and fill in the defaults for keys never written. */
  async get(): Promise<Settings> {
    try {
      const p = this.requirePrefs();
      const settings = new Settings();
      settings.shortToggle = p.getSync('shortToggle', false) as boolean;
      settings.skipEnabled = p.getSync('skipEnabled', false) as boolean;
      settings.unknownEnabled = p.getSync('unknownEnabled', false) as boolean;
      settings.reverseOrder = p.getSync('reverseOrder', false) as boolean;
      settings.firstWeekday = p.getSync('firstWeekday', 0) as number;
      settings.midnightDelayHours = p.getSync('midnightDelayHours', 0) as number;
      settings.pureBlack = p.getSync('pureBlack', false) as boolean;
      settings.theme = p.getSync('theme', 'light') as string;
      settings.disableAnimation = p.getSync('disableAnimation', false) as boolean;
      settings.showArchived = p.getSync('showArchived', false) as boolean;
      settings.showCompleted = p.getSync('showCompleted', true) as boolean;
      settings.sortOrder = p.getSync('sortOrder', 'manual') as string;
      settings.sortAscending = p.getSync('sortAscending', true) as boolean;
      settings.scoreInterval = p.getSync('scoreInterval', 1) as number;
      settings.historyBoolInterval = p.getSync('historyBoolInterval', 1) as number;
      settings.historyNumInterval = p.getSync('historyNumInterval', 0) as number;
      settings.introSeen = p.getSync('introSeen', false) as boolean;
      return settings;
    } catch (err) {
      hilog.error(0x0001, TAG, 'get failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  /** Write every field and flush. */
  async save(settings: Settings): Promise<void> {
    try {
      const p = this.requirePrefs();
      p.putSync('shortToggle', settings.shortToggle);
      p.putSync('skipEnabled', settings.skipEnabled);
      p.putSync('unknownEnabled', settings.unknownEnabled);
      p.putSync('reverseOrder', settings.reverseOrder);
      p.putSync('firstWeekday', settings.firstWeekday);
      p.putSync('midnightDelayHours', settings.midnightDelayHours);
      p.putSync('pureBlack', settings.pureBlack);
      p.putSync('theme', settings.theme);
      p.putSync('disableAnimation', settings.disableAnimation);
      p.putSync('showArchived', settings.showArchived);
      p.putSync('showCompleted', settings.showCompleted);
      p.putSync('sortOrder', settings.sortOrder);
      p.putSync('sortAscending', settings.sortAscending);
      p.putSync('scoreInterval', settings.scoreInterval);
      p.putSync('historyBoolInterval', settings.historyBoolInterval);
      p.putSync('historyNumInterval', settings.historyNumInterval);
      p.putSync('introSeen', settings.introSeen);
      await p.flush();
    } catch (err) {
      hilog.error(0x0001, TAG, 'save failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  /** Write only the list order and its direction. */
  async setSortOrder(order: string, ascending: boolean): Promise<void> {
    try {
      const p = this.requirePrefs();
      p.putSync('sortOrder', order);
      p.putSync('sortAscending', ascending);
      await p.flush();
    } catch (err) {
      hilog.error(0x0001, TAG, 'setSortOrder failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  /** Write the score chart's interval (0 day, 1 week, 2 month, 3 quarter, 4 year). */
  async setScoreInterval(index: number): Promise<void> {
    try {
      const p = this.requirePrefs();
      p.putSync('scoreInterval', index);
      await p.flush();
    } catch (err) {
      hilog.error(0x0001, TAG, 'setScoreInterval failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  /** Write the history chart's interval: historyBoolInterval for yes/no, historyNumInterval for measurable. */
  async setHistoryInterval(habitType: number, index: number): Promise<void> {
    try {
      const p = this.requirePrefs();
      if (habitType === 1) {
        p.putSync('historyNumInterval', index);
      } else {
        p.putSync('historyBoolInterval', index);
      }
      await p.flush();
    } catch (err) {
      hilog.error(0x0001, TAG, 'setHistoryInterval failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  /**
   * Whether the first-run intro has been seen. Read synchronously before the home page's first build, so a
   * relaunch after the intro never flashes slide 1.
   */
  getIntroSeen(): boolean {
    try {
      return this.requirePrefs().getSync('introSeen', false) as boolean;
    } catch (err) {
      hilog.error(0x0001, TAG, 'getIntroSeen failed: %{public}s', JSON.stringify(err));
      return false;
    }
  }

  /** Remember that the intro is done, so it is shown only once. */
  async setIntroSeen(seen: boolean): Promise<void> {
    try {
      const p = this.requirePrefs();
      p.putSync('introSeen', seen);
      await p.flush();
    } catch (err) {
      hilog.error(0x0001, TAG, 'setIntroSeen failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }
}
