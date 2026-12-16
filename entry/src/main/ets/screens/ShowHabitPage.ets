// Screen "ShowHabit": One habit's overview, notes, target, best streaks, habit strength, frequency, editable history and grouped totals.
// Keep the root id 'page_ShowHabit', the pathStack consumer and this frame (Stack > Column > AppBar, then
// the content): the factory's walker and the navigation host rely on them. A floating button and the kit's
// overlay parts (ConfirmDialog, ContentDialog, BottomSheet, NavDrawer) go last in the Stack.
// Push other screens with this.pathStack.pushPathByName(<name>, <string param>).
import { AppColors, Space, Type } from '../theme/Theme';
import { AppBar, ChoiceRow, ContentDialog, IconButton, Icons, Snackbar, TextField } from '../kit/Kit';
import { Habit } from '../model/Habit';
import { Entry } from '../model/Entry';
import { HabitStore } from '../model/HabitStore';
import { SettingsStore } from '../model/SettingsStore';
import { DeveloperStore } from '../model/DeveloperStore';
import { computedEntries, entryNotesAt, entryValueAt, NO, UNKNOWN, YES_MANUAL } from '../common/HabitMath';
import { today } from '../common/DateUtils';
import { formatNumber } from '../common/Palette';
import {
  ShowHabitNotesCard,
  ShowHabitOverviewCard,
  ShowHabitSubtitle,
  ShowHabitTargetCard
} from '../components/showhabit/ShowHabitCards';
import { ShowHabitHistoryChartCard, ShowHabitScoreChartCard } from '../components/showhabit/ShowHabitCharts';
import {
  ShowHabitCalendarCard,
  ShowHabitFrequencyCard,
  ShowHabitStreaksCard
} from '../components/showhabit/ShowHabitStats';
import {
  buildCalendar,
  buildFrequency,
  buildNotes,
  buildStreaks,
  CalendarData,
  CalendarNote,
  FrequencyRow,
  StreakRow
} from '../components/showhabit/ShowHabitCalendar';
import { ShowHabitOverlays } from '../components/showhabit/ShowHabitOverlays';
import {
  buildHistoryChart,
  buildOverview,
  buildScoreChart,
  buildTarget,
  ChartData,
  OverviewData,
  TargetRow
} from '../components/showhabit/ShowHabitData';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'ShowHabitPage';

@ComponentV2
export struct ShowHabitPage {
  @Consumer('pathStack') pathStack: NavPathStack = new NavPathStack();
  @Local routeParam: string = '';
  @Local habit: Habit = new Habit();
  @Local entries: Entry[] = [];
  @Local found: boolean = false;
  @Local overview: OverviewData = new OverviewData();
  @Local target: TargetRow[] = [];
  @Local scoreChart: ChartData = new ChartData();
  @Local historyChart: ChartData = new ChartData();
  @Local calendar: CalendarData = new CalendarData();
  @Local notes: CalendarNote[] = [];
  @Local streaks: StreakRow[] = [];
  @Local frequency: FrequencyRow[] = [];
  @Local scoreInterval: number = 1;
  @Local historyInterval: number = 1;
  @Local firstWeekday: number = 0;
  @Local developer: boolean = false;
  @Local scorePickerShown: boolean = false;
  @Local historyPickerShown: boolean = false;
  @Local menuShown: boolean = false;
  @Local deleteShown: boolean = false;
  @Local errorMessage: ResourceStr = '';
  @Local checkDialogShown: boolean = false;
  @Local numberDialogShown: boolean = false;
  @Local editDay: number = 0;
  @Local editValue: number = UNKNOWN;
  @Local editNote: string = '';
  @Local editNumber: string = '';
  private store: HabitStore = HabitStore.getInstance();

  private async reload(): Promise<void> {
    try {
      const id = await this.resolveHabitId();
      if (id <= 0) {
        this.habit = new Habit();
        this.entries = [];
        this.found = false;
        return;
      }
      const habit = await this.store.getHabit(id);
      const entries = await this.store.listEntries(habit.id);
      const settings = await SettingsStore.getInstance().get();
      this.firstWeekday = settings.firstWeekday;
      this.developer = settings.developer;
      this.scoreInterval = settings.scoreInterval;
      this.historyInterval = habit.type === 1 ? settings.historyNumInterval : settings.historyBoolInterval;
      this.overview = buildOverview(habit, entries);
      this.target = buildTarget(habit, entries);
      this.scoreChart = buildScoreChart(habit, entries, this.scoreInterval);
      this.historyChart = buildHistoryChart(habit, entries, this.historyInterval);
      this.calendar = buildCalendar(habit, entries);
      this.notes = buildNotes(habit, entries);
      this.streaks = buildStreaks(habit, entries);
      this.frequency = buildFrequency(habit, entries, this.firstWeekday);
      this.habit = habit;
      this.entries = entries;
      this.found = true;
      this.errorMessage = '';
    } catch (err) {
      this.habit = new Habit();
      this.entries = [];
      this.found = false;
      this.errorMessage = $r('app.string.could_not_load');
    }
  }

  /** The habit the screen was pushed with; opened without one, the first active habit. */
  private async resolveHabitId(): Promise<number> {
    const id = Number(this.routeParam);
    if (this.routeParam.length > 0) {
      return Number.isFinite(id) && id > 0 ? id : 0;
    }
    const habits = await this.store.listHabits();
    const active = habits.filter((habit: Habit) => !habit.archived);
    return active.length > 0 ? active[0].id : 0;
  }

  private openEditHabit(): void {
    this.pathStack.pushPathByName('EditHabit', `${this.habit.id}`);
  }

  private intervalLabel(index: number): ResourceStr {
    switch (index) {
      case 0: return $r('app.string.day');
      case 1: return $r('app.string.week');
      case 2: return $r('app.string.month');
      case 3: return $r('app.string.quarter');
      default: return $r('app.string.year');
    }
  }

  private async setScoreInterval(index: number): Promise<void> {
    this.scoreInterval = index;
    this.scorePickerShown = false;
    this.scoreChart = buildScoreChart(this.habit, this.entries, index);
    try {
      await SettingsStore.getInstance().setScoreInterval(index);
    } catch (err) {
      this.errorMessage = $r('app.string.could_not_save');
    }
  }

  private async setHistoryInterval(index: number): Promise<void> {
    this.historyInterval = index;
    this.historyPickerShown = false;
    this.historyChart = buildHistoryChart(this.habit, this.entries, index);
    try {
      await SettingsStore.getInstance().setHistoryInterval(this.habit.type, index);
    } catch (err) {
      this.errorMessage = $r('app.string.could_not_save');
    }
  }

  /** Delete the habit, then leave the screen: the list reloads itself and shows its empty state. */
  private async deleteHabit(): Promise<void> {
    this.deleteShown = false;
    this.errorMessage = '';
    try {
      await this.store.deleteHabits([this.habit.id]);
      this.pathStack.pop();
    } catch (err) {
      this.errorMessage = $r('app.string.could_not_save');
    }
  }

  /** Export this habit as the original CSV set and share the archive. */
  private async exportHabit(): Promise<void> {
    this.menuShown = false;
    this.errorMessage = '';
    try {
      await this.store.exportCsv([this.habit.id]);
    } catch (err) {
      hilog.error(0x0001, TAG, 'export failed: %{public}s', JSON.stringify(err));
      this.errorMessage = $r('app.string.could_not_save');
    }
  }

  /** Developer mode: replace this habit's history with five years of generated entries, then reload. */
  private async randomizeHabit(): Promise<void> {
    this.menuShown = false;
    this.errorMessage = '';
    try {
      await DeveloperStore.getInstance().randomize(this.habit.id);
      await this.reload();
    } catch (err) {
      hilog.error(0x0001, TAG, 'randomize failed: %{public}s', JSON.stringify(err));
      this.errorMessage = $r('app.string.could_not_save');
    }
  }

  private openDay(day: number): void {
    this.errorMessage = '';
    this.editDay = day;
    const computed = computedEntries(this.habit, this.entries);
    this.editNote = entryNotesAt(computed, day);
    if (this.habit.type === 1) {
      const value = entryValueAt(computed, day);
      this.editNumber = formatNumber(value === UNKNOWN ? 0 : value / 1000.0);
      this.numberDialogShown = true;
    } else {
      this.editValue = entryValueAt(computed, day);
      this.checkDialogShown = true;
    }
  }

  private async saveCheck(): Promise<void> {
    this.errorMessage = '';
    try {
      await this.store.setEntry(this.habit.id, this.editDay, this.editValue, this.editNote.trim());
      this.checkDialogShown = false;
      this.getUIContext().getFocusController().clearFocus();
      await this.reload();
    } catch (err) {
      this.errorMessage = $r('app.string.could_not_save');
    }
  }

  private async saveNumber(): Promise<void> {
    this.errorMessage = '';
    const value = Number(this.editNumber);
    if (!Number.isFinite(value)) {
      this.errorMessage = $r('app.string.validation_number');
      return;
    }
    try {
      await this.store.setEntry(this.habit.id, this.editDay, Math.round(value * 1000), this.editNote.trim());
      this.numberDialogShown = false;
      this.getUIContext().getFocusController().clearFocus();
      await this.reload();
    } catch (err) {
      this.errorMessage = $r('app.string.could_not_save');
    }
  }

  private barTitle(): ResourceStr {
    return this.habit.name.length > 0 ? this.habit.name : $r('app.string.title_ShowHabit');
  }

  @Builder
  barActions() {
    if (this.found) {
      IconButton({ symbol: Icons.edit, label: $r('app.string.edit'), eid: 'edit_habit', onTap: () => {
        this.openEditHabit();
      } })
      IconButton({ symbol: Icons.more, label: $r('app.string.more_options'), eid: 'habit_detail_menu', onTap: () => {
        this.menuShown = true;
      } })
    }
  }

  @Builder
  checkContent() {
    Column({ space: Space.s }) {
      ChoiceRow({ title: $r('app.string.yes'), selected: this.editValue === YES_MANUAL, eid: 'history_yes', onTap: () => {
        this.editValue = YES_MANUAL;
      } })
      ChoiceRow({ title: $r('app.string.no'), selected: this.editValue === NO, eid: 'history_no', onTap: () => {
        this.editValue = NO;
      } })
      TextField({ label: $r('app.string.notes'), text: this.editNote, eid: 'history_entry_note', onChange: (value: string) => {
        this.editNote = value;
      } })
    }
  }

  @Builder
  numberContent() {
    Column({ space: Space.m }) {
      TextField({ label: $r('app.string.value'), text: this.editNumber, inputType: InputType.NUMBER_DECIMAL, eid: 'history_entry_value', onChange: (value: string) => {
        this.editNumber = value;
      } })
      TextField({ label: $r('app.string.notes'), text: this.editNote, eid: 'history_number_note', onChange: (value: string) => {
        this.editNote = value;
      } })
    }
  }

  @Builder
  scoreIntervals() {
    Column({ space: Space.s }) {
      ChoiceRow({ title: $r('app.string.day'), selected: this.scoreInterval === 0, eid: 'score_interval_day', onTap: () => {
        this.setScoreInterval(0);
      } })
      ChoiceRow({ title: $r('app.string.week'), selected: this.scoreInterval === 1, eid: 'score_interval_week', onTap: () => {
        this.setScoreInterval(1);
      } })
      ChoiceRow({ title: $r('app.string.month'), selected: this.scoreInterval === 2, eid: 'score_interval_month', onTap: () => {
        this.setScoreInterval(2);
      } })
      ChoiceRow({ title: $r('app.string.quarter'), selected: this.scoreInterval === 3, eid: 'score_interval_quarter', onTap: () => {
        this.setScoreInterval(3);
      } })
      ChoiceRow({ title: $r('app.string.year'), selected: this.scoreInterval === 4, eid: 'score_interval_year', onTap: () => {
        this.setScoreInterval(4);
      } })
    }
  }

  @Builder
  historyIntervals() {
    Column({ space: Space.s }) {
      if (this.habit.type === 1) {
        ChoiceRow({ title: $r('app.string.day'), selected: this.historyInterval === 0, eid: 'history_interval_day', onTap: () => {
          this.setHistoryInterval(0);
        } })
      }
      ChoiceRow({ title: $r('app.string.week'), selected: this.historyInterval === 1, eid: 'history_interval_week', onTap: () => {
        this.setHistoryInterval(1);
      } })
      ChoiceRow({ title: $r('app.string.month'), selected: this.historyInterval === 2, eid: 'history_interval_month', onTap: () => {
        this.setHistoryInterval(2);
      } })
      ChoiceRow({ title: $r('app.string.quarter'), selected: this.historyInterval === 3, eid: 'history_interval_quarter', onTap: () => {
        this.setHistoryInterval(3);
      } })
      ChoiceRow({ title: $r('app.string.year'), selected: this.historyInterval === 4, eid: 'history_interval_year', onTap: () => {
        this.setHistoryInterval(4);
      } })
    }
  }

  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.BottomEnd }) {
        Column() {
          AppBar({
            title: this.barTitle(),
            titleId: 'detail_title',
            actions: () => { this.barActions(); },
            onBack: () => { this.pathStack.pop(); }
          })
          if (this.found) {
            Scroll() {
              Column() {
                ShowHabitSubtitle({ habit: this.habit })
                Divider().color(AppColors.divider)
                ShowHabitNotesCard({ description: this.habit.description })
                Divider().color(AppColors.divider)
                ShowHabitOverviewCard({ habit: this.habit, data: this.overview })
                Divider().color(AppColors.divider)
                if (this.habit.type === 1) {
                  ShowHabitTargetCard({ habit: this.habit, rows: this.target })
                  Divider().color(AppColors.divider)
                }
                ShowHabitScoreChartCard({
                  habit: this.habit,
                  data: this.scoreChart,
                  intervalText: this.intervalLabel(this.scoreInterval),
                  onPick: () => { this.scorePickerShown = true; }
                })
                Divider().color(AppColors.divider)
                ShowHabitHistoryChartCard({
                  habit: this.habit,
                  data: this.historyChart,
                  intervalText: this.intervalLabel(this.historyInterval),
                  onPick: () => { this.historyPickerShown = true; }
                })
                Divider().color(AppColors.divider)
                ShowHabitCalendarCard({
                  habit: this.habit,
                  calendar: this.calendar,
                  notes: this.notes,
                  onEditDay: (day: number) => this.openDay(day),
                  onEditToday: () => this.openDay(today())
                })
                Divider().color(AppColors.divider)
                ShowHabitStreaksCard({ habit: this.habit, rows: this.streaks })
                Divider().color(AppColors.divider)
                ShowHabitFrequencyCard({ habit: this.habit, rows: this.frequency })
              }
              .width('100%')
              .backgroundColor(AppColors.surface)
              .padding({ bottom: Space.xl })
            }
            .width('100%')
            .layoutWeight(1)
            .align(Alignment.Top)
            .scrollBar(BarState.Auto)
            .id('detail_scroll')
          } else {
            Column() {
              Text($r('app.string.habit_not_found'))
                .fontSize(Type.body)
                .fontColor(AppColors.textSecondary)
                .width('100%')
                .constraintSize({ minHeight: 24 })
                .padding({ left: Space.l, right: Space.l, top: Space.l })
            }
            .width('100%')
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
          }
        }
        .width('100%')
        .height('100%')
        ContentDialog({
          shown: this.checkDialogShown,
          title: this.habit.name,
          confirmLabel: $r('app.string.save'),
          confirmId: 'save_history_entry',
          eid: 'history_check_dialog',
          content: () => { this.checkContent(); },
          onConfirm: () => this.saveCheck(),
          onClose: () => this.checkDialogShown = false
        })
        ContentDialog({
          shown: this.numberDialogShown,
          title: this.habit.name,
          confirmLabel: $r('app.string.save'),
          confirmId: 'save_history_value',
          eid: 'history_number_dialog',
          content: () => { this.numberContent(); },
          onConfirm: () => this.saveNumber(),
          onClose: () => this.numberDialogShown = false
        })
        ContentDialog({
          shown: this.scorePickerShown,
          eid: 'score_interval_dialog',
          content: () => { this.scoreIntervals(); },
          onClose: () => this.scorePickerShown = false
        })
        ContentDialog({
          shown: this.historyPickerShown,
          eid: 'history_interval_dialog',
          content: () => { this.historyIntervals(); },
          onClose: () => this.historyPickerShown = false
        })
        ShowHabitOverlays({
          menuShown: this.menuShown,
          deleteShown: this.deleteShown,
          developer: this.developer,
          onCloseMenu: () => this.menuShown = false,
          onExport: () => { this.exportHabit(); },
          onRandomize: () => { this.randomizeHabit(); },
          onOpenDelete: () => {
            this.menuShown = false;
            this.deleteShown = true;
          },
          onConfirmDelete: () => this.deleteHabit(),
          onCancelDelete: () => this.deleteShown = false
        })
        if (this.errorMessage !== '') {
          Snackbar({ message: this.errorMessage, eid: 'show_habit_error', lifted: false })
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor(AppColors.background)
    }
    .hideTitleBar(true)
    .id('page_ShowHabit')
    .onReady((ctx: NavDestinationContext) => {
      const param: string = ctx.pathInfo.param as string;
      if (param !== undefined && param !== null && param.length > 0) {
        this.routeParam = param;
      }
      this.reload();
    })
    .onShown(() => {
      this.reload();
    })
  }
}