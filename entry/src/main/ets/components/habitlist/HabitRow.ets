import { AppColors, Size, Space, Type } from '../../theme/Theme';
import { Habit } from '../../model/Habit';
import { Entry } from '../../model/Entry';
import { computedEntries, entryNotesAt, entryValueAt, scoreToday, SKIP, UNKNOWN, YES_AUTO, YES_MANUAL } from '../../common/HabitMath';
import { dateOf, shortWeekday } from '../../common/DateUtils';
import { formatNumber, paletteColor } from '../../common/Palette';

@ComponentV2
export struct DayHeader {
  @Param days: number[] = [];

  build() {
    Row() {
      Blank().layoutWeight(1)
      ForEach(this.days, (day: number, index: number) => {
        Column({ space: Space.xs }) {
          Text(shortWeekday(day))
            .fontSize(Type.secondary)
            .fontColor(AppColors.textSecondary)
          Text(`${dateOf(day)}`)
            .fontSize(Type.secondary)
            .fontColor(AppColors.textSecondary)
        }
        .width(Size.button)
        .height(Size.button)
        .justifyContent(FlexAlign.Center)
        .id(`day_header_${index}`)
      }, (day: number, index: number) => `${index}_${day}`)
    }
    .width('100%')
    .height(Size.button)
    .padding({ left: Space.xs, right: Space.xs })
    .backgroundColor($r('app.color.HabitList_header'))
    .id('day_header')
  }
}

@ComponentV2
export struct HabitRow {
  @Param habit: Habit = new Habit();
  @Param entries: Entry[] = [];
  @Param days: number[] = [];
  @Param index: number = 0;
  @Param selected: boolean = false;
  @Event onOpen: () => void = () => {};
  @Event onSelect: () => void = () => {};
  @Event onEditBoolean: (day: number) => void = () => {};
  @Event onToggleBoolean: (day: number) => void = () => {};
  @Event onEditNumber: (day: number) => void = () => {};

  private computed(): Entry[] {
    return computedEntries(this.habit, this.entries);
  }

  private mark(value: number): string {
    if (value === YES_MANUAL || value === YES_AUTO) {
      return '✓';
    }
    if (value === SKIP) {
      return '→';
    }
    return '×';
  }

  private numericValue(day: number): string {
    const value = entryValueAt(this.entries, day);
    return formatNumber(value === UNKNOWN ? 0 : value / 1000.0);
  }

  private numericColor(day: number): Resource {
    const value = entryValueAt(this.entries, day);
    return value === UNKNOWN ? AppColors.textTertiary : paletteColor(this.habit.color);
  }

  build() {
    Row() {
      Progress({ value: scoreToday(this.habit, this.entries) * 100, total: 100, type: ProgressType.Ring })
        .width(26)
        .height(26)
        .color(paletteColor(this.habit.color))
        .backgroundColor(AppColors.field)
        .style({ strokeWidth: 3 })
        .margin({ left: Space.m, right: Space.s })
        .id(`habit_score_${this.index}`)
      Text(this.habit.name)
        .fontSize(Type.subtitle)
        .fontColor(paletteColor(this.habit.color))
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
        .id(`habit_name_${this.index}`)
        .onClick(() => this.onOpen())
      ForEach(this.days, (day: number, dayIndex: number) => {
        if (this.habit.type === 0) {
          Stack({ alignContent: Alignment.BottomEnd }) {
            Button(this.mark(entryValueAt(this.computed(), day)))
              .fontSize(Type.subtitle)
              .fontColor(entryValueAt(this.computed(), day) === UNKNOWN ||
                entryValueAt(this.computed(), day) === 0 ? $r('app.color.HabitList_muted_mark') :
                paletteColor(this.habit.color))
              .backgroundColor(Color.Transparent)
              .padding(0)
              .width(Size.button)
              .height(Size.button)
              .id(`habit_check_${this.index}_${dayIndex}`)
              .onClick(() => this.onEditBoolean(day))
              .gesture(LongPressGesture().onAction(() => this.onToggleBoolean(day)))
            if (entryNotesAt(this.computed(), day).length > 0) {
              Text('•')
                .fontSize(Type.body)
                .fontColor(paletteColor(this.habit.color))
                .padding(Space.xs)
                .id(`entry_note_${this.index}_${dayIndex}`)
            }
          }
          .width(Size.button)
          .height(Size.button)
        } else {
          Button() {
            Column({ space: 0 }) {
              Text(this.numericValue(day))
                .fontSize(Type.subtitle)
                .fontColor(this.numericColor(day))
                .id(`habit_value_${this.index}_${dayIndex}`)
              Text(this.habit.unit)
                .fontSize(Type.secondary)
                .fontColor(this.numericColor(day))
                .maxLines(1)
                .constraintSize({ minHeight: 16 })
                .id(`habit_unit_${this.index}_${dayIndex}`)
            }
          }
          .backgroundColor(Color.Transparent)
          .padding(0)
          .width(Size.button)
          .height(Size.button)
          .onClick(() => this.onEditNumber(day))
        }
      }, (day: number, dayIndex: number) => `${dayIndex}_${day}_${entryValueAt(this.entries, day)}_${entryNotesAt(this.entries, day)}`)
    }
    .width('100%')
    .height(Size.row)
    .padding({ left: Space.xs, right: Space.xs })
    .backgroundColor(this.selected ? AppColors.brandSoft : AppColors.surface)
    .margin({ bottom: Space.xs })
    .id(`habit_row_${this.index}`)
    .onClick(() => this.onOpen())
    // parallelGesture, not gesture: the day marks sit under the middle of the row and bind their own
    // long press (the toggle), and a child's gesture beats the parent's in the arena, so a plain
    // .gesture here never fires on the part of the row a user points at. In parallel both are
    // recognised: the day toggles and the habit is selected, as a long press on the row should.
    .parallelGesture(LongPressGesture().onAction(() => this.onSelect()))
  }
}
