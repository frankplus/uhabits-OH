// Entity "Entry" from the AppSpec (persistence: rdb). Generated shape; the data work item may extend it,
// keeping EntryData, toJSON and fromJSON in step with the fields.

/** Entry as plain data: what goes to storage and comes back from it. */
export interface EntryData {
  id: number;
  habitId: number;
  day: number;
  value: number;
  notes: string;
}

@ObservedV2
export class Entry {
  @Trace id: number = 0;
  @Trace habitId: number = 0;
  @Trace day: number = 0;
  @Trace value: number = -1;
  @Trace notes: string = '';

  /**
   * JSON.stringify calls this, for one entity or a list of them. Without it the fields are written under internal
   * names (__ob_<field>) and nothing reads back.
   */
  toJSON(): EntryData {
    return {
      id: this.id,
      habitId: this.habitId,
      day: this.day,
      value: this.value,
      notes: this.notes,
    };
  }

  /** An entity from data read back: (JSON.parse(raw) as EntryData[]).map((d: EntryData) => Entry.fromJSON(d)). A field the data lacks keeps its initial value. */
  static fromJSON(d: EntryData): Entry {
    const item = new Entry();
    if (d.id !== undefined) {
      item.id = d.id;
    }
    if (d.habitId !== undefined) {
      item.habitId = d.habitId;
    }
    if (d.day !== undefined) {
      item.day = d.day;
    }
    if (d.value !== undefined) {
      item.value = d.value;
    }
    if (d.notes !== undefined) {
      item.notes = d.notes;
    }
    return item;
  }
}
