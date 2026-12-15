// Entity "Habit" from the AppSpec (persistence: rdb). Generated shape; the data work item may extend it,
// keeping HabitData, toJSON and fromJSON in step with the fields.

/** Habit as plain data: what goes to storage and comes back from it. */
export interface HabitData {
  id: number;
  uuid: string;
  name: string;
  question: string;
  description: string;
  type: number;
  color: number;
  freqNum: number;
  freqDen: number;
  targetValue: number;
  targetType: number;
  unit: string;
  reminderHour: number;
  reminderMinute: number;
  reminderDays: number;
  archived: boolean;
  position: number;
}

@ObservedV2
export class Habit {
  @Trace id: number = 0;
  @Trace uuid: string = '';
  @Trace name: string = '';
  @Trace question: string = '';
  @Trace description: string = '';
  @Trace type: number = 0;
  @Trace color: number = 11;
  @Trace freqNum: number = 1;
  @Trace freqDen: number = 1;
  @Trace targetValue: number = 0;
  @Trace targetType: number = 0;
  @Trace unit: string = '';
  @Trace reminderHour: number = -1;
  @Trace reminderMinute: number = -1;
  @Trace reminderDays: number = 127;
  @Trace archived: boolean = false;
  @Trace position: number = 0;

  /**
   * JSON.stringify calls this, for one entity or a list of them. Without it the fields are written under internal
   * names (__ob_<field>) and nothing reads back.
   */
  toJSON(): HabitData {
    return {
      id: this.id,
      uuid: this.uuid,
      name: this.name,
      question: this.question,
      description: this.description,
      type: this.type,
      color: this.color,
      freqNum: this.freqNum,
      freqDen: this.freqDen,
      targetValue: this.targetValue,
      targetType: this.targetType,
      unit: this.unit,
      reminderHour: this.reminderHour,
      reminderMinute: this.reminderMinute,
      reminderDays: this.reminderDays,
      archived: this.archived,
      position: this.position,
    };
  }

  /** An entity from data read back: (JSON.parse(raw) as HabitData[]).map((d: HabitData) => Habit.fromJSON(d)). A field the data lacks keeps its initial value. */
  static fromJSON(d: HabitData): Habit {
    const item = new Habit();
    if (d.id !== undefined) {
      item.id = d.id;
    }
    if (d.uuid !== undefined) {
      item.uuid = d.uuid;
    }
    if (d.name !== undefined) {
      item.name = d.name;
    }
    if (d.question !== undefined) {
      item.question = d.question;
    }
    if (d.description !== undefined) {
      item.description = d.description;
    }
    if (d.type !== undefined) {
      item.type = d.type;
    }
    if (d.color !== undefined) {
      item.color = d.color;
    }
    if (d.freqNum !== undefined) {
      item.freqNum = d.freqNum;
    }
    if (d.freqDen !== undefined) {
      item.freqDen = d.freqDen;
    }
    if (d.targetValue !== undefined) {
      item.targetValue = d.targetValue;
    }
    if (d.targetType !== undefined) {
      item.targetType = d.targetType;
    }
    if (d.unit !== undefined) {
      item.unit = d.unit;
    }
    if (d.reminderHour !== undefined) {
      item.reminderHour = d.reminderHour;
    }
    if (d.reminderMinute !== undefined) {
      item.reminderMinute = d.reminderMinute;
    }
    if (d.reminderDays !== undefined) {
      item.reminderDays = d.reminderDays;
    }
    if (d.archived !== undefined) {
      item.archived = d.archived;
    }
    if (d.position !== undefined) {
      item.position = d.position;
    }
    return item;
  }
}
