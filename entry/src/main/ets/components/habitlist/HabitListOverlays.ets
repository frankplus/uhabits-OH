// The overlays the habit list opens: the overflow menu, the selection menu, and the filter, sort, colour and
// habit-type dialogs. Kept out of the page so the page stays readable; the page owns the state and the actions.
import { AppColors, Space } from '../../theme/Theme';
import { BottomSheet, ChoiceRow, ContentDialog, ListRow, TextField, ToggleRow } from '../../kit/Kit';
import { ColorPickerGrid } from '../edithabit/Pickers';
import { HabitTypeCard } from './HabitTypeCard';
import { NO, YES_MANUAL } from '../../common/HabitMath';

@ComponentV2
export struct HabitListOverlays {
  @Param menuShown: boolean = false;
  @Param filterMenuShown: boolean = false;
  @Param selectionMenuShown: boolean = false;
  @Param filterShown: boolean = false;
  @Param sortShown: boolean = false;
  @Param colorShown: boolean = false;
  @Param typeDialogShown: boolean = false;
  @Param hideArchived: boolean = false;
  @Param hideCompleted: boolean = false;
  @Param sortOrder: string = 'manual';
  @Param sortLabel: ResourceStr = '';
  @Param themeDark: boolean = false;
  @Param hasActive: boolean = false;
  @Param hasArchived: boolean = false;
  @Param developer: boolean = false;
  @Param checkShown: boolean = false;
  @Param numberShown: boolean = false;
  @Param activeName: string = '';
  @Param entryValue: number = -1;
  @Param entryNote: string = '';
  @Param entryNumber: string = '';
  @Event onCloseMenu: () => void = () => {};
  @Event onCloseFilterMenu: () => void = () => {};
  @Event onOpenFilter: () => void = () => {};
  @Event onOpenSort: () => void = () => {};
  @Event onOpenSettings: () => void = () => {};
  @Event onOpenHelpFaq: () => void = () => {};
  @Event onOpenAbout: () => void = () => {};
  @Event onNightMode: (isOn: boolean) => void = (isOn: boolean) => {};
  @Event onCloseSelectionMenu: () => void = () => {};
  @Event onArchive: () => void = () => {};
  @Event onUnarchive: () => void = () => {};
  @Event onNotify: () => void = () => {};
  @Event onOpenDelete: () => void = () => {};
  @Event onCloseFilter: () => void = () => {};
  @Event onToggleFilter: (hideArchived: boolean, hideCompleted: boolean) => void =
    (hideArchived: boolean, hideCompleted: boolean) => {};
  @Event onCloseSort: () => void = () => {};
  @Event onPickSort: (order: string) => void = (order: string) => {};
  @Event onCloseColor: () => void = () => {};
  @Event onPickColor: (index: number) => void = (index: number) => {};
  @Event onCloseType: () => void = () => {};
  @Event onPickYesNo: () => void = () => {};
  @Event onPickMeasurable: () => void = () => {};
  @Event onCloseCheck: () => void = () => {};
  @Event onConfirmCheck: () => void = () => {};
  @Event onEntryYes: () => void = () => {};
  @Event onEntryNo: () => void = () => {};
  @Event onEntryNoteChange: (value: string) => void = (value: string) => {};
  @Event onCloseNumber: () => void = () => {};
  @Event onConfirmNumber: () => void = () => {};
  @Event onEntryNumberChange: (value: string) => void = (value: string) => {};
  @Event onEntryNumberNoteChange: (value: string) => void = (value: string) => {};

  @Builder
  checkContent() {
    Column({ space: Space.s }) {
      ChoiceRow({ title: $r('app.string.yes'), selected: this.entryValue === YES_MANUAL, eid: 'entry_yes', onTap: () => {
        this.onEntryYes();
      } })
      ChoiceRow({ title: $r('app.string.no'), selected: this.entryValue === NO, eid: 'entry_no', onTap: () => {
        this.onEntryNo();
      } })
      TextField({ label: $r('app.string.notes'), text: this.entryNote, eid: 'entry_note', onChange: (value: string) => {
        this.onEntryNoteChange(value);
      } })
    }
  }

  @Builder
  numberContent() {
    Column({ space: Space.m }) {
      TextField({ label: $r('app.string.value'), text: this.entryNumber, eid: 'number_value', onChange: (value: string) => {
        this.onEntryNumberChange(value);
      } })
      TextField({ label: $r('app.string.notes'), text: this.entryNote, eid: 'number_note', onChange: (value: string) => {
        this.onEntryNumberNoteChange(value);
      } })
    }
  }

  @Builder
  menuContent() {
    Column() {
      ListRow({ title: $r('app.string.filter'), eid: 'menu_filter', chevron: true, onTap: () => {
        this.onOpenFilter();
      } })
      Divider().color(AppColors.divider).margin({ left: Space.l })
      ListRow({
        title: $r('app.string.sort'),
        subtitle: this.sortLabel,
        eid: 'menu_sort',
        subtitleId: 'menu_sort_value',
        chevron: true,
        onTap: () => {
          this.onOpenSort();
        }
      })
      Divider().color(AppColors.divider).margin({ left: Space.l })
      ListRow({ title: $r('app.string.action_settings'), eid: 'menu_settings', onTap: () => {
        this.onOpenSettings();
      } })
      Divider().color(AppColors.divider).margin({ left: Space.l })
      ListRow({ title: $r('app.string.settings_help_faq_title'), eid: 'menu_help_faq', onTap: () => {
        this.onOpenHelpFaq();
      } })
      Divider().color(AppColors.divider).margin({ left: Space.l })
      ListRow({ title: $r('app.string.settings_about_row'), eid: 'menu_about', onTap: () => {
        this.onOpenAbout();
      } })
      Divider().color(AppColors.divider).margin({ left: Space.l })
      ToggleRow({ title: $r('app.string.night_mode'), eid: 'menu_night_mode', isOn: this.themeDark, onChange: (isOn: boolean) => {
        this.onNightMode(isOn);
      } })
    }
    .width('100%')
  }

  @Builder
  selectionMenuContent() {
    Column() {
      if (this.hasActive) {
        ListRow({ title: $r('app.string.archive'), eid: 'selection_archive', onTap: () => {
          this.onArchive();
        } })
      }
      if (this.hasArchived) {
        ListRow({ title: $r('app.string.unarchive'), eid: 'selection_unarchive', onTap: () => {
          this.onUnarchive();
        } })
      }
      Divider().color(AppColors.divider).margin({ left: Space.l })
      if (this.developer) {
        ListRow({ title: $r('app.string.reminder'), eid: 'menu_notify', onTap: () => {
          this.onNotify();
        } })
        Divider().color(AppColors.divider).margin({ left: Space.l })
      }
      ListRow({ title: $r('app.string.delete'), eid: 'selection_delete', onTap: () => {
        this.onOpenDelete();
      } })
    }
    .width('100%')
  }

  @Builder
  filterContent() {
    Column() {
      ToggleRow({
        title: $r('app.string.hide_archived'),
        eid: 'filter_hide_archived',
        isOn: this.hideArchived,
        onChange: (isOn: boolean) => {
          this.onToggleFilter(isOn, this.hideCompleted);
        }
      })
      Divider().color(AppColors.divider).margin({ left: Space.l })
      ToggleRow({
        title: $r('app.string.hide_completed'),
        eid: 'filter_hide_completed',
        isOn: this.hideCompleted,
        onChange: (isOn: boolean) => {
          this.onToggleFilter(this.hideArchived, isOn);
        }
      })
    }
    .width('100%')
  }

  @Builder
  sortContent() {
    Column() {
      ChoiceRow({ title: $r('app.string.manually'), selected: this.sortOrder === 'manual', eid: 'sort_manual', onTap: () => {
        this.onPickSort('manual');
      } })
      ChoiceRow({ title: $r('app.string.by_name'), selected: this.sortOrder === 'name', eid: 'sort_name', onTap: () => {
        this.onPickSort('name');
      } })
      ChoiceRow({ title: $r('app.string.by_color'), selected: this.sortOrder === 'color', eid: 'sort_color', onTap: () => {
        this.onPickSort('color');
      } })
      ChoiceRow({ title: $r('app.string.by_score'), selected: this.sortOrder === 'score', eid: 'sort_score', onTap: () => {
        this.onPickSort('score');
      } })
      ChoiceRow({ title: $r('app.string.by_status'), selected: this.sortOrder === 'status', eid: 'sort_status', onTap: () => {
        this.onPickSort('status');
      } })
    }
    .width('100%')
  }

  @Builder
  colorContent() {
    ColorPickerGrid({
      selected: 11,
      onPick: (index: number) => {
        this.onPickColor(index);
      }
    })
  }

  @Builder
  typeContent() {
    Column({ space: Space.s }) {
      HabitTypeCard({
        title: $r('app.string.yes_or_no'),
        example: $r('app.string.yes_or_no_example'),
        eid: 'habit_type_yes_no',
        onTap: () => {
          this.onPickYesNo();
        }
      })
      HabitTypeCard({
        title: $r('app.string.measurable'),
        example: $r('app.string.measurable_example'),
        eid: 'habit_type_measurable',
        onTap: () => {
          this.onPickMeasurable();
        }
      })
    }
    .width('100%')
  }

  @Builder
  filterMenuContent() {
    Column() {
      ListRow({ title: $r('app.string.filter'), eid: 'app_filter_filter', onTap: () => {
        this.onOpenFilter();
      } })
      Divider().color(AppColors.divider).margin({ left: Space.l })
      ListRow({ title: $r('app.string.sort'), eid: 'app_filter_sort', onTap: () => {
        this.onOpenSort();
      } })
    }
    .width('100%')
  }

  build() {
    Column() {
      BottomSheet({
        shown: this.filterMenuShown,
        eid: 'app_filter_menu',
        onClose: () => this.onCloseFilterMenu(),
        content: () => { this.filterMenuContent(); }
      })
      BottomSheet({
        shown: this.menuShown,
        eid: 'habit_menu',
        onClose: () => this.onCloseMenu(),
        content: () => { this.menuContent(); }
      })
      BottomSheet({
        shown: this.selectionMenuShown,
        eid: 'selection_menu',
        onClose: () => this.onCloseSelectionMenu(),
        content: () => { this.selectionMenuContent(); }
      })
      ContentDialog({
        shown: this.filterShown,
        title: $r('app.string.filter'),
        confirmLabel: $r('app.string.done'),
        confirmId: 'filter_done',
        showCancel: false,
        eid: 'filter_dialog',
        content: () => { this.filterContent(); },
        onConfirm: () => this.onCloseFilter(),
        onClose: () => this.onCloseFilter()
      })
      ContentDialog({
        shown: this.sortShown,
        title: $r('app.string.sort'),
        showCancel: false,
        eid: 'sort_dialog',
        content: () => { this.sortContent(); },
        onClose: () => this.onCloseSort()
      })
      ContentDialog({
        shown: this.colorShown,
        title: $r('app.string.change_color'),
        showCancel: false,
        eid: 'color_picker',
        content: () => { this.colorContent(); },
        onClose: () => this.onCloseColor()
      })
      ContentDialog({
        shown: this.typeDialogShown,
        eid: 'habit_type_dialog',
        content: () => { this.typeContent(); },
        onClose: () => this.onCloseType()
      })
      ContentDialog({
        shown: this.checkShown,
        title: this.activeName,
        confirmLabel: $r('app.string.save'),
        confirmId: 'save_entry',
        eid: 'checkmark_dialog',
        content: () => { this.checkContent(); },
        onConfirm: () => this.onConfirmCheck(),
        onClose: () => this.onCloseCheck()
      })
      ContentDialog({
        shown: this.numberShown,
        title: this.activeName,
        confirmLabel: $r('app.string.save'),
        confirmId: 'save_number',
        eid: 'number_dialog',
        content: () => { this.numberContent(); },
        onConfirm: () => this.onConfirmNumber(),
        onClose: () => this.onCloseNumber()
      })
    }
    .width(0)
    .height(0)
  }
}
