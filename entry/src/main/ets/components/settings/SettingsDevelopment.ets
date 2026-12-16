// The Development section of Settings, shown only once developer mode is on (five taps on About's version row): the
// developer switch itself, the automation editor and the three sync placeholders the original stores and syncs
// nothing of. Kept out of SettingsPage so the page stays readable; the page owns the Settings object and every write.
import { AppColors, Radius, Space } from '../../theme/Theme';
import { ListRow, ToggleRow } from '../../kit/Kit';
import { SettingsSectionHeader, SettingsValueRow } from './SettingsParts';

@ComponentV2
export struct SettingsDevelopmentSection {
  @Param developer: boolean = false;
  @Param syncBaseUrl: string = '';
  @Param syncKey: string = '';
  @Param encryptionKey: string = '';
  @Event onToggleDeveloper: (isOn: boolean) => void = (isOn: boolean) => {};
  @Event onAutomation: () => void = () => {};
  @Event onEditSync: () => void = () => {};
  @Event onEditKey: () => void = () => {};
  @Event onEditEncryption: () => void = () => {};

  build() {
    Column({ space: Space.s }) {
      SettingsSectionHeader({ title: $r('app.string.development'), eid: 'settings_section_development' })
      Column() {
        ToggleRow({
          title: $r('app.string.enable_developer_mode'),
          isOn: this.developer,
          eid: 'pref_developer',
          onChange: (isOn: boolean) => { this.onToggleDeveloper(isOn); }
        })
        Divider().color(AppColors.divider).margin({ left: Space.l })
        ListRow({
          title: $r('app.string.automation'),
          chevron: true,
          eid: 'pref_automation',
          onTap: () => { this.onAutomation(); }
        })
        Divider().color(AppColors.divider).margin({ left: Space.l })
        SettingsValueRow({
          title: $r('app.string.sync_server'),
          value: this.syncBaseUrl,
          rowId: 'pref_sync_base_url_row',
          valueId: 'pref_sync_base_url',
          onTap: () => { this.onEditSync(); }
        })
        Divider().color(AppColors.divider).margin({ left: Space.l })
        SettingsValueRow({
          title: $r('app.string.sync_key'),
          value: this.syncKey,
          rowId: 'pref_sync_key_row',
          valueId: 'pref_sync_key',
          onTap: () => { this.onEditKey(); }
        })
        Divider().color(AppColors.divider).margin({ left: Space.l })
        SettingsValueRow({
          title: $r('app.string.encryption_key'),
          value: this.encryptionKey,
          rowId: 'pref_encryption_key_row',
          valueId: 'pref_encryption_key',
          onTap: () => { this.onEditEncryption(); }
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
