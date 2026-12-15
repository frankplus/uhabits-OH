// The pickers EditHabit opens over the page: the colour palette, the schedule and the reminder's weekdays.
import { AppColors, Radius, Size, Space, Type } from '../../theme/Theme';
import { ChoiceRow, TextField } from '../../kit/Kit';
import { paletteColor } from '../../common/Palette';

/** Loop's twenty palette colours as swatches; the chosen one carries a ring. A tap picks it and closes the dialog. */
@ComponentV2
export struct ColorPickerGrid {
  @Param selected: number = 11;
  @Event onPick: (index: number) => void = (index: number) => {
  };

  private swatches(): number[] {
    const list: number[] = [];
    for (let index = 0; index < 20; index++) {
      list.push(index);
    }
    return list;
  }

  build() {
    Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
      ForEach(this.swatches(), (index: number) => {
        Stack({ alignContent: Alignment.Center }) {
          Circle()
            .width(Size.icon + Space.s)
            .height(Size.icon + Space.s)
            .fill(paletteColor(index))
        }
        .width(Size.tap)
        .height(Size.tap)
        .margin({ right: Space.s, bottom: Space.s })
        .borderRadius(Radius.pill)
        .border({
          width: index === this.selected ? 2 : 0,
          color: AppColors.textPrimary,
          radius: Radius.pill
        })
        .id(`color_${index}`)
        .accessibilityText($r('app.string.color_swatch', index + 1))
        .onClick(() => {
          this.onPick(index);
        })
      }, (index: number) => `${index}`)
    }
    .width('100%')
  }
}

/**
 * The schedules Loop offers: a few common ones applied with one tap, and the original's arbitrary form — "N times in
 * M days" — whose number fields the page keeps and whose Save applies them.
 */
@ComponentV2
export struct FrequencyPicker {
  @Param num: number = 1;
  @Param den: number = 1;
  @Param customNum: string = '';
  @Param customDen: string = '';
  @Event onPick: (num: number, den: number) => void = (num: number, den: number) => {
  };
  @Event onCustomNum: (value: string) => void = (value: string) => {
  };
  @Event onCustomDen: (value: string) => void = (value: string) => {
  };

  build() {
    Column({ space: Space.s }) {
      ChoiceRow({
        title: $r('app.string.every_day'),
        selected: this.num === 1 && this.den === 1,
        eid: 'frequency_every_day',
        onTap: () => {
          this.onPick(1, 1);
        }
      })
      ChoiceRow({
        title: $r('app.string.every_two_days'),
        selected: this.num === 1 && this.den === 2,
        eid: 'frequency_2_days',
        onTap: () => {
          this.onPick(1, 2);
        }
      })
      ChoiceRow({
        title: $r('app.string.every_x_days', 3),
        selected: this.num === 1 && this.den === 3,
        eid: 'frequency_3_days',
        onTap: () => {
          this.onPick(1, 3);
        }
      })
      ChoiceRow({
        title: $r('app.string.three_times_week'),
        selected: this.num === 3 && this.den === 7,
        eid: 'frequency_3_week',
        onTap: () => {
          this.onPick(3, 7);
        }
      })
      ChoiceRow({
        title: $r('app.string.x_times_per_month', 10),
        selected: this.num === 10 && (this.den === 30 || this.den === 31),
        eid: 'frequency_10_month',
        onTap: () => {
          this.onPick(10, 30);
        }
      })
      Divider()
        .color(AppColors.divider)
      Row({ space: Space.s }) {
        Column() {
          TextField({
            text: this.customNum,
            placeholder: $r('app.string.frequency_example_num'),
            inputType: InputType.Number,
            eid: 'frequency_custom_num',
            onChange: (value: string) => {
              this.onCustomNum(value);
            }
          })
        }
        .width(Size.button + Space.l)
        Text($r('app.string.frequency_times_in'))
          .fontSize(Type.body)
          .fontColor(AppColors.textPrimary)
        Column() {
          TextField({
            text: this.customDen,
            placeholder: $r('app.string.frequency_example_den'),
            inputType: InputType.Number,
            eid: 'frequency_custom_den',
            onChange: (value: string) => {
              this.onCustomDen(value);
            }
          })
        }
        .width(Size.button + Space.l)
        Text($r('app.string.frequency_days'))
          .fontSize(Type.body)
          .fontColor(AppColors.textPrimary)
      }
      .id('frequency_custom')
      .width('100%')
      .alignItems(VerticalAlign.Center)
      .onClick(() => {
        this.getUIContext().getFocusController().requestFocus('frequency_custom_num');
      })
    }
    .width('100%')
  }
}

/**
 * The weekdays a reminder rings on. The row toggles its bit of the mask and hands the new mask to the page, so the
 * page's copy is what is saved.
 */
@ComponentV2
export struct WeekdayPicker {
  @Param days: number = 127;
  @Event onToggle: (days: number) => void = (days: number) => {
  };

  private isOn(bit: number): boolean {
    return (this.days & (1 << bit)) !== 0;
  }

  private toggle(bit: number): void {
    this.onToggle(this.days ^ (1 << bit));
  }

  build() {
    Column() {
      ChoiceRow({
        title: $r('app.string.weekday_monday'),
        selected: this.isOn(0),
        eid: 'weekday_monday',
        onTap: () => {
          this.toggle(0);
        }
      })
      ChoiceRow({
        title: $r('app.string.weekday_tuesday'),
        selected: this.isOn(1),
        eid: 'weekday_tuesday',
        onTap: () => {
          this.toggle(1);
        }
      })
      ChoiceRow({
        title: $r('app.string.weekday_wednesday'),
        selected: this.isOn(2),
        eid: 'weekday_wednesday',
        onTap: () => {
          this.toggle(2);
        }
      })
      ChoiceRow({
        title: $r('app.string.weekday_thursday'),
        selected: this.isOn(3),
        eid: 'weekday_thursday',
        onTap: () => {
          this.toggle(3);
        }
      })
      ChoiceRow({
        title: $r('app.string.weekday_friday'),
        selected: this.isOn(4),
        eid: 'weekday_friday',
        onTap: () => {
          this.toggle(4);
        }
      })
      ChoiceRow({
        title: $r('app.string.weekday_saturday'),
        selected: this.isOn(5),
        eid: 'weekday_saturday',
        onTap: () => {
          this.toggle(5);
        }
      })
      ChoiceRow({
        title: $r('app.string.weekday_sunday'),
        selected: this.isOn(6),
        eid: 'weekday_sunday',
        onTap: () => {
          this.toggle(6);
        }
      })
    }
    .width('100%')
  }
}