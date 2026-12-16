// Parts of the EditHabit form: a labelled row that opens a picker, and the habit colour row.
import { AppColors, Radius, Size, Space, Type } from '../../theme/Theme';
import { Icons, TextButton, TextField } from '../../kit/Kit';
import { paletteColor } from '../../common/Palette';

/**
 * A labelled row of the form that opens a picker. The value's own Text carries the spec's id, so a flow that
 * matches that id and reads its text finds both on the same node; a tap anywhere on the row opens the picker too.
 */
@ComponentV2
export struct PickerRow {
  @Param label: ResourceStr = '';
  @Param value: ResourceStr = '';
  @Param valueId: string = '';
  @Param rowId: string = '';
  @Event onTap: () => void = () => {
  };

  build() {
    Column({ space: Space.xs }) {
      Text(this.label)
        .fontSize(Type.caption)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppColors.textSecondary)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Row({ space: Space.s }) {
        Text(this.value)
          .id(this.valueId)
          .fontSize(Type.body)
          .fontColor(AppColors.textPrimary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
          .textAlign(TextAlign.Start)
          .constraintSize({ minHeight: Space.xxl })
          .onClick(() => {
            this.onTap();
          })
        SymbolGlyph(Icons.chevronDown)
          .fontSize(Size.icon - 4)
          .fontColor([AppColors.iconSecondary])
      }
      .id(this.rowId)
      .width('100%')
      .constraintSize({ minHeight: Size.tap })
      .padding({ left: Space.l, right: Space.l, top: Space.s, bottom: Space.s })
      .backgroundColor(AppColors.field)
      .borderRadius(Radius.m)
      .onClick(() => {
        this.onTap();
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}

/** The habit's colour beside the name: its label over a swatch box shaped like the form's fields. */
@ComponentV2
export struct ColorField {
  @Param selected: number = 11;
  @Event onTap: () => void = () => {
  };

  build() {
    Column({ space: Space.xs }) {
      Text($r('app.string.color'))
        .fontSize(Type.caption)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppColors.textSecondary)
        .maxLines(1)
      Stack({ alignContent: Alignment.Center }) {
        Row()
          .width(Size.icon + Space.s)
          .height(Size.icon + Space.s)
          .backgroundColor(paletteColor(this.selected))
          .borderRadius(Radius.s)
      }
      .width('100%')
      .height(Size.button)
      .backgroundColor(AppColors.field)
      .borderRadius(Radius.m)
    }
    .id('habit_color')
    .alignItems(HorizontalAlign.Start)
    .width(Size.button + Space.xl)
    .onClick(() => {
      this.onTap();
    })
  }
}
/**
 * The reminder: its time (Off until one is picked), the weekdays it rings on while it is on, and the action that
 * turns it off again. Taps leave the state to the page; the labels below are only what it shows.
 */
@ComponentV2
export struct ReminderFields {
  @Param hour: number = -1;
  @Param minute: number = -1;
  @Param days: number = 127;
  @Event onPickTime: () => void = () => {
  };
  @Event onPickDays: () => void = () => {
  };
  @Event onClear: () => void = () => {
  };

  private twoDigits(value: number): string {
    return value < 10 ? `0${value}` : `${value}`;
  }

  private timeLabel(): ResourceStr {
    if (this.hour < 0) {
      return $r('app.string.reminder_off');
    }
    return `${this.twoDigits(this.hour)}:${this.twoDigits(this.minute)}`;
  }

  /**
   * The weekdays as the original's WeekdayList.toFormattedString reads them: every day, the working week, the
   * weekend, and otherwise how many days a week it rings on.
   */
  private daysLabel(): ResourceStr {
    const days = this.days;
    if (days === 127) {
      return $r('app.string.any_day');
    }
    if (days === 31) {
      return $r('app.string.any_weekday');
    }
    if (days === 96) {
      return $r('app.string.weekends');
    }
    let count = 0;
    for (let bit = 0; bit < 7; bit++) {
      if ((days & (1 << bit)) !== 0) {
        count++;
      }
    }
    if (count === 0) {
      return $r('app.string.any_day');
    }
    return $r('app.string.reminder_days_count', count);
  }

  build() {
    Column({ space: Space.s }) {
      PickerRow({
        label: $r('app.string.reminder'),
        value: this.timeLabel(),
        valueId: 'habit_reminder',
        onTap: () => {
          this.onPickTime();
        }
      })
      if (this.hour >= 0) {
        PickerRow({
          label: $r('app.string.repeat'),
          value: this.daysLabel(),
          valueId: 'reminder_days',
          onTap: () => {
            this.onPickDays();
          }
        })
        TextButton({
          label: $r('app.string.remove_reminder'),
          eid: 'reminder_clear',
          onTap: () => {
            this.onClear();
          }
        })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}

/** The reminder time dialog's two number fields: the hour (0-23) and the minute (0-59), as the page keeps them. */
@ComponentV2
export struct ReminderTimeFields {
  @Param hourText: string = '';
  @Param minuteText: string = '';
  @Event onHour: (value: string) => void = (value: string) => {
  };
  @Event onMinute: (value: string) => void = (value: string) => {
  };

  build() {
    Column({ space: Space.m }) {
      TextField({
        label: $r('app.string.hour'),
        text: this.hourText,
        inputType: InputType.Number,
        eid: 'reminder_hour',
        onChange: (value: string) => {
          this.onHour(value);
        }
      })
      TextField({
        label: $r('app.string.minute'),
        text: this.minuteText,
        inputType: InputType.Number,
        eid: 'reminder_minute',
        onChange: (value: string) => {
          this.onMinute(value);
        }
      })
    }
    .width('100%')
  }
}
