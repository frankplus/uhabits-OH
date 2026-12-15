// Screen "EditHabit": Create or edit a yes/no or measurable habit with name, question, notes, color, frequency,
// reminder fields, and measurable unit and target.
// Keep the root id 'page_EditHabit', the pathStack consumer and this frame (Stack > Column > AppBar, then
// the content): the factory's walker and the navigation host rely on them. A floating button and the kit's
// overlay parts (ConfirmDialog, ContentDialog, BottomSheet, NavDrawer) go last in the Stack.
// Push other screens with this.pathStack.pushPathByName(<name>, <string param>).
import { AppColors, Space } from '../theme/Theme';
import { AppBar, ChoiceRow, ContentDialog, PrimaryButton, Snackbar, TextField } from '../kit/Kit';
import { Habit } from '../model/Habit';
import { HabitStore } from '../model/HabitStore';
import { ColorField, PickerRow, ReminderFields } from '../components/edithabit/FormRows';
import { ColorPickerGrid, FrequencyPicker, WeekdayPicker } from '../components/edithabit/Pickers';
import { formatNumber } from '../common/Palette';

@ComponentV2
export struct EditHabitPage {
  @Consumer('pathStack') pathStack: NavPathStack = new NavPathStack();
  @Local routeParam: string = '';
  @Local habitId: number = 0;
  /** 0: yes/no, 1: measurable. */
  @Local habitType: number = 0;
  @Local name: string = '';
  @Local question: string = '';
  @Local notes: string = '';
  @Local unit: string = '';
  @Local targetText: string = '';
  @Local targetType: number = 0;
  @Local colorIndex: number = 11;
  @Local freqNum: number = 1;
  @Local freqDen: number = 1;
  @Local customNum: string = '';
  @Local customDen: string = '';
  @Local reminderHour: number = -1;
  @Local reminderMinute: number = -1;
  @Local reminderDays: number = 127;
  @Local nameInvalid: boolean = false;
  @Local targetInvalid: boolean = false;
  @Local saving: boolean = false;
  @Local colorShown: boolean = false;
  @Local frequencyShown: boolean = false;
  @Local targetTypeShown: boolean = false;
  @Local daysShown: boolean = false;
  @Local errorShown: boolean = false;
  @Local errorText: ResourceStr = '';
  private store: HabitStore = HabitStore.getInstance();
  private original: Habit | null = null;

  /**
   * The route parameter is a habit id when it names a habit already saved; otherwise it is the type of a new habit
   * (0 yes/no, 1 measurable), which is how HabitList's type dialog opens this screen.
   */
  private async load(): Promise<void> {
    if (this.routeParam.startsWith('new:')) {
      this.habitType = this.routeParam === 'new:1' ? 1 : 0;
      return;
    }
    const parsed = this.routeParam.length > 0 ? Number(this.routeParam) : -1;
    if (Number.isInteger(parsed) && parsed > 0) {
      try {
        const habit = await this.store.getHabit(parsed);
        this.original = Habit.fromJSON(habit.toJSON());
        this.applyHabit(habit);
        return;
      } catch (err) {
        if (parsed > 1) {
          this.errorText = $r('app.string.could_not_load');
          this.errorShown = true;
          return;
        }
      }
    }
    this.habitId = 0;
    this.habitType = parsed === 1 ? 1 : 0;
  }

  private applyHabit(habit: Habit): void {
    this.habitId = habit.id;
    this.habitType = habit.type;
    this.name = habit.name;
    this.question = habit.question;
    this.notes = habit.description;
    this.unit = habit.unit;
    this.targetText = formatNumber(habit.targetValue);
    this.targetType = habit.targetType;
    this.colorIndex = habit.color;
    this.freqNum = habit.freqNum;
    this.freqDen = habit.freqDen;
    this.reminderHour = habit.reminderHour;
    this.reminderMinute = habit.reminderMinute;
    this.reminderDays = habit.reminderDays;
  }

  private async save(): Promise<void> {
    this.errorShown = false;
    this.nameInvalid = this.name.trim().length === 0;
    this.targetInvalid = this.habitType === 1 && this.targetText.trim().length === 0;
    if (this.nameInvalid || this.targetInvalid) {
      return;
    }
    this.saving = true;
    try {
      const habit = this.original !== null ? Habit.fromJSON(this.original.toJSON()) : new Habit();
      habit.name = this.name.trim();
      habit.question = this.question.trim();
      habit.description = this.notes.trim();
      habit.color = this.colorIndex;
      habit.freqNum = this.freqNum;
      habit.freqDen = this.freqDen;
      habit.type = this.habitType;
      habit.reminderHour = this.reminderHour;
      habit.reminderMinute = this.reminderMinute;
      habit.reminderDays = this.reminderDays;
      if (this.habitType === 1) {
        const target = Number(this.targetText);
        habit.targetValue = Number.isFinite(target) ? target : 0;
        habit.targetType = this.targetType;
        habit.unit = this.unit.trim();
      } else {
        habit.targetValue = 0;
        habit.targetType = 0;
        habit.unit = '';
      }
      await this.store.saveHabit(habit);
      this.getUIContext().getFocusController().clearFocus();
      this.saving = false;
      this.pathStack.pop();
    } catch (err) {
      this.saving = false;
      this.errorText = $r('app.string.could_not_save');
      this.errorShown = true;
    }
  }

  private frequencyLabel(): ResourceStr {
    if (this.freqNum === 1 && (this.freqDen === 30 || this.freqDen === 31)) {
      return $r('app.string.every_month');
    }
    if (this.freqDen === 30 || this.freqDen === 31) {
      return $r('app.string.x_times_per_month', this.freqNum);
    }
    if (this.freqNum === 1 && this.freqDen === 1) {
      return $r('app.string.every_day');
    }
    if (this.freqNum === 1 && this.freqDen === 7) {
      return $r('app.string.every_week');
    }
    if (this.freqNum === 1) {
      return $r('app.string.every_x_days', this.freqDen);
    }
    if (this.freqDen === 7) {
      return $r('app.string.x_times_per_week', this.freqNum);
    }
    return $r('app.string.x_times_per_y_days', this.freqNum, this.freqDen);
  }

  /**
   * Opens the schedule picker, carrying the habit's schedule into the arbitrary form unless it is one of the presets
   * the picker offers with one tap.
   */
  private openFrequency(): void {
    const preset = (this.freqNum === 1 && (this.freqDen === 1 || this.freqDen === 2 || this.freqDen === 3)) ||
      (this.freqNum === 3 && this.freqDen === 7) ||
      (this.freqNum === 10 && (this.freqDen === 30 || this.freqDen === 31));
    this.customNum = preset ? '' : `${this.freqNum}`;
    this.customDen = preset ? '' : `${this.freqDen}`;
    this.frequencyShown = true;
  }

  /**
   * The arbitrary form's Save: N times in M days, or the original's fallback to a daily schedule when the pair is
   * impossible (a numerator below 1, or not below the denominator).
   */
  private applyCustomFrequency(): void {
    const num = Number(this.customNum);
    const den = Number(this.customDen);
    if (!Number.isInteger(num) || !Number.isInteger(den) || num < 1 || den < 2 || num >= den) {
      this.freqNum = 1;
      this.freqDen = 1;
    } else {
      this.freqNum = num;
      this.freqDen = den;
    }
    this.getUIContext().getFocusController().clearFocus();
    this.frequencyShown = false;
  }

  private pickReminderTime(): void {
    const selected = new Date();
    selected.setHours(this.reminderHour >= 0 ? this.reminderHour : 8);
    selected.setMinutes(this.reminderMinute >= 0 ? this.reminderMinute : 0);
    selected.setSeconds(0);
    selected.setMilliseconds(0);
    this.getUIContext().showTimePickerDialog({
      selected: selected,
      useMilitaryTime: true,
      onAccept: (value: TimePickerResult) => {
        this.reminderHour = value.hour;
        this.reminderMinute = value.minute;
      }
    });
  }

  @Builder
  nameField() {
    TextField({
      label: $r('app.string.name'),
      text: this.name,
      placeholder: this.habitType === 1 ? $r('app.string.measurable_short_example') : $r('app.string.yes_or_no_short_example'),
      error: this.nameInvalid ? $r('app.string.validation_cannot_be_blank') : '',
      errorId: 'habit_name_error',
      eid: 'habit_name',
      onChange: (value: string) => { this.name = value; this.nameInvalid = false; }
    })
  }

  @Builder
  questionField() {
    TextField({
      label: $r('app.string.question'),
      text: this.question,
      placeholder: this.habitType === 1 ? $r('app.string.measurable_question_example') : $r('app.string.example_question_boolean'),
      eid: 'habit_question',
      onChange: (value: string) => { this.question = value; }
    })
  }

  @Builder
  unitField() {
    TextField({
      label: $r('app.string.unit'),
      text: this.unit,
      placeholder: $r('app.string.measurable_units_example'),
      eid: 'habit_unit',
      onChange: (value: string) => { this.unit = value; }
    })
  }

  @Builder
  targetField() {
    TextField({
      label: $r('app.string.target'),
      text: this.targetText,
      placeholder: $r('app.string.example_target'),
      inputType: InputType.NUMBER_DECIMAL,
      error: this.targetInvalid ? $r('app.string.validation_cannot_be_blank') : '',
      errorId: 'habit_target_error',
      eid: 'habit_target',
      onChange: (value: string) => { this.targetText = value; this.targetInvalid = false; }
    })
  }

  @Builder
  notesField() {
    TextField({
      label: $r('app.string.notes'),
      text: this.notes,
      placeholder: $r('app.string.example_notes'),
      eid: 'habit_notes',
      onChange: (value: string) => { this.notes = value; }
    })
  }

  @Builder
  colorPickerContent() {
    ColorPickerGrid({
      selected: this.colorIndex,
      onPick: (index: number) => {
        this.colorIndex = index;
        this.colorShown = false;
      }
    })
  }

  @Builder
  frequencyContent() {
    FrequencyPicker({
      num: this.freqNum,
      den: this.freqDen,
      customNum: this.customNum,
      customDen: this.customDen,
      onPick: (num: number, den: number) => {
        this.freqNum = num;
        this.freqDen = den;
        this.frequencyShown = false;
      },
      onCustomNum: (value: string) => {
        this.customNum = value;
      },
      onCustomDen: (value: string) => {
        this.customDen = value;
      }
    })
  }

  @Builder
  barActions() {
    PrimaryButton({
      label: $r('app.string.save'),
      eid: 'save_habit',
      fill: false,
      busy: this.saving,
      onTap: () => {
        this.save();
      }
    })
  }

  @Builder
  targetTypeContent() {
    Column() {
      ChoiceRow({
        title: $r('app.string.target_type_at_least'),
        selected: this.targetType === 0,
        eid: 'target_at_least',
        onTap: () => {
          this.targetType = 0;
          this.targetTypeShown = false;
        }
      })
      ChoiceRow({
        title: $r('app.string.target_type_at_most'),
        selected: this.targetType === 1,
        eid: 'target_at_most',
        onTap: () => {
          this.targetType = 1;
          this.targetTypeShown = false;
        }
      })
    }
    .width('100%')
  }

  @Builder
  weekdayContent() {
    WeekdayPicker({
      days: this.reminderDays,
      onToggle: (days: number) => {
        this.reminderDays = days;
      }
    })
  }

  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.BottomEnd }) {
        Column() {
          AppBar({
            title: this.habitId > 0 ? $r('app.string.edit_habit') : $r('app.string.title_EditHabit'),
            onBack: () => {
              this.pathStack.pop();
            },
            actions: () => {
              this.barActions();
            }
          })
          Scroll() {
            Column({ space: Space.l }) {
              Row({ space: Space.m }) {
                Column() {
                  this.nameField()
                }
                .layoutWeight(1)
                ColorField({
                  selected: this.colorIndex,
                  onTap: () => {
                    this.colorShown = true;
                  }
                })
              }
              .width('100%')
              .alignItems(VerticalAlign.Top)
              this.questionField()
              if (this.habitType === 1) {
                this.unitField()
                this.targetField()
              }
              PickerRow({
                label: $r('app.string.frequency'),
                value: this.frequencyLabel(),
                valueId: 'habit_frequency',
                onTap: () => {
                  this.openFrequency();
                }
              })
              if (this.habitType === 1) {
                PickerRow({
                  label: $r('app.string.target_type'),
                  value: this.targetType === 1 ? $r('app.string.target_type_at_most') : $r('app.string.target_type_at_least'),
                  valueId: 'habit_target_type',
                  onTap: () => {
                    this.targetTypeShown = true;
                  }
                })
              }
              ReminderFields({
                hour: this.reminderHour,
                minute: this.reminderMinute,
                days: this.reminderDays,
                onPickTime: () => {
                  this.pickReminderTime();
                },
                onPickDays: () => {
                  this.daysShown = true;
                },
                onClear: () => {
                  this.reminderHour = -1;
                  this.reminderMinute = -1;
                  this.reminderDays = 127;
                }
              })
              this.notesField()
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .padding(Space.l)
          }
          .width('100%')
          .layoutWeight(1)
          .align(Alignment.Top)
          .scrollBar(BarState.Auto)
          .id('habit_form')
        }
        .width('100%')
        .height('100%')
        ContentDialog({
          shown: this.colorShown,
          title: $r('app.string.change_color'),
          showCancel: false,
          eid: 'color_picker',
          content: () => {
            this.colorPickerContent();
          },
          onClose: () => {
            this.colorShown = false;
          }
        })
        ContentDialog({
          shown: this.frequencyShown,
          confirmLabel: $r('app.string.save'),
          confirmId: 'save_frequency',
          eid: 'frequency_picker',
          content: () => {
            this.frequencyContent();
          },
          onConfirm: () => {
            this.applyCustomFrequency();
          },
          onClose: () => {
            this.frequencyShown = false;
          }
        })
        ContentDialog({
          shown: this.targetTypeShown,
          showCancel: false,
          eid: 'target_type_picker',
          content: () => {
            this.targetTypeContent();
          },
          onClose: () => {
            this.targetTypeShown = false;
          }
        })
        ContentDialog({
          shown: this.daysShown,
          title: $r('app.string.select_weekdays'),
          confirmLabel: $r('app.string.yes'),
          eid: 'weekday_picker',
          content: () => {
            this.weekdayContent();
          },
          onConfirm: () => {
            this.daysShown = false;
          },
          onClose: () => {
            this.daysShown = false;
          }
        })
        if (this.errorShown) {
          Snackbar({ message: this.errorText, eid: 'edit_habit_error', lifted: false })
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor(AppColors.background)
    }
    .hideTitleBar(true)
    .id('page_EditHabit')
    .onReady((ctx: NavDestinationContext) => {
      this.routeParam = (ctx.pathInfo.param as string) ?? '';
      this.load();
    })
  }
}