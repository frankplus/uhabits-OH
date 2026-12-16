// The slice-3 Settings sections (Database, Troubleshooting, Links), kept out of SettingsPage so the page
// stays readable. The page owns the actions; this component only lays the rows out.
import { AppColors, Radius, Space } from '../../theme/Theme';
import { ListRow } from '../../kit/Kit';
import { SettingsSectionHeader } from './SettingsParts';

@ComponentV2
export struct SettingsActionSections {
  @Event onExportBackup: () => void = () => {};
  @Event onExportCsv: () => void = () => {};
  @Event onImportData: () => void = () => {};
  @Event onBugReport: () => void = () => {};
  @Event onRepair: () => void = () => {};
  @Event onHelpFaq: () => void = () => {};
  @Event onRate: () => void = () => {};
  @Event onAbout: () => void = () => {};

  @Builder
  databaseSection() {
    Column({ space: Space.s }) {
      SettingsSectionHeader({ title: $r('app.string.settings_section_database'), eid: 'settings_section_database' })
      Column() {
        ListRow({
          title: $r('app.string.settings_export_backup_title'),
          subtitle: $r('app.string.settings_export_backup_summary'),
          eid: 'settings_export_backup',
          onTap: () => { this.onExportBackup(); }
        })
        Divider().color(AppColors.divider).margin({ left: Space.l })
        ListRow({
          title: $r('app.string.settings_export_csv_title'),
          subtitle: $r('app.string.settings_export_csv_summary'),
          eid: 'settings_export_csv',
          onTap: () => { this.onExportCsv(); }
        })
        Divider().color(AppColors.divider).margin({ left: Space.l })
        ListRow({
          title: $r('app.string.settings_import_data_title'),
          subtitle: $r('app.string.settings_import_data_summary'),
          eid: 'settings_import_data',
          onTap: () => { this.onImportData(); }
        })
      }
      .width('100%')
      .backgroundColor(AppColors.surface)
      .borderRadius(Radius.l)
      .clip(true)
    }
    .width('100%')
  }

  @Builder
  troubleshootingSection() {
    Column({ space: Space.s }) {
      SettingsSectionHeader({ title: $r('app.string.settings_section_troubleshooting'), eid: 'settings_section_troubleshooting' })
      Column() {
        ListRow({
          title: $r('app.string.settings_bug_report_title'),
          eid: 'settings_bug_report',
          onTap: () => { this.onBugReport(); }
        })
        Divider().color(AppColors.divider).margin({ left: Space.l })
        ListRow({
          title: $r('app.string.settings_repair_db_title'),
          eid: 'settings_repair_db',
          onTap: () => { this.onRepair(); }
        })
      }
      .width('100%')
      .backgroundColor(AppColors.surface)
      .borderRadius(Radius.l)
      .clip(true)
    }
    .width('100%')
  }

  @Builder
  linksSection() {
    Column({ space: Space.s }) {
      SettingsSectionHeader({ title: $r('app.string.settings_section_links'), eid: 'settings_section_links' })
      Column() {
        ListRow({
          title: $r('app.string.settings_help_faq_title'),
          eid: 'settings_help_faq',
          chevron: true,
          onTap: () => { this.onHelpFaq(); }
        })
        Divider().color(AppColors.divider).margin({ left: Space.l })
        ListRow({
          title: $r('app.string.settings_rate_app_title'),
          eid: 'settings_rate_app',
          chevron: true,
          onTap: () => { this.onRate(); }
        })
        Divider().color(AppColors.divider).margin({ left: Space.l })
        ListRow({
          title: $r('app.string.settings_about_row'),
          eid: 'settings_about',
          chevron: true,
          onTap: () => { this.onAbout(); }
        })
      }
      .width('100%')
      .backgroundColor(AppColors.surface)
      .borderRadius(Radius.l)
      .clip(true)
    }
    .width('100%')
  }

  build() {
    Column({ space: Space.l }) {
      this.databaseSection()
      this.troubleshootingSection()
      this.linksSection()
    }
    .width('100%')
  }
}
