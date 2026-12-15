// Screen "HabitList": Loop's compact habit list and daily-entry dialogs.
import { AppColors, Space } from '../theme/Theme';
import { AppBar, ChoiceRow, ContentDialog, EmptyState, IconButton, Icons, Snackbar, TextField } from '../kit/Kit';
import { BackBridge, HomeShown } from '../common/BackBridge';
import { Habit } from '../model/Habit';
import { Entry } from '../model/Entry';
import { HabitStore } from '../model/HabitStore';
import { DayHeader, HabitRow } from '../components/habitlist/HabitRow';
import { HabitTypeCard } from '../components/habitlist/HabitTypeCard';
import { computedEntries, entryNotesAt, entryValueAt, nextToggleValue, NO, UNKNOWN, YES_MANUAL } from '../common/HabitMath';
import { today } from '../common/DateUtils';
import { formatNumber } from '../common/Palette';

@ComponentV2
export struct HabitListPage {
  @Consumer('pathStack') pathStack: NavPathStack = new NavPathStack();
  @Local habits: Habit[] = [];
  @Local entries: Entry[] = [];
  @Local days: number[] = [];
  @Local selected: number[] = [];
  @Local typeDialogShown: boolean = false;
  @Local checkDialogShown: boolean = false;
  @Local numberDialogShown: boolean = false;
  @Local activeHabitId: number = 0;
  @Local activeDay: number = 0;
  @Local activeValue: number = UNKNOWN;
  @Local activeNumber: string = '';
  @Local activeNote: string = '';
  @Local errorMessage: ResourceStr = '';
  private store: HabitStore = HabitStore.getInstance();

  aboutToAppear(): void {
    const current = today();
    this.days = [current, current - 1, current - 2, current - 3, current - 4];
    this.reload();
    HomeShown.set(() => this.reload());
    BackBridge.set(() => {
      if (this.selected.length > 0) {
        this.selected = [];
        return true;
      }
      return false;
    });
  }

  aboutToDisappear(): void {
    HomeShown.set(null);
    BackBridge.set(null);
  }

  private async reload(): Promise<void> {
    try {
      const all = await this.store.listHabits();
      const loadedEntries: Entry[] = [];
      for (const habit of all) {
        const items = await this.store.listEntries(habit.id);
        items.forEach((item: Entry) => loadedEntries.push(item));
      }
      this.entries = loadedEntries;
      this.habits = all.filter((habit: Habit) => !habit.archived);
    } catch (err) {
      this.errorMessage = $r('app.string.could_not_load');
    }
  }

  private entriesFor(habitId: number): Entry[] {
    return this.entries.filter((entry: Entry) => entry.habitId === habitId);
  }

  private activeHabit(): Habit | null {
    return this.habits.find((habit: Habit) => habit.id === this.activeHabitId) ?? null;
  }

  private rowKey(habit: Habit): string {
    const values = this.entriesFor(habit.id).map((entry: Entry) => `${entry.day}:${entry.value}:${entry.notes}`).join('|');
    return `${habit.id}_${habit.name}_${habit.color}_${habit.type}_${habit.unit}_${this.selected.includes(habit.id)}_${values}`;
  }

  private openHabit(habit: Habit): void {
    this.selected = [];
    this.pathStack.pushPathByName('ShowHabit', `${habit.id}`);
  }

  private selectHabit(habit: Habit): void {
    if (this.selected.includes(habit.id)) {
      this.selected = this.selected.filter((id: number) => id !== habit.id);
    } else {
      this.selected = this.selected.concat(habit.id);
    }
  }

  private openBoolean(habit: Habit, day: number): void {
    const entries = computedEntries(habit, this.entriesFor(habit.id));
    this.activeHabitId = habit.id;
    this.activeDay = day;
    this.activeValue = entryValueAt(entries, day);
    this.activeNote = entryNotesAt(entries, day);
    this.errorMessage = '';
    this.checkDialogShown = true;
  }

  private async toggleBoolean(habit: Habit, day: number): Promise<void> {
    try {
      const entries = computedEntries(habit, this.entriesFor(habit.id));
      const value = nextToggleValue(entryValueAt(entries, day), false, false);
      await this.store.setEntry(habit.id, day, value, entryNotesAt(entries, day));
      await this.reload();
    } catch (err) {
      this.errorMessage = $r('app.string.could_not_save_entry');
    }
  }

  private openNumber(habit: Habit, day: number): void {
    const value = entryValueAt(this.entriesFor(habit.id), day);
    this.activeHabitId = habit.id;
    this.activeDay = day;
    this.activeNumber = formatNumber(value === UNKNOWN ? 0 : value / 1000.0);
    this.activeNote = entryNotesAt(this.entriesFor(habit.id), day);
    this.errorMessage = '';
    this.numberDialogShown = true;
  }

  private async saveBoolean(): Promise<void> {
    try {
      await this.store.setEntry(this.activeHabitId, this.activeDay, this.activeValue, this.activeNote.trim());
      this.checkDialogShown = false;
      this.getUIContext().getFocusController().clearFocus();
      await this.reload();
    } catch (err) {
      this.errorMessage = $r('app.string.could_not_save_entry');
    }
  }

  private async saveNumber(): Promise<void> {
    const value = Number(this.activeNumber);
    if (!Number.isFinite(value)) {
      this.errorMessage = $r('app.string.validation_number');
      return;
    }
    try {
      await this.store.setEntry(this.activeHabitId, this.activeDay, Math.round(value * 1000), this.activeNote.trim());
      this.numberDialogShown = false;
      this.getUIContext().getFocusController().clearFocus();
      await this.reload();
    } catch (err) {
      this.errorMessage = $r('app.string.could_not_save_entry');
    }
  }

  @Builder
  barActions() {
    IconButton({ symbol: Icons.add, label: $r('app.string.add_habit'), eid: 'add_habit', onTap: () => {
      this.typeDialogShown = true;
    } })
  }

  @Builder
  selectionActions() {
    if (this.selected.length === 1) {
      IconButton({ symbol: Icons.edit, label: $r('app.string.edit'), eid: 'selection_edit', onTap: () => {
        this.pathStack.pushPathByName('EditHabit', `${this.selected[0]}`);
        this.selected = [];
      } })
    }
  }

  @Builder
  typeDialogContent() {
    Column({ space: Space.s }) {
      HabitTypeCard({
        title: $r('app.string.yes_or_no'),
        example: $r('app.string.yes_or_no_example'),
        eid: 'habit_type_yes_no',
        onTap: () => {
          this.typeDialogShown = false;
          this.pathStack.pushPathByName('EditHabit', 'new:0');
        }
      })
      HabitTypeCard({
        title: $r('app.string.measurable'),
        example: $r('app.string.measurable_example'),
        eid: 'habit_type_measurable',
        onTap: () => {
          this.typeDialogShown = false;
          this.pathStack.pushPathByName('EditHabit', 'new:1');
        }
      })
    }
    .width('100%')
  }

  @Builder
  checkDialogContent() {
    Column({ space: Space.s }) {
      ChoiceRow({ title: $r('app.string.yes'), selected: this.activeValue === YES_MANUAL, eid: 'entry_yes', onTap: () => {
        this.activeValue = YES_MANUAL;
      } })
      ChoiceRow({ title: $r('app.string.no'), selected: this.activeValue === NO, eid: 'entry_no', onTap: () => {
        this.activeValue = NO;
      } })
      TextField({ label: $r('app.string.notes'), text: this.activeNote, eid: 'entry_note', onChange: (value: string) => {
        this.activeNote = value;
      } })
    }
  }

  @Builder
  numberDialogContent() {
    Column({ space: Space.m }) {
      TextField({ label: $r('app.string.value'), text: this.activeNumber, eid: 'number_value', onChange: (value: string) => {
        this.activeNumber = value;
      } })
      TextField({ label: $r('app.string.notes'), text: this.activeNote, eid: 'number_note', onChange: (value: string) => {
        this.activeNote = value;
      } })
    }
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        AppBar({
          title: $r('app.string.title_HabitList'),
          showBack: false,
          actions: () => { this.barActions(); },
          selectionCount: this.selected.length,
          onCloseSelection: () => this.selected = [],
          selectionActions: () => { this.selectionActions(); }
        })
        DayHeader({ days: this.days })
        if (this.habits.length === 0) {
          EmptyState({
            symbol: Icons.star,
            title: $r('app.string.no_habits_found'),
            message: $r('app.string.no_habits_hint'),
            eid: 'empty_state'
          })
        } else {
          List() {
            Repeat<Habit>(this.habits).each((ri: RepeatItem<Habit>) => {
              ListItem() {
                HabitRow({
                  habit: ri.item,
                  entries: this.entriesFor(ri.item.id),
                  days: this.days,
                  index: ri.index,
                  selected: this.selected.includes(ri.item.id),
                  onOpen: () => this.openHabit(ri.item),
                  onSelect: () => this.selectHabit(ri.item),
                  onEditBoolean: (day: number) => this.openBoolean(ri.item, day),
                  onToggleBoolean: (day: number) => this.toggleBoolean(ri.item, day),
                  onEditNumber: (day: number) => this.openNumber(ri.item, day)
                })
              }
            }).key((habit: Habit) => this.rowKey(habit)).virtualScroll()
          }
          .width('100%')
          .layoutWeight(1)
          .id('habit_list')
        }
      }
      .width('100%')
      .height('100%')
      ContentDialog({
        shown: this.typeDialogShown,
        eid: 'habit_type_dialog',
        content: () => { this.typeDialogContent(); },
        onClose: () => this.typeDialogShown = false
      })
      ContentDialog({
        shown: this.checkDialogShown,
        title: this.activeHabit()?.name ?? '',
        confirmLabel: $r('app.string.save'),
        confirmId: 'save_entry',
        eid: 'checkmark_dialog',
        content: () => { this.checkDialogContent(); },
        onConfirm: () => this.saveBoolean(),
        onClose: () => this.checkDialogShown = false
      })
      ContentDialog({
        shown: this.numberDialogShown,
        title: this.activeHabit()?.name ?? '',
        confirmLabel: $r('app.string.save'),
        confirmId: 'save_number',
        eid: 'number_dialog',
        content: () => { this.numberDialogContent(); },
        onConfirm: () => this.saveNumber(),
        onClose: () => this.numberDialogShown = false
      })
      if (this.errorMessage !== '') {
        Snackbar({ message: this.errorMessage, eid: 'error_message', lifted: false })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppColors.background)
    .id('page_HabitList')
  }
}
