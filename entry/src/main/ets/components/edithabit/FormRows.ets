// Parts of the EditHabit form: a labelled row that opens a picker, and the habit colour row.
import { AppColors, Radius, Size, Space, Type } from '../../theme/Theme';
import { Icons, TextButton } from '../../kit/Kit';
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
    Row({ space: Space.s }) {
      Text(this.label)
        .fontSize(Type.body)
        .fontColor(AppColors.textPrimary)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Text(this.value)
        .id(this.valueId)
        .fontSize(Type.body)
        .fontColor(AppColors.textSecondary)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
        .textAlign(TextAlign.End)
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
    .constraintSize({ minHeight: Size.row })
    .padding({ left: Space.l, right: Space.l, top: Space.s, bottom: Space.s })
    .backgroundColor(AppColors.field)
    .borderRadius(Radius.m)
    .onClick(() => {
      this.onTap();
    })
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
        Circle()
          .width(Size.icon + Space.s)
          .height(Size.icon + Space.s)
          .fill(paletteColor(this.selected))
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
    if (days === 1) {
      return $r('app.string.weekday_monday');
    }
    if (days === 2) {
      return $r('app.string.weekday_tuesday');
    }
    if (days === 4) {
      return $r('app.string.weekday_wednesday');
    }
    if (days === 8) {
      return $r('app.string.weekday_thursday');
    }
    if (days === 16) {
      return $r('app.string.weekday_friday');
    }
    if (days === 32) {
      return $r('app.string.weekday_saturday');
    }
    if (days === 64) {
      return $r('app.string.weekday_sunday');
    }
    let count = 0;
    for (let bit = 0; bit < 7; bit++) {
      if ((days & (1 << bit)) !== 0) {
        count++;
      }
    }
    if (count === 0) {
      return $r('app.string.reminder_off');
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
