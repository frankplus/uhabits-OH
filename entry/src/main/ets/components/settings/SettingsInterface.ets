// The Interface section of Settings: what a tap on a checkmark means, how the calendar reads, the theme and the
// home-screen widget cards and their opacity, as native rows. Kept out of SettingsPage so the page stays readable;
// the page owns the Settings object and every write.
import { AppColors, Radius, Space } from '../../theme/Theme';
import { ListRow, ToggleRow } from '../../kit/Kit';
import { Settings } from '../../model/Settings';
import { SettingsSectionHeader } from './SettingsParts';

@ComponentV2
export struct SettingsInterfaceSection {
  @Param settings: Settings = new Settings();
  @Event onShort: (isOn: boolean) => void = (isOn: boolean) => {};
  @Event onMidnight: (isOn: boolean) => void = (isOn: boolean) => {};
  @Event onSkip: (isOn: boolean) => void = (isOn: boolean) => {};
  @Event onUnknown: (isOn: boolean) => void = (isOn: boolean) => {};
  @Event onReverse: (isOn: boolean) => void = (isOn: boolean) => {};
  @Event onPureBlack: (isOn: boolean) => void = (isOn: boolean) => {};
  @Event onDisableAnimation: (isOn: boolean) => void = (isOn: boolean) => {};
  @Event onFirstWeekday: () => void = () => {};
  @Event onWidgets: () => void = () => {};
  @Event onWidgetOpacity: () => void = () => {};

  /** The long name of the day the calendar week starts on; Monday (0) to Sunday (6). */
  private weekdayName(index: number): Resource {
    switch (index) {
      case 0: return $r('app.string.weekday_monday');
      case 1: return $r('app.string.weekday_tuesday');
      case 2: return $r('app.string.weekday_wednesday');
      case 3: return $r('app.string.weekday_thursday');
      case 4: return $r('app.string.weekday_friday');
      case 5: return $r('app.string.weekday_saturday');
      default: return $r('app.string.weekday_sunday');
    }
  }

  /** The stored alpha (0-255) as the original's six steps: 255 100%, 204 80%, 153 60%, 102 40%, 51 20%, 0 0%. */
  private opacityLabel(value: number): ResourceStr {
    switch (value) {
      case 204: return $r('app.string.widget_opacity_80');
      case 153: return $r('app.string.widget_opacity_60');
      case 102: return $r('app.string.widget_opacity_40');
      case 51: return $r('app.string.widget_opacity_20');
      case 0: return $r('app.string.widget_opacity_0');
      default: return $r('app.string.widget_opacity_100');
    }
  }

  build() {
    Column({ space: Space.s }) {
      SettingsSectionHeader({ title: $r('app.string.interface_preferences'), eid: 'settings_section_interface' })
      Column() {
        ListRow({
          title: $r('app.string.widget_cards'),
          chevron: true,
          eid: 'pref_widgets',
          onTap: () => { this.onWidgets(); }
        })
        Divider().color(AppColors.divider).margin({ left: Space.l })
        ListRow({
          title: $r('app.string.widget_opacity_title'),
          subtitle: $r('app.string.widget_opacity_description'),
          value: this.opacityLabel(this.settings.widgetOpacity),
          valueId: 'pref_widget_opacity',
          chevron: true,
          eid: 'pref_widget_opacity_row',
          onTap: () => { this.onWidgetOpacity(); }
        })
        Divider().color(AppColors.divider).margin({ left: Space.l })
        ToggleRow({
          title: $r('app.string.pref_toggle_title'),
          subtitle: $r('app.string.pref_toggle_description'),
          isOn: this.settings.shortToggle,
          eid: 'pref_short_toggle',
          onChange: (isOn: boolean) => { this.onShort(isOn); }
        })
        Divider().color(AppColors.divider).margin({ left: Space.l })
        ToggleRow({
          title: $r('app.string.pref_midnight_delay_title'),
          subtitle: $r('app.string.pref_midnight_delay_description'),
          isOn: this.settings.midnightDelayHours > 0,
          eid: 'pref_midnight_delay',
          onChange: (isOn: boolean) => { this.onMidnight(isOn); }
        })
        Divider().color(AppColors.divider).margin({ left: Space.l })
        ToggleRow({
          title: $r('app.string.pref_skip_title'),
          subtitle: $r('app.string.pref_skip_description'),
          isOn: this.settings.skipEnabled,
          eid: 'pref_skip_enabled',
          onChange: (isOn: boolean) => { this.onSkip(isOn); }
        })
        Divider().color(AppColors.divider).margin({ left: Space.l })
        ToggleRow({
          title: $r('app.string.pref_unknown_title'),
          subtitle: $r('app.string.pref_unknown_description'),
          isOn: this.settings.unknownEnabled,
          eid: 'pref_unknown_enabled',
          onChange: (isOn: boolean) => { this.onUnknown(isOn); }
        })
        Divider().color(AppColors.divider).margin({ left: Space.l })
        ToggleRow({
          title: $r('app.string.reverse_days'),
          subtitle: $r('app.string.reverse_days_description'),
          isOn: this.settings.reverseOrder,
          eid: 'pref_checkmark_reverse_order',
          onChange: (isOn: boolean) => { this.onReverse(isOn); }
        })
        Divider().color(AppColors.divider).margin({ left: Space.l })
        ToggleRow({
          title: $r('app.string.use_pure_black'),
          subtitle: $r('app.string.pure_black_description'),
          isOn: this.settings.pureBlack,
          eid: 'pref_pure_black',
          onChange: (isOn: boolean) => { this.onPureBlack(isOn); }
        })
        Divider().color(AppColors.divider).margin({ left: Space.l })
        ToggleRow({
          title: $r('app.string.pref_animations_title'),
          subtitle: $r('app.string.pref_animations_description'),
          isOn: this.settings.disableAnimation,
          eid: 'pref_disable_animation',
          onChange: (isOn: boolean) => { this.onDisableAnimation(isOn); }
        })
        Divider().color(AppColors.divider).margin({ left: Space.l })
        ListRow({
          title: $r('app.string.first_day_of_the_week'),
          value: this.weekdayName(this.settings.firstWeekday),
          valueId: 'pref_first_weekday',
          chevron: true,
          eid: 'pref_first_weekday_row',
          onTap: () => { this.onFirstWeekday(); }
        })
      }
      .width('100%')
      .backgroundColor(AppColors.surface)
      .borderRadius(Radius.l)
      .clip(true)
    }
    .width('100%')
  }
}
