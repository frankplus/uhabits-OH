// Entity "Settings" from the AppSpec (persistence: preferences). Generated shape; the data work item may extend it,
// keeping SettingsData, toJSON and fromJSON in step with the fields.

/** Settings as plain data: what goes to storage and comes back from it. */
export interface SettingsData {
  shortToggle: boolean;
  skipEnabled: boolean;
  unknownEnabled: boolean;
  reverseOrder: boolean;
  firstWeekday: number;
  midnightDelayHours: number;
  pureBlack: boolean;
  theme: string;
  disableAnimation: boolean;
  showArchived: boolean;
  showCompleted: boolean;
  sortOrder: string;
  sortAscending: boolean;
  scoreInterval: number;
  historyBoolInterval: number;
  historyNumInterval: number;
  introSeen: boolean;
  developer: boolean;
  widgetOpacity: number;
  syncBaseUrl: string;
  syncKey: string;
  encryptionKey: string;
}

@ObservedV2
export class Settings {
  @Trace shortToggle: boolean = false;
  @Trace skipEnabled: boolean = false;
  @Trace unknownEnabled: boolean = false;
  @Trace reverseOrder: boolean = false;
  @Trace firstWeekday: number = 0;
  @Trace midnightDelayHours: number = 0;
  @Trace pureBlack: boolean = false;
  @Trace theme: string = 'light';
  @Trace disableAnimation: boolean = false;
  @Trace showArchived: boolean = false;
  @Trace showCompleted: boolean = true;
  @Trace sortOrder: string = 'manual';
  @Trace sortAscending: boolean = true;
  @Trace scoreInterval: number = 1;
  @Trace historyBoolInterval: number = 1;
  @Trace historyNumInterval: number = 0;
  @Trace introSeen: boolean = false;
  @Trace developer: boolean = false;
  @Trace widgetOpacity: number = 255;
  @Trace syncBaseUrl: string = 'https://sync.loophabits.org';
  @Trace syncKey: string = '';
  @Trace encryptionKey: string = '';

  /**
   * JSON.stringify calls this, for one entity or a list of them. Without it the fields are written under internal
   * names (__ob_<field>) and nothing reads back.
   */
  toJSON(): SettingsData {
    return {
      shortToggle: this.shortToggle,
      skipEnabled: this.skipEnabled,
      unknownEnabled: this.unknownEnabled,
      reverseOrder: this.reverseOrder,
      firstWeekday: this.firstWeekday,
      midnightDelayHours: this.midnightDelayHours,
      pureBlack: this.pureBlack,
      theme: this.theme,
      disableAnimation: this.disableAnimation,
      showArchived: this.showArchived,
      showCompleted: this.showCompleted,
      sortOrder: this.sortOrder,
      sortAscending: this.sortAscending,
      scoreInterval: this.scoreInterval,
      historyBoolInterval: this.historyBoolInterval,
      historyNumInterval: this.historyNumInterval,
      introSeen: this.introSeen,
      developer: this.developer,
      widgetOpacity: this.widgetOpacity,
      syncBaseUrl: this.syncBaseUrl,
      syncKey: this.syncKey,
      encryptionKey: this.encryptionKey,
    };
  }

  /** An entity from data read back: (JSON.parse(raw) as SettingsData[]).map((d: SettingsData) => Settings.fromJSON(d)). A field the data lacks keeps its initial value. */
  static fromJSON(d: SettingsData): Settings {
    const item = new Settings();
    if (d.shortToggle !== undefined) {
      item.shortToggle = d.shortToggle;
    }
    if (d.skipEnabled !== undefined) {
      item.skipEnabled = d.skipEnabled;
    }
    if (d.unknownEnabled !== undefined) {
      item.unknownEnabled = d.unknownEnabled;
    }
    if (d.reverseOrder !== undefined) {
      item.reverseOrder = d.reverseOrder;
    }
    if (d.firstWeekday !== undefined) {
      item.firstWeekday = d.firstWeekday;
    }
    if (d.midnightDelayHours !== undefined) {
      item.midnightDelayHours = d.midnightDelayHours;
    }
    if (d.pureBlack !== undefined) {
      item.pureBlack = d.pureBlack;
    }
    if (d.theme !== undefined) {
      item.theme = d.theme;
    }
    if (d.disableAnimation !== undefined) {
      item.disableAnimation = d.disableAnimation;
    }
    if (d.showArchived !== undefined) {
      item.showArchived = d.showArchived;
    }
    if (d.showCompleted !== undefined) {
      item.showCompleted = d.showCompleted;
    }
    if (d.sortOrder !== undefined) {
      item.sortOrder = d.sortOrder;
    }
    if (d.sortAscending !== undefined) {
      item.sortAscending = d.sortAscending;
    }
    if (d.scoreInterval !== undefined) {
      item.scoreInterval = d.scoreInterval;
    }
    if (d.historyBoolInterval !== undefined) {
      item.historyBoolInterval = d.historyBoolInterval;
    }
    if (d.historyNumInterval !== undefined) {
      item.historyNumInterval = d.historyNumInterval;
    }
    if (d.introSeen !== undefined) {
      item.introSeen = d.introSeen;
    }
    if (d.developer !== undefined) {
      item.developer = d.developer;
    }
    if (d.widgetOpacity !== undefined) {
      item.widgetOpacity = d.widgetOpacity;
    }
    if (d.syncBaseUrl !== undefined) {
      item.syncBaseUrl = d.syncBaseUrl;
    }
    if (d.syncKey !== undefined) {
      item.syncKey = d.syncKey;
    }
    if (d.encryptionKey !== undefined) {
      item.encryptionKey = d.encryptionKey;
    }
    return item;
  }
}
