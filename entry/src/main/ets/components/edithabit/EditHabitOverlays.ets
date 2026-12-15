// The dialogs EditHabit opens: the habit colour palette, the schedule, the target type, the reminder weekdays and
// the reminder time. Kept out of the page so the page stays readable; the page owns the state and the actions.
import { AppColors, Space } from '../../theme/Theme';
import { ChoiceRow, ContentDialog } from '../../kit/Kit';
import { ColorPickerGrid, FrequencyPicker, WeekdayPicker } from './Pickers';
import { ReminderTimeFields } from './FormRows';

@ComponentV2
export struct EditHabitOverlays {
  @Param colorShown: boolean = false;
  @Param frequencyShown: boolean = false;
  @Param targetTypeShown: boolean = false;
  @Param daysShown: boolean = false;
  @Param timeShown: boolean = false;
  @Param colorIndex: number = 11;
  @Param freqNum: number = 1;
  @Param freqDen: number = 1;
  @Param customNum: string = '';
  @Param customDen: string = '';
  @Param targetType: number = 0;
  @Param reminderDays: number = 127;
  @Param reminderHourText: string = '';
  @Param reminderMinuteText: string = '';
  @Event onCloseColor: () => void = () => {
  };
  @Event onPickColor: (index: number) => void = (index: number) => {
  };
  @Event onCloseFrequency: () => void = () => {
  };
  @Event onPickFrequency: (num: number, den: number) => void = (num: number, den: number) => {
  };
  @Event onCustomNum: (value: string) => void = (value: string) => {
  };
  @Event onCustomDen: (value: string) => void = (value: string) => {
  };
  @Event onSaveFrequency: () => void = () => {
  };
  @Event onCloseTargetType: () => void = () => {
  };
  @Event onPickTargetType: (type: number) => void = (type: number) => {
  };
  @Event onCloseDays: () => void = () => {
  };
  @Event onToggleDays: (days: number) => void = (days: number) => {
  };
  @Event onSaveDays: () => void = () => {
  };
  @Event onCloseTime: () => void = () => {
  };
  @Event onHour: (value: string) => void = (value: string) => {
  };
  @Event onMinute: (value: string) => void = (value: string) => {
  };
  @Event onSaveTime: () => void = () => {
  };

  @Builder
  colorContent() {
    ColorPickerGrid({
      selected: this.colorIndex,
      onPick: (index: number) => {
        this.onPickColor(index);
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
        this.onPickFrequency(num, den);
      },
      onCustomNum: (value: string) => {
        this.onCustomNum(value);
      },
      onCustomDen: (value: string) => {
        this.onCustomDen(value);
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
          this.onPickTargetType(0);
        }
      })
      ChoiceRow({
        title: $r('app.string.target_type_at_most'),
        selected: this.targetType === 1,
        eid: 'target_at_most',
        onTap: () => {
          this.onPickTargetType(1);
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
        this.onToggleDays(days);
      }
    })
  }

  @Builder
  reminderTimeContent() {
    ReminderTimeFields({
      hourText: this.reminderHourText,
      minuteText: this.reminderMinuteText,
      onHour: (value: string) => {
        this.onHour(value);
      },
      onMinute: (value: string) => {
        this.onMinute(value);
      }
    })
  }

  build() {
    Column() {
      ContentDialog({
        shown: this.colorShown,
        title: $r('app.string.change_color'),
        showCancel: false,
        eid: 'color_picker',
        content: () => {
          this.colorContent();
        },
        onClose: () => this.onCloseColor()
      })
      ContentDialog({
        shown: this.frequencyShown,
        confirmLabel: $r('app.string.save'),
        confirmId: 'save_frequency',
        eid: 'frequency_picker',
        content: () => {
          this.frequencyContent();
        },
        onConfirm: () => this.onSaveFrequency(),
        onClose: () => this.onCloseFrequency()
      })
      ContentDialog({
        shown: this.targetTypeShown,
        showCancel: false,
        eid: 'target_type_picker',
        content: () => {
          this.targetTypeContent();
        },
        onClose: () => this.onCloseTargetType()
      })
      ContentDialog({
        shown: this.daysShown,
        title: $r('app.string.select_weekdays'),
        confirmLabel: $r('app.string.yes'),
        eid: 'weekday_picker',
        content: () => {
          this.weekdayContent();
        },
        onConfirm: () => this.onSaveDays(),
        onClose: () => this.onCloseDays()
      })
      ContentDialog({
        shown: this.timeShown,
        confirmLabel: $r('app.string.save'),
        confirmId: 'save_reminder_time',
        eid: 'reminder_time_dialog',
        content: () => {
          this.reminderTimeContent();
        },
        onConfirm: () => this.onSaveTime(),
        onClose: () => this.onCloseTime()
      })
    }
    .width(0)
    .height(0)
  }
}
