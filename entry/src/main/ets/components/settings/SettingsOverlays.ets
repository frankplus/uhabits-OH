// The dialogs the Settings screen opens over itself: the widget-opacity picker, the one text-setting dialog the three
// Development fields share, and the automation editor. Kept out of SettingsPage so the page stays readable; the page
// owns the shown flags and the writes, and the automation editor reads its habits and its saved preset itself.
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppColors, Space, Type } from '../../theme/Theme';
import { ChoiceRow, ContentDialog, ListRow, SecondaryButton, TextField } from '../../kit/Kit';
import { AutomationStore } from '../../model/AutomationStore';
import { Habit } from '../../model/Habit';
import { HabitStore } from '../../model/HabitStore';
import { WidgetOpacityPicker } from './SettingsWidgets';

const TAG = 'SettingsAutomation';
const ACTION_CHECK = 'check';
const ACTION_UNCHECK = 'uncheck';
const ACTION_TOGGLE = 'toggle';
const ACTION_INCREMENT = 'increment';
const ACTION_DECREMENT = 'decrement';
/** What a measurable habit's type field holds. */
const TYPE_NUMERICAL = 1;

/** The want parameters the automation editor hands to AutomationStore.applyWant, the same shape another app sends. */
interface AutomationWant {
  loop_action: string;
  habit_id: number;
}

/**
 * The automation editor, as the original's Locale/Tasker plugin screen: the active habits, the action list the
 * selected habit's kind allows, the original's "<Action>: <habit>" blurb, a Save that stores the preset, a Run that
 * applies the action to today through the want path, and a Close. Reopening shows the saved preset.
 */
@ComponentV2
export struct AutomationDialog {
  @Param shown: boolean = false;
  @Event onClose: () => void = () => {};
  @Local habits: Habit[] = [];
  @Local selectedIndex: number = 0;
  @Local action: string = ACTION_TOGGLE;
  @Local notice: ResourceStr = '';
  private automation: AutomationStore = AutomationStore.getInstance();
  private habitStore: HabitStore = HabitStore.getInstance();

  @Monitor('shown')
  onShownChange(): void {
    if (this.shown) {
      this.load();
    }
  }

  /** The active habits and the saved preset; the preset's habit is selected when it still exists. */
  private async load(): Promise<void> {
    this.notice = '';
    try {
      const all = await this.habitStore.listHabits();
      this.habits = all.filter((habit: Habit) => !habit.archived);
      const preset = await this.automation.get();
      let index = this.habits.findIndex((habit: Habit) => habit.id === preset.habitId);
      if (index < 0) {
        index = 0;
      }
      this.selectedIndex = index;
      this.action = this.normalize(preset.action, this.kindAt(index));
    } catch (err) {
      hilog.error(0x0001, TAG, 'load failed: %{public}s', JSON.stringify(err));
      this.habits = [];
      this.notice = $r('app.string.could_not_load');
    }
  }

  /** 0 yes/no, 1 measurable; the habit at an index, 0 when there is none. */
  private kindAt(index: number): number {
    return index >= 0 && index < this.habits.length ? this.habits[index].type : 0;
  }

  /** The action list a kind allows: Increment and Decrement for a measurable habit, Check/Uncheck/Toggle otherwise. */
  private normalize(action: string, type: number): string {
    if (type === TYPE_NUMERICAL) {
      return action === ACTION_DECREMENT ? ACTION_DECREMENT : ACTION_INCREMENT;
    }
    if (action === ACTION_CHECK || action === ACTION_UNCHECK || action === ACTION_TOGGLE) {
      return action;
    }
    return ACTION_TOGGLE;
  }

  private selectedName(): string {
    return this.selectedIndex >= 0 && this.selectedIndex < this.habits.length
      ? this.habits[this.selectedIndex].name : '';
  }

  private selectedId(): number {
    return this.selectedIndex >= 0 && this.selectedIndex < this.habits.length
      ? this.habits[this.selectedIndex].id : 0;
  }

  /** The action's own name, resolved to a plain string so the blurb is one Text the flow reads as a whole. */
  private actionText(action: string): string {
    const name = action === ACTION_CHECK ? 'check'
      : action === ACTION_UNCHECK ? 'uncheck'
        : action === ACTION_INCREMENT ? 'increment'
          : action === ACTION_DECREMENT ? 'decrement' : 'toggle';
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      return context.resourceManager.getStringByNameSync(name);
    } catch (err) {
      hilog.error(0x0001, TAG, 'actionText failed: %{public}s', JSON.stringify(err));
      return '';
    }
  }

  /** The original's "<Action>: <habit>", e.g. "Toggle: Exercise". */
  private blurb(): string {
    if (this.habits.length === 0) {
      return '';
    }
    return `${this.actionText(this.action)}: ${this.selectedName()}`;
  }

  private pickHabit(index: number): void {
    this.selectedIndex = index;
    this.action = this.normalize(this.action, this.kindAt(index));
  }

  /** Store the preset and close; the store logs "Automation save habit=<id> action=<a>". */
  private async save(): Promise<void> {
    if (this.habits.length === 0) {
      this.onClose();
      return;
    }
    this.notice = '';
    try {
      await this.automation.save(this.selectedId(), this.action);
      this.onClose();
    } catch (err) {
      hilog.error(0x0001, TAG, 'save failed: %{public}s', JSON.stringify(err));
      this.notice = $r('app.string.could_not_save');
    }
  }

  /** Apply the action to today through the want path and stay open; the store logs the want it applied. */
  private async run(): Promise<void> {
    if (this.habits.length === 0) {
      return;
    }
    this.notice = '';
    const want: AutomationWant = { loop_action: this.action, habit_id: this.selectedId() };
    try {
      await this.automation.applyWant(JSON.stringify(want));
    } catch (err) {
      hilog.error(0x0001, TAG, 'run failed: %{public}s', JSON.stringify(err));
      this.notice = $r('app.string.could_not_save');
    }
  }

  @Builder
  habitRows() {
    Column() {
      ForEach(this.habits, (habit: Habit, index: number) => {
        ListRow({
          title: habit.name,
          titleId: `automation_habit_${index}`,
          eid: `automation_habit_row_${index}`,
          onTap: () => { this.pickHabit(index); }
        })
      }, (habit: Habit, index: number) => `${index}_${habit.id}_${habit.name}`)
    }
    .width('100%')
  }

  @Builder
  actionRows() {
    Column() {
      if (this.kindAt(this.selectedIndex) === TYPE_NUMERICAL) {
        ChoiceRow({
          title: $r('app.string.increment'),
          selected: this.action === ACTION_INCREMENT,
          eid: 'automation_action_increment',
          onTap: () => { this.action = ACTION_INCREMENT; }
        })
        ChoiceRow({
          title: $r('app.string.decrement'),
          selected: this.action === ACTION_DECREMENT,
          eid: 'automation_action_decrement',
          onTap: () => { this.action = ACTION_DECREMENT; }
        })
      } else {
        ChoiceRow({
          title: $r('app.string.check'),
          selected: this.action === ACTION_CHECK,
          eid: 'automation_action_check',
          onTap: () => { this.action = ACTION_CHECK; }
        })
        ChoiceRow({
          title: $r('app.string.uncheck'),
          selected: this.action === ACTION_UNCHECK,
          eid: 'automation_action_uncheck',
          onTap: () => { this.action = ACTION_UNCHECK; }
        })
        ChoiceRow({
          title: $r('app.string.toggle'),
          selected: this.action === ACTION_TOGGLE,
          eid: 'automation_action_toggle',
          onTap: () => { this.action = ACTION_TOGGLE; }
        })
      }
    }
    .width('100%')
  }

  @Builder
  body() {
    Column({ space: Space.s }) {
      if (this.notice !== '') {
        Text(this.notice)
          .id('automation_error')
          .fontSize(Type.secondary)
          .fontColor(AppColors.danger)
          .width('100%')
          .constraintSize({ minHeight: Space.xl })
      }
      if (this.habits.length === 0) {
        Text($r('app.string.no_habits'))
          .id('automation_empty')
          .fontSize(Type.body)
          .fontColor(AppColors.textSecondary)
          .width('100%')
          .textAlign(TextAlign.Center)
          .constraintSize({ minHeight: Space.xxl })
      } else {
        Text($r('app.string.habit'))
          .fontSize(Type.caption)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppColors.textSecondary)
          .width('100%')
        this.habitRows()
        Text($r('app.string.action'))
          .fontSize(Type.caption)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppColors.textSecondary)
          .width('100%')
        this.actionRows()
        Text(this.blurb())
          .id('automation_blurb')
          .fontSize(Type.body)
          .fontColor(AppColors.textPrimary)
          .width('100%')
          .constraintSize({ minHeight: Space.xl })
        SecondaryButton({
          label: $r('app.string.run'),
          eid: 'automation_run',
          onTap: () => { this.run(); }
        })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    ContentDialog({
      shown: this.shown,
      title: $r('app.string.automation'),
      confirmLabel: $r('app.string.save'),
      confirmId: 'automation_save',
      cancelLabel: $r('app.string.kit_close'),
      cancelId: 'automation_close',
      eid: 'automation_dialog',
      onConfirm: () => { this.save(); },
      onClose: () => { this.onClose(); },
      content: () => { this.body(); }
    })
  }
}

/**
 * The Settings screen's own dialogs, always in the page's Stack and shown by the page's flags: the widget-opacity
 * picker, the shared text-setting dialog and the automation editor.
 */
@ComponentV2
export struct SettingsOverlays {
  @Param widgetOpacityShown: boolean = false;
  @Param widgetOpacity: number = 255;
  @Param textSettingShown: boolean = false;
  @Param textSettingTitle: ResourceStr = '';
  @Param textSettingValue: string = '';
  @Param automationShown: boolean = false;
  @Event onPickOpacity: (value: number) => void = (value: number) => {};
  @Event onCloseOpacity: () => void = () => {};
  @Event onTextValue: (value: string) => void = (value: string) => {};
  @Event onSaveText: () => void = () => {};
  @Event onCloseText: () => void = () => {};
  @Event onCloseAutomation: () => void = () => {};

  @Builder
  opacityContent() {
    WidgetOpacityPicker({
      selected: this.widgetOpacity,
      onPick: (value: number) => { this.onPickOpacity(value); }
    })
  }

  @Builder
  textContent() {
    TextField({
      text: this.textSettingValue,
      eid: 'text_setting_value',
      onChange: (value: string) => { this.onTextValue(value); }
    })
  }

  build() {
    Column() {
      ContentDialog({
        shown: this.widgetOpacityShown,
        title: $r('app.string.widget_opacity_title'),
        showCancel: false,
        eid: 'widget_opacity_picker',
        content: () => { this.opacityContent(); },
        onClose: () => { this.onCloseOpacity(); }
      })
      ContentDialog({
        shown: this.textSettingShown,
        title: this.textSettingTitle,
        confirmLabel: $r('app.string.save'),
        confirmId: 'save_text_setting',
        cancelId: 'cancel_text_setting',
        eid: 'text_setting_dialog',
        content: () => { this.textContent(); },
        onConfirm: () => { this.onSaveText(); },
        onClose: () => { this.onCloseText(); }
      })
      AutomationDialog({
        shown: this.automationShown,
        onClose: () => { this.onCloseAutomation(); }
      })
    }
    .width(0)
    .height(0)
  }
}
