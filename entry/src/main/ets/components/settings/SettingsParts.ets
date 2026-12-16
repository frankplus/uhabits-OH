// Parts of the Settings screen: the section headings (the kit's SectionHeader carries no id, and the spec names
// these), the first-weekday picker that fills its dialog, the reminder notification controls and the value row the
// Development fields are shown in.
import { AppColors, Size, Space, Type } from '../../theme/Theme';
import { ChoiceRow, Icons, ListRow, ToggleRow } from '../../kit/Kit';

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
        subtitle: $r('app.string.notification_allow_hint'),
        chevron: true,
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

/**
 * A settings row whose value is the stored text and whose own Text carries the spec's id, so a flow that matches that
 * id and reads its text finds both on the same node; a tap anywhere on the row opens the editor. The value Text is
 * drawn even when the stored value is empty (the kit's ListRow leaves an empty value out, and the row would then have
 * no node to tap), kept at a real height so the device's layout keeps it.
 */
@ComponentV2
export struct SettingsValueRow {
  @Param title: ResourceStr = '';
  @Param value: string = '';
  @Param rowId: string = '';
  @Param valueId: string = '';
  @Event onTap: () => void = () => {
  };

  build() {
    Row({ space: Space.s }) {
      Text(this.title)
        .fontSize(Type.body)
        .fontColor(AppColors.textPrimary)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Text(this.value)
        .id(this.valueId)
        .fontSize(Type.secondary)
        .fontColor(AppColors.textSecondary)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
        .textAlign(TextAlign.End)
        .constraintSize({ minHeight: Space.xxl })
        .onClick(() => { this.onTap(); })
      SymbolGlyph(Icons.chevronRight)
        .fontSize(Size.icon - 4)
        .fontColor([AppColors.iconSecondary])
    }
    .id(this.rowId)
    .width('100%')
    .constraintSize({ minHeight: Size.row })
    .padding({ left: Space.l, right: Space.l, top: Space.s, bottom: Space.s })
    .onClick(() => { this.onTap(); })
  }
}
