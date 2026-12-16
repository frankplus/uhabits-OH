// Entity "WidgetCard" from the AppSpec (persistence: memory). Generated shape; the data work item may extend it,
// keeping WidgetCardData, toJSON and fromJSON in step with the fields.

/** WidgetCard as plain data: what goes to storage and comes back from it. */
export interface WidgetCardData {
  formId: string;
  card: string;
  habitId: number;
  dimension: string;
}

@ObservedV2
export class WidgetCard {
  @Trace formId: string = '';
  @Trace card: string = 'checkmark';
  @Trace habitId: number = 0;
  @Trace dimension: string = '2*2';

  /**
   * JSON.stringify calls this, for one entity or a list of them. Without it the fields are written under internal
   * names (__ob_<field>) and nothing reads back.
   */
  toJSON(): WidgetCardData {
    return {
      formId: this.formId,
      card: this.card,
      habitId: this.habitId,
      dimension: this.dimension,
    };
  }

  /** An entity from data read back: (JSON.parse(raw) as WidgetCardData[]).map((d: WidgetCardData) => WidgetCard.fromJSON(d)). A field the data lacks keeps its initial value. */
  static fromJSON(d: WidgetCardData): WidgetCard {
    const item = new WidgetCard();
    if (d.formId !== undefined) {
      item.formId = d.formId;
    }
    if (d.card !== undefined) {
      item.card = d.card;
    }
    if (d.habitId !== undefined) {
      item.habitId = d.habitId;
    }
    if (d.dimension !== undefined) {
      item.dimension = d.dimension;
    }
    return item;
  }
}
