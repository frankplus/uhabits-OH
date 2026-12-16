// Entity "AutomationSetting" from the AppSpec (persistence: preferences). Generated shape; the data work item may extend it,
// keeping AutomationSettingData, toJSON and fromJSON in step with the fields.

/** AutomationSetting as plain data: what goes to storage and comes back from it. */
export interface AutomationSettingData {
  habitId: number;
  action: string;
}

@ObservedV2
export class AutomationSetting {
  @Trace habitId: number = 0;
  @Trace action: string = 'toggle';

  /**
   * JSON.stringify calls this, for one entity or a list of them. Without it the fields are written under internal
   * names (__ob_<field>) and nothing reads back.
   */
  toJSON(): AutomationSettingData {
    return {
      habitId: this.habitId,
      action: this.action,
    };
  }

  /** An entity from data read back: (JSON.parse(raw) as AutomationSettingData[]).map((d: AutomationSettingData) => AutomationSetting.fromJSON(d)). A field the data lacks keeps its initial value. */
  static fromJSON(d: AutomationSettingData): AutomationSetting {
    const item = new AutomationSetting();
    if (d.habitId !== undefined) {
      item.habitId = d.habitId;
    }
    if (d.action !== undefined) {
      item.action = d.action;
    }
    return item;
  }
}
