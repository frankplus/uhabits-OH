// Parts of the Settings screen: the section headings (the kit's SectionHeader carries no id, and the spec names
// these), the first-weekday picker that fills its dialog, and the reminder notification controls.
import { AppColors, Space, Type } from '../../theme/Theme';
import { ChoiceRow, ListRow, ToggleRow } from '../../kit/Kit';

/**
 * The heading above a group of settings rows. The kit's SectionHeader takes only a title and no id; the spec names
 * these headings, so this is the same text and colour with an id of its own.
 */
@ComponentV2
export struct SettingsSectionHeader {
  @Param title: ResourceStr = '';
  @Param eid: string = '';

  build() {
    Text(this.title)
      .id(this.eid)
      .fontSize(Type.caption)
      .fontWeight(FontWeight.Medium)
      .fontColor(AppColors.textSecondary)
      .width('100%')
      .padding({ left: Space.l, right: Space.l, top: Space.l, bottom: Space.s })
  }
}

/** The first weekday, one ChoiceRow per day, Monday (0) to Sunday (6). A pick hands the index to the page. */
@ComponentV2
export struct FirstWeekdayPicker {
  @Param selected: number = 0;
  @Event onPick: (index: number) => void = (index: number) => {
  };

  build() {
    Column() {
      ChoiceRow({
        title: $r('app.string.weekday_monday'),
        selected: this.selected === 0,
        eid: 'first_weekday_monday',
        onTap: () => { this.onPick(0); }
      })
      ChoiceRow({
        title: $r('app.string.weekday_tuesday'),
        selected: this.selected === 1,
        eid: 'first_weekday_tuesday',
        onTap: () => { this.onPick(1); }
      })
      ChoiceRow({
        title: $r('app.string.weekday_wednesday'),
        selected: this.selected === 2,
        eid: 'first_weekday_wednesday',
        onTap: () => { this.onPick(2); }
      })
      ChoiceRow({
        title: $r('app.string.weekday_thursday'),
        selected: this.selected === 3,
        eid: 'first_weekday_thursday',
        onTap: () => { this.onPick(3); }
      })
      ChoiceRow({
        title: $r('app.string.weekday_friday'),
        selected: this.selected === 4,
        eid: 'first_weekday_friday',
        onTap: () => { this.onPick(4); }
      })
      ChoiceRow({
        title: $r('app.string.weekday_saturday'),
        selected: this.selected === 5,
        eid: 'first_weekday_saturday',
        onTap: () => { this.onPick(5); }
      })
      ChoiceRow({
        title: $r('app.string.weekday_sunday'),
        selected: this.selected === 6,
        eid: 'first_weekday_sunday',
        onTap: () => { this.onPick(6); }
      })
    }
    .width('100%')
  }
}

/**
 * The reminder notification controls inside the customize dialog: whether the app may post notifications, the row
 * that asks the system for the grant, the switch over the reminder channel and the row into the system settings.
 */
@ComponentV2
export struct NotificationPanel {
  @Param notificationsEnabled: boolean = false;
  @Param slotOn: boolean = true;
  @Event onAllow: () => void = () => {
  };
  @Event onSlotChange: (isOn: boolean) => void = (isOn: boolean) => {
  };
  @Event onOpenSystemSettings: () => void = () => {
  };

  build() {
    Column({ space: Space.m }) {
      Text(this.notificationsEnabled ? $r('app.string.notification_allowed') : $r('app.string.notification_blocked'))
        .id('notification_state')
        .fontSize(Type.secondary)
        .fontColor(AppColors.textSecondary)
        .width('100%')
        .constraintSize({ minHeight: Space.xl })
      ListRow({
        title: $r('app.string.notification_allow_title'),
        eid: 'notification_allow',
        onTap: () => { this.onAllow(); }
      })
      ToggleRow({
        title: $r('app.string.notification_slot_title'),
        subtitle: $r('app.string.notification_slot_description'),
        isOn: this.slotOn,
        eid: 'notification_slot',
        onChange: (isOn: boolean) => { this.onSlotChange(isOn); }
      })
      ListRow({
        title: $r('app.string.notification_system_settings_title'),
        chevron: true,
        eid: 'notification_system_settings',
        onTap: () => { this.onOpenSystemSettings(); }
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}
