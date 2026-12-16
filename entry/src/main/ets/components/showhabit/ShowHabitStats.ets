// The lower cards of the habit-detail screen: the editable calendar grid, its notes, the best streaks and the frequency.
import { AppColors, Radius, Size, Space, Type } from '../../theme/Theme';
import { DataRow, TextButton } from '../../kit/Kit';
import { Habit } from '../../model/Habit';
import { paletteColor } from '../../common/Palette';
import { addDays, shortWeekday } from '../../common/DateUtils';
import {
  CalendarCell,
  CalendarData,
  CalendarNote,
  CalendarWeek,
  FrequencyRow,
  StreakRow
} from './ShowHabitCalendar';
import { ShowHabitCardHeader } from './ShowHabitCards';

/** The plot height of the frequency histogram, above its weekday axis. */
const FREQUENCY_PLOT_HEIGHT: number = Size.row + Space.xl;

/** The room a bar's count label takes on top of the plot: the bar never grows into it. */
const FREQUENCY_LABEL_HEIGHT: number = 16;
const FREQUENCY_LABEL_GAP: number = Space.xs;
/** The height a bar grows from the baseline; the count label sits right above its own bar. */
const FREQUENCY_BAR_PLOT_HEIGHT: number = FREQUENCY_PLOT_HEIGHT - FREQUENCY_LABEL_HEIGHT - FREQUENCY_LABEL_GAP;

/** The height of an empty weekday's muted placeholder bar: a low baseline, never zero. */
const FREQUENCY_PLACEHOLDER_BAR_HEIGHT: number = 6;

/**
 * The Calendar card: five weeks of day squares in the original's states (marked, automatic, skipped, unmarked and
 * unknown), a dot on the days that carry a note, the notes themselves, and the editor behind every square.
 */
@ComponentV2
export struct ShowHabitCalendarCard {
  @Param habit: Habit = new Habit();
  @Param calendar: CalendarData = new CalendarData();
  @Param notes: CalendarNote[] = [];
  @Event onEditDay: (day: number) => void = (day: number) => {
  };
  @Event onEditToday: () => void = () => {
  };

  private weekdays(): number[] {
    return [0, 1, 2, 3, 4, 5, 6];
  }

  private weekKey(week: CalendarWeek, weekIndex: number): string {
    const cells = week.cells.map((cell: CalendarCell) => `${cell.day}${cell.state}${cell.hasNote ? 1 : 0}`).join('|');
    return `${weekIndex}_${cells}`;
  }

  private cellColor(cell: CalendarCell): ResourceColor {
    if (cell.state === 'marked' || cell.state === 'auto') {
      return paletteColor(this.habit.color);
    }
    if (cell.state === 'skip' || cell.state === 'off') {
      return AppColors.field;
    }
    return Color.Transparent;
  }

  private cellBorder(cell: CalendarCell): ResourceColor {
    if (cell.state === 'skip') {
      return AppColors.textTertiary;
    }
    if (cell.state === 'unknown' || cell.state === 'off') {
      return AppColors.divider;
    }
    return Color.Transparent;
  }

  build() {
    Column() {
      ShowHabitCardHeader({ title: $r('app.string.showhabit_calendar'), color: paletteColor(this.habit.color) })
      Column() {
        Row() {
          ForEach(this.weekdays(), (index: number) => {
            Text(shortWeekday(addDays(this.calendar.weekStart, index)))
              .fontSize(Type.caption)
              .fontColor(AppColors.textSecondary)
              .layoutWeight(1)
              .textAlign(TextAlign.Center)
              .maxLines(1)
          }, (index: number) => `${index}`)
        }
        .width('100%')
        .padding({ bottom: Space.xs })
        ForEach(this.calendar.weeks, (week: CalendarWeek, weekIndex: number) => {
          Row() {
            ForEach(week.cells, (cell: CalendarCell, dayIndex: number) => {
              Button({ type: ButtonType.Normal }) {
                Stack({ alignContent: Alignment.BottomEnd }) {
                  Column()
                    .width(20)
                    .height(20)
                    .backgroundColor(this.cellColor(cell))
                    .border({ width: 1, color: this.cellBorder(cell), radius: Radius.m })
                    .opacity(cell.state === 'auto' ? 0.45 : 1)
                  if (cell.hasNote) {
                    Circle()
                      .width(4)
                      .height(4)
                      .fill(paletteColor(this.habit.color))
                      .margin({ right: 2, bottom: 2 })
                  }
                }
                .width(20)
                .height(20)
              }
              .layoutWeight(1)
              .height(32)
              .padding(0)
              .backgroundColor(Color.Transparent)
              .enabled(cell.day > 0)
              .id(`calendar_day_${weekIndex * 7 + dayIndex}`)
              .onClick(() => {
                if (cell.day > 0) {
                  this.onEditDay(cell.day);
                }
              })
            }, (cell: CalendarCell, dayIndex: number) => `${weekIndex}_${dayIndex}_${cell.day}_${cell.state}_${cell.hasNote}`)
          }
          .width('100%')
        }, (week: CalendarWeek, weekIndex: number) => this.weekKey(week, weekIndex))
      }
      .width('100%')
      .padding({ left: Space.s, right: Space.s })
      .id('calendar_grid')
      if (this.notes.length > 0) {
        ForEach(this.notes, (note: CalendarNote, index: number) => {
          DataRow({
            title: note.title,
            subtitle: note.note,
            subtitleId: note.noteId,
            eid: `calendar_note_${index}`,
            onTap: () => this.onEditDay(note.day)
          })
        }, (note: CalendarNote, index: number) => `${index}_${note.day}_${note.note}`)
      }
      Row() {
        TextButton({ label: $r('app.string.edit'), eid: 'edit_history', onTap: () => this.onEditToday() })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .padding({ top: Space.xs, bottom: Space.s })
    }
    .width('100%')
    .backgroundColor(AppColors.surface)
    .borderRadius(Radius.m)
    .id('history_card')
  }
}

/** The best streaks, each as a bar whose length follows its number of days. */
@ComponentV2
export struct ShowHabitStreaksCard {
  @Param habit: Habit = new Habit();
  @Param rows: StreakRow[] = [];

  build() {
    Column() {
      ShowHabitCardHeader({ title: $r('app.string.best_streaks'), color: paletteColor(this.habit.color) })
      if (this.rows.length === 0) {
        Text($r('app.string.showhabit_no_streaks'))
          .fontSize(Type.body)
          .fontColor(AppColors.textSecondary)
          .width('100%')
          .constraintSize({ minHeight: 24 })
          .padding({ left: Space.l, right: Space.l, bottom: Space.m })
      } else {
        ForEach(this.rows, (row: StreakRow) => {
          Row({ space: Space.s }) {
            Text(row.label)
              .fontSize(Type.secondary)
              .fontColor(AppColors.textSecondary)
              .maxLines(1)
              .constraintSize({ minHeight: 20 })
            Stack({ alignContent: Alignment.Start }) {
              Column()
                .width('100%')
                .height(8)
                .backgroundColor(AppColors.field)
                .borderRadius(Radius.m)
              Column()
                .width(`${Math.max(3, Math.round(row.ratio * 100))}%`)
                .height(8)
                .backgroundColor(paletteColor(this.habit.color))
                .borderRadius(Radius.m)
            }
            .layoutWeight(1)
            .height(8)
            Text($r('app.string.showhabit_streak_days', row.days))
              .fontSize(Type.secondary)
              .fontColor(AppColors.textSecondary)
              .maxLines(1)
              .constraintSize({ minHeight: 20 })
          }
          .width('100%')
          .padding({ left: Space.l, right: Space.l, top: Space.s, bottom: Space.s })
        }, (row: StreakRow) => `${row.label}_${row.days}`)
      }
    }
    .width('100%')
    .backgroundColor(AppColors.surface)
    .borderRadius(Radius.m)
    .padding({ bottom: Space.s })
    .id('streaks_card')
  }
}

/** The weekday frequency as seven bars on a baselined axis, with a count above every day. */
@ComponentV2
export struct ShowHabitFrequencyCard {
  @Param habit: Habit = new Habit();
  @Param rows: FrequencyRow[] = [];

  private gridSteps(): number[] {
    return [0, 1, 2];
  }

  /** A habit with no completed days still reads as a chart: muted placeholder bars and every 0 shown. */
  private isEmpty(): boolean {
    return !this.rows.some((row: FrequencyRow) => row.ratio > 0);
  }

  private barHeight(row: FrequencyRow): number {
    if (this.isEmpty()) {
      return FREQUENCY_PLACEHOLDER_BAR_HEIGHT;
    }
    return Math.min(FREQUENCY_BAR_PLOT_HEIGHT, Math.round(row.ratio * FREQUENCY_BAR_PLOT_HEIGHT));
  }

  private barColor(row: FrequencyRow): ResourceColor {
    return this.isEmpty() ? $r('app.color.ShowHabit_empty_bar') : paletteColor(this.habit.color);
  }

  build() {
    Column() {
      ShowHabitCardHeader({ title: $r('app.string.frequency'), color: paletteColor(this.habit.color) })
      Stack({ alignContent: Alignment.BottomStart }) {
        Column() {
          ForEach(this.gridSteps(), (index: number) => {
            Divider()
              .color($r('app.color.ShowHabit_chart_grid'))
              .width('100%')
          }, (index: number) => `${index}`)
        }
        .width('100%')
        .height(FREQUENCY_PLOT_HEIGHT)
        .justifyContent(FlexAlign.SpaceBetween)
        Row() {
          ForEach(this.rows, (row: FrequencyRow) => {
            Column({ space: Space.xs }) {
              Text(row.count)
                .fontSize(Type.caption)
                .fontColor(AppColors.textSecondary)
                .maxLines(1)
                .constraintSize({ minHeight: 16 })
              Column()
                .width('60%')
                .height(this.barHeight(row))
                .backgroundColor(this.barColor(row))
                .borderRadius({ topLeft: Radius.m, topRight: Radius.m })
            }
            .layoutWeight(1)
            .height('100%')
            .justifyContent(FlexAlign.End)
          }, (row: FrequencyRow) => `${row.label}_${row.count}`)
        }
        .width('100%')
        .height(FREQUENCY_PLOT_HEIGHT)
        .alignItems(VerticalAlign.Bottom)
      }
      .width('100%')
      .height(FREQUENCY_PLOT_HEIGHT)
      .padding({ left: Space.l, right: Space.l })
      Divider()
        .color($r('app.color.ShowHabit_chart_axis'))
        .margin({ left: Space.l, right: Space.l })
      Row() {
        ForEach(this.rows, (row: FrequencyRow, index: number) => {
          Text(row.label)
            .id(`frequency_day_${index}`)
            .fontSize(Type.caption)
            .fontColor(AppColors.textSecondary)
            .layoutWeight(1)
            .textAlign(TextAlign.Center)
            .maxLines(1)
            .constraintSize({ minHeight: 16 })
        }, (row: FrequencyRow, index: number) => `${index}_${row.label}_${row.count}`)
      }
      .width('100%')
      .padding({ left: Space.l, right: Space.l, top: Space.xs, bottom: Space.m })
    }
    .width('100%')
    .backgroundColor(AppColors.surface)
    .borderRadius(Radius.m)
    .id('frequency_card')
  }
}