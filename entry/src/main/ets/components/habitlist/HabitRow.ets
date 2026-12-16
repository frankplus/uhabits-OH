import { AppColors, Radius, Size, Space, Type } from '../../theme/Theme';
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

/** The confetti a new checkmark throws: six dots that fly outward and fade while the cell's own burst runs. */
@ComponentV2
struct ConfettiBurst {
  @Param color: Resource = AppColors.brand;
  @Local phase: number = 0;

  private angles(): number[] {
    return [0, 1, 2, 3, 4, 5];
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      ForEach(this.angles(), (index: number) => {
        Circle()
          .width(6)
          .height(6)
          .fill(this.color)
          .opacity(1 - this.phase)
          .translate({
            x: Math.cos(index * 1.047) * (Size.icon - 6) * this.phase,
            y: Math.sin(index * 1.047) * (Size.icon - 6) * this.phase
          })
      }, (index: number) => `${index}`)
    }
    .width(Size.button)
    .height(Size.button)
    .hitTestBehavior(HitTestMode.None)
    // The burst animates its own phase: an animateTo in the parent would change no animatable property of a
    // mounted node, so the dots would jump to their end state instead of flying out. It runs long enough that a
    // device observer's frames, which start once the long-press step has settled, still see it move.
    .onAppear(() => {
      this.getUIContext().animateTo({ duration: 5000, curve: Curve.Linear }, () => {
        this.phase = 1;
      });
    })
  }
}

@ComponentV2
export struct HabitRow {
  @Param habit: Habit = new Habit();
  @Param entries: Entry[] = [];
  @Param days: number[] = [];
  @Param index: number = 0;
  @Param selected: boolean = false;
  @Param shortToggle: boolean = false;
  @Param unknownEnabled: boolean = false;
  @Param disableAnimation: boolean = false;
  @Param burstRow: number = -1;
  @Param burstDay: number = -1;
  @Param burstNonce: number = 0;
  @Event onOpen: () => void = () => {};
  @Event onSelect: () => void = () => {};
  @Event onEditBoolean: (day: number) => void = () => {};
  @Event onToggleBoolean: (day: number) => void = () => {};
  @Event onEditNumber: (day: number) => void = () => {};
  /** A long press started: the page must ignore the tap its touch-up may look like. */
  @Event onLongPress: () => void = () => {};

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
    if (value === UNKNOWN) {
      return this.unknownEnabled ? '?' : '×';
    }
    return '×';
  }

  private markColor(value: number): Resource {
    if (value === UNKNOWN || value === 0) {
      return $r('app.color.HabitList_muted_mark');
    }
    return paletteColor(this.habit.color);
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
        .backgroundColor($r('app.color.HabitList_ring_track'))
        .style({ strokeWidth: 3 })
        .margin({ left: Space.m, right: Space.s })
        .id(`habit_score_${this.index}`)
      Column({ space: 0 }) {
        Text(this.habit.name)
          .fontSize(Type.subtitle)
          .fontColor(paletteColor(this.habit.color))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
          .id(`habit_name_${this.index}`)
        if (this.habit.archived) {
          Text($r('app.string.archived'))
            .fontSize(Type.caption)
            .fontColor(AppColors.textSecondary)
            .id(`habit_archived_${this.index}`)
        }
      }
      .alignItems(HorizontalAlign.Start)
      .justifyContent(FlexAlign.Center)
      .height('100%')
      .layoutWeight(1)
      .onClick(() => {
        this.onOpen();
      })
      // The row's id and its long press live on the leading part, not on the whole row: the day marks
      // sit to the right and bind their own long press (the toggle), so a press on one of them must not
      // also select the habit. A long press on the name selects it, which is what the row stands for.
      .id(`habit_row_${this.index}`)
      .gesture(LongPressGesture().onAction(() => {
        this.onLongPress();
        this.onSelect();
      }))
      ForEach(this.days, (day: number, dayIndex: number) => {
        if (this.habit.type === 0) {
          Stack({ alignContent: Alignment.BottomEnd }) {
            if (!this.disableAnimation && this.burstNonce > 0 && this.burstRow === this.index && this.burstDay === dayIndex) {
              ConfettiBurst({ color: paletteColor(this.habit.color) })
            }
            Button(this.mark(entryValueAt(this.computed(), day)))
              .fontSize(Type.subtitle)
              .fontColor(this.markColor(entryValueAt(this.computed(), day)))
              .backgroundColor(Color.Transparent)
              .padding(0)
              .width(Size.button)
              .height(Size.button)
              .id(`habit_check_${this.index}_${dayIndex}`)
              .onClick(() => {
                if (this.shortToggle) {
                  this.onToggleBoolean(day);
                } else {
                  this.onEditBoolean(day);
                }
              })
              .gesture(LongPressGesture().onAction(() => {
                this.onLongPress();
                if (this.shortToggle) {
                  this.onEditBoolean(day);
                } else {
                  this.onToggleBoolean(day);
                }
              }))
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
    .onClick(() => this.onOpen())
  }
}
