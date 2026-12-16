// Screen "HabitList": Loop's compact habit list and daily-entry dialogs, with the overflow menu, filter, sort,
// selection bar and theme the management features add.
import { Space } from '../theme/Theme';
import { AppBar, ConfirmDialog, EmptyState, IconButton, Icons, Snackbar } from '../kit/Kit';
import { BackBridge, HomeShown } from '../common/BackBridge';
import { Habit } from '../model/Habit';
import { Entry } from '../model/Entry';
import { HabitStore } from '../model/HabitStore';
import { Settings } from '../model/Settings';
import { SettingsStore } from '../model/SettingsStore';
import { ReminderStore } from '../model/ReminderStore';
import { Links } from '../common/Links';
import { DeveloperStore } from '../model/DeveloperStore';
import { DayHeader, HabitRow } from '../components/habitlist/HabitRow';
import { HabitListOverlays } from '../components/habitlist/HabitListOverlays';
import { applyHabitView, entriesFor, habitById, habitRowKey, listBackground, sortLabelOf } from '../common/HabitView';
import { computedEntries, entryNotesAt, entryValueAt, nextToggleValue, NO, UNKNOWN, YES_MANUAL } from '../common/HabitMath';
import { todayWithDelay } from '../common/DateUtils';
import { formatNumber } from '../common/Palette';
import { common, ConfigurationConstant } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'HabitList';

@ComponentV2
export struct HabitListPage {
  @Consumer('pathStack') pathStack: NavPathStack = new NavPathStack();
  @Local habits: Habit[] = [];
  @Local entries: Entry[] = [];
  @Local days: number[] = [];
  @Local todayDay: number = 0;
  @Local settings: Settings = new Settings();
  @Local selected: number[] = [];
  @Local menuShown: boolean = false;
  @Local filterMenuShown: boolean = false;
  @Local filterShown: boolean = false;
  @Local sortShown: boolean = false;
  @Local selectionMenuShown: boolean = false;
  @Local colorShown: boolean = false;
  @Local deleteShown: boolean = false;
  @Local typeDialogShown: boolean = false;
  @Local checkDialogShown: boolean = false;
  @Local numberDialogShown: boolean = false;
  @Local activeHabitId: number = 0;
  @Local activeDay: number = 0;
  @Local activeValue: number = UNKNOWN;
  @Local activeNumber: string = '';
  @Local activeNote: string = '';
  @Local burstRow: number = -1;
  @Local burstDay: number = -1;
  @Local burstNonce: number = 0;
  /** True for a moment after a long press, so the tap its touch-up can look like does not open the habit. */
  @Local suppressOpen: boolean = false;
  @Local errorMessage: ResourceStr = '';
  private store: HabitStore = HabitStore.getInstance();
  private settingsStore: SettingsStore = SettingsStore.getInstance();

  aboutToAppear(): void {
    this.reload().then(() => {
      this.applyStoredTheme();
    });
    // The reminders are reconciled once per app start: cancel what this app published, publish each habit's
    // reminder again. A normal app has no boot subscriber, so this is the restore.
    ReminderStore.getInstance().reconcileAll().catch((err: Error) => {
      hilog.error(0x0001, TAG, 'reconcileAll failed: %{public}s', JSON.stringify(err));
      this.errorMessage = $r('app.string.could_not_schedule_reminders');
    });
    // The daily local backup: keep the newest five and write one when the newest is older than a day.
    this.store.autoBackup().catch((err: Error) => {
      hilog.error(0x0001, TAG, 'autoBackup failed: %{public}s', JSON.stringify(err));
      this.errorMessage = $r('app.string.could_not_save');
    });
    HomeShown.set(() => {
      this.reload();
    });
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

  private applyStoredTheme(): void {
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      context.getApplicationContext().setColorMode(this.settings.theme === 'dark'
        ? ConfigurationConstant.ColorMode.COLOR_MODE_DARK
        : ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT);
    } catch (err) {
      hilog.error(0x0001, TAG, 'setColorMode failed: %{public}s', JSON.stringify(err));
    }
  }

  private async reload(): Promise<void> {
    try {
      const settings = await this.settingsStore.get();
      const all = await this.store.listHabits();
      const loadedEntries: Entry[] = [];
      for (const habit of all) {
        const items = await this.store.listEntries(habit.id);
        items.forEach((item: Entry) => loadedEntries.push(item));
      }
      this.settings = settings;
      this.entries = loadedEntries;
      const current = todayWithDelay(settings.midnightDelayHours);
      this.todayDay = current;
      const forward = [current, current - 1, current - 2, current - 3, current - 4];
      this.days = settings.reverseOrder ? forward.slice().reverse() : forward;
      this.habits = applyHabitView(all, loadedEntries, settings, this.todayDay);
    } catch (err) {
      this.errorMessage = $r('app.string.could_not_load');
    }
  }

  private openHabit(habit: Habit): void {
    if (this.suppressOpen) {
      return;
    }
    this.selected = [];
    this.pathStack.pushPathByName('ShowHabit', `${habit.id}`);
  }
  /** A long press on a row: the list selects it, and the tap that follows its release is swallowed. */
  private markLongPress(): void {
    this.suppressOpen = true;
    setTimeout(() => { this.suppressOpen = false; }, 500);
  }
  private selectHabit(habit: Habit): void {
    if (this.selected.includes(habit.id)) {
      this.selected = this.selected.filter((id: number) => id !== habit.id);
    } else {
      this.selected = this.selected.concat(habit.id);
    }
  }

  private openBoolean(habit: Habit, day: number): void {
    const entries = computedEntries(habit, entriesFor(this.entries, habit.id));
    this.activeHabitId = habit.id;
    this.activeDay = day;
    this.activeValue = entryValueAt(entries, day);
    this.activeNote = entryNotesAt(entries, day);
    this.errorMessage = '';
    this.checkDialogShown = true;
  }

  private async toggleBoolean(habit: Habit, day: number): Promise<void> {
    try {
      const entries = computedEntries(habit, entriesFor(this.entries, habit.id));
      const value = nextToggleValue(entryValueAt(entries, day), this.settings.skipEnabled, this.settings.unknownEnabled);
      await this.store.setEntry(habit.id, day, value, entryNotesAt(entries, day));
      const dayIndex = this.days.indexOf(day);
      if (value === YES_MANUAL && dayIndex >= 0 && !this.settings.disableAnimation) {
        this.burstRow = this.habits.findIndex((item: Habit) => item.id === habit.id);
        this.burstDay = dayIndex;
        this.burstNonce = this.burstNonce + 1;
      }
      await this.reload();
    } catch (err) {
      this.errorMessage = $r('app.string.could_not_save_entry');
    }
  }

  private openNumber(habit: Habit, day: number): void {
    const value = entryValueAt(entriesFor(this.entries, habit.id), day);
    this.activeHabitId = habit.id;
    this.activeDay = day;
    this.activeNumber = formatNumber(value === UNKNOWN ? 0 : value / 1000.0);
    this.activeNote = entryNotesAt(entriesFor(this.entries, habit.id), day);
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

  private async pickSort(order: string): Promise<void> {
    let ascending = order !== 'score';
    if (order !== 'manual' && this.settings.sortOrder === order) {
      ascending = !this.settings.sortAscending;
    }
    try {
      await this.settingsStore.setSortOrder(order, ascending);
      this.sortShown = false;
      await this.reload();
    } catch (err) {
      this.errorMessage = $r('app.string.could_not_save');
    }
  }

  private async toggleFilter(hideArchived: boolean, hideCompleted: boolean): Promise<void> {
    try {
      const next = Settings.fromJSON(this.settings.toJSON());
      next.showArchived = !hideArchived;
      next.showCompleted = !hideCompleted;
      await this.settingsStore.save(next);
      this.settings = next;
      this.habits = applyHabitView(await this.store.listHabits(), this.entries, next, this.todayDay);
    } catch (err) {
      this.errorMessage = $r('app.string.could_not_save');
    }
  }

  private async toggleNightMode(isOn: boolean): Promise<void> {
    try {
      const next = Settings.fromJSON(this.settings.toJSON());
      next.theme = isOn ? 'dark' : 'light';
      await this.settingsStore.save(next);
      this.settings = next;
      this.menuShown = false;
      this.applyStoredTheme();
    } catch (err) {
      this.errorMessage = $r('app.string.could_not_save');
    }
  }

  private async moveSelected(direction: number): Promise<void> {
    if (this.selected.length !== 1) {
      return;
    }
    const id = this.selected[0];
    const index = this.habits.findIndex((habit: Habit) => habit.id === id);
    const target = index + direction;
    if (index < 0 || target < 0 || target >= this.habits.length) {
      return;
    }
    try {
      await this.store.moveHabit(id, this.habits[target].id);
      await this.reload();
    } catch (err) {
      this.errorMessage = $r('app.string.could_not_save');
    }
  }

  private async archiveSelected(archived: boolean): Promise<void> {
    try {
      await this.store.setArchived(this.selected.slice(), archived);
      this.selected = [];
      this.selectionMenuShown = false;
      await this.reload();
    } catch (err) {
      this.errorMessage = $r('app.string.could_not_save');
    }
  }

  /** Developer mode: post the test notification for each selected habit (the shade is outside the walker). */
  private notifySelected(): void {
    this.selectionMenuShown = false;
    const ids = this.selected.slice();
    for (let i = 0; i < ids.length; i++) {
      DeveloperStore.getInstance().showTestNotification(ids[i]).catch((err: Error) => {
        hilog.error(0x0001, TAG, 'showTestNotification failed: %{public}s', JSON.stringify(err));
        this.errorMessage = $r('app.string.could_not_save');
      });
    }
  }

  private async deleteSelected(): Promise<void> {
    try {
      await this.store.deleteHabits(this.selected.slice());
      this.selected = [];
      this.deleteShown = false;
      await this.reload();
    } catch (err) {
      this.errorMessage = $r('app.string.could_not_save');
    }
  }

  private async pickColor(index: number): Promise<void> {
    try {
      await this.store.setColor(this.selected.slice(), index);
      this.selected = [];
      this.colorShown = false;
      await this.reload();
    } catch (err) {
      this.errorMessage = $r('app.string.could_not_save');
    }
  }

  @Builder
  barActions() {
    Row({ space: Space.xs }) {
      IconButton({ symbol: Icons.add, label: $r('app.string.add_habit'), eid: 'add_habit', onTap: () => {
        this.typeDialogShown = true;
      } })
      // The original's separate filter/sort action between Add and the overflow menu.
      IconButton({ symbol: Icons.filter, label: $r('app.string.filter'), eid: 'app_filter', onTap: () => {
        this.filterMenuShown = true;
      } })
      IconButton({ symbol: Icons.more, label: $r('app.string.more_options'), eid: 'open_menu', onTap: () => {
        this.menuShown = true;
      } })
    }
  }

  @Builder
  selectionActions() {
    Row({ space: Space.xs }) {
      if (this.selected.length === 1) {
        IconButton({ symbol: Icons.edit, label: $r('app.string.edit'), eid: 'selection_edit', onTap: () => {
          this.pathStack.pushPathByName('EditHabit', `${this.selected[0]}`);
          this.selected = [];
        } })
      }
      IconButton({ symbol: Icons.chevronUp, label: $r('app.string.move_up'), eid: 'selection_move_up', onTap: () => {
        this.moveSelected(-1);
      } })
      IconButton({ symbol: Icons.chevronDown, label: $r('app.string.move_down'), eid: 'selection_move_down', onTap: () => {
        this.moveSelected(1);
      } })
      IconButton({ symbol: Icons.palette, label: $r('app.string.change_color'), eid: 'selection_color', onTap: () => {
        this.colorShown = true;
      } })
      IconButton({ symbol: Icons.more, label: $r('app.string.more_options'), eid: 'selection_more', onTap: () => {
        this.selectionMenuShown = true;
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
                  entries: entriesFor(this.entries, ri.item.id),
                  days: this.days,
                  index: ri.index,
                  selected: this.selected.includes(ri.item.id),
                  shortToggle: this.settings.shortToggle,
                  unknownEnabled: this.settings.unknownEnabled,
                  disableAnimation: this.settings.disableAnimation,
                  burstRow: this.burstRow,
                  burstDay: this.burstDay,
                  burstNonce: this.burstNonce,
                  onOpen: () => this.openHabit(ri.item),
                  onSelect: () => this.selectHabit(ri.item),
                  onLongPress: () => this.markLongPress(),
                  onEditBoolean: (day: number) => this.openBoolean(ri.item, day),
                  onToggleBoolean: (day: number) => this.toggleBoolean(ri.item, day),
                  onEditNumber: (day: number) => this.openNumber(ri.item, day)
                })
              }
            }).key((habit: Habit) => habitRowKey(habit, this.entries, this.selected)).virtualScroll()
          }
          .width('100%')
          .layoutWeight(1)
          .id('habit_list')
        }
      }
      .width('100%')
      .height('100%')
      HabitListOverlays({
        menuShown: this.menuShown,
        filterMenuShown: this.filterMenuShown,
        selectionMenuShown: this.selectionMenuShown,
        filterShown: this.filterShown,
        sortShown: this.sortShown,
        colorShown: this.colorShown,
        typeDialogShown: this.typeDialogShown,
        hideArchived: !this.settings.showArchived,
        hideCompleted: !this.settings.showCompleted,
        sortOrder: this.settings.sortOrder,
        sortLabel: sortLabelOf(this.settings.sortOrder),
        themeDark: this.settings.theme === 'dark',
        hasActive: this.habits.some((habit: Habit) => this.selected.includes(habit.id) && !habit.archived),
        hasArchived: this.habits.some((habit: Habit) => this.selected.includes(habit.id) && habit.archived),
        developer: this.settings.developer,
        onCloseMenu: () => this.menuShown = false,
        onCloseFilterMenu: () => this.filterMenuShown = false,
        onOpenFilter: () => {
          this.menuShown = false;
          this.filterMenuShown = false;
          this.filterShown = true;
        },
        onOpenSort: () => {
          this.menuShown = false;
          this.filterMenuShown = false;
          this.sortShown = true;
        },
        onOpenSettings: () => {
          this.menuShown = false;
          this.pathStack.pushPathByName('Settings', '');
        },
        onOpenHelpFaq: () => {
          this.menuShown = false;
          Links.open(this.getUIContext().getHostContext() as common.UIAbilityContext, Links.FAQ);
        },
        onOpenAbout: () => {
          this.menuShown = false;
          this.pathStack.pushPathByName('About', '');
        },
        onNightMode: (isOn: boolean) => this.toggleNightMode(isOn),
        onCloseSelectionMenu: () => this.selectionMenuShown = false,
        onArchive: () => this.archiveSelected(true),
        onUnarchive: () => this.archiveSelected(false),
        onNotify: () => this.notifySelected(),
        onOpenDelete: () => {
          this.selectionMenuShown = false;
          this.deleteShown = true;
        },
        onCloseFilter: () => this.filterShown = false,
        onToggleFilter: (hideArchived: boolean, hideCompleted: boolean) => this.toggleFilter(hideArchived, hideCompleted),
        onCloseSort: () => this.sortShown = false,
        onPickSort: (order: string) => this.pickSort(order),
        onCloseColor: () => this.colorShown = false,
        onPickColor: (index: number) => this.pickColor(index),
        onCloseType: () => this.typeDialogShown = false,
        onPickYesNo: () => {
          this.typeDialogShown = false;
          this.pathStack.pushPathByName('EditHabit', 'new:0');
        },
        onPickMeasurable: () => {
          this.typeDialogShown = false;
          this.pathStack.pushPathByName('EditHabit', 'new:1');
        },
        checkShown: this.checkDialogShown,
        numberShown: this.numberDialogShown,
        activeName: habitById(this.habits, this.activeHabitId)?.name ?? '',
        entryValue: this.activeValue,
        entryNote: this.activeNote,
        entryNumber: this.activeNumber,
        onCloseCheck: () => this.checkDialogShown = false,
        onConfirmCheck: () => this.saveBoolean(),
        onEntryYes: () => this.activeValue = YES_MANUAL,
        onEntryNo: () => this.activeValue = NO,
        onEntryNoteChange: (value: string) => this.activeNote = value,
        onCloseNumber: () => this.numberDialogShown = false,
        onConfirmNumber: () => this.saveNumber(),
        onEntryNumberChange: (value: string) => this.activeNumber = value,
        onEntryNumberNoteChange: (value: string) => this.activeNote = value
      })
      ConfirmDialog({
        shown: this.deleteShown,
        title: this.selected.length > 1 ? $r('app.string.delete_habits_title') : $r('app.string.delete_habit_title'),
        message: this.selected.length > 1 ? $r('app.string.delete_habits_message') : $r('app.string.delete_habit_message'),
        confirmLabel: $r('app.string.delete'),
        destructive: true,
        onConfirm: () => this.deleteSelected(),
        onCancel: () => this.deleteShown = false
      })
      if (this.errorMessage !== '') {
        Snackbar({ message: this.errorMessage, eid: 'error_message', lifted: false })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(listBackground(this.settings))
    .id('page_HabitList')
  }
}
