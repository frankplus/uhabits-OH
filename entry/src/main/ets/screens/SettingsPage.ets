// Screen "Settings": Every preference as native list rows: what a tap on a checkmark means, how the calendar reads,
// the theme, the reminder notification controls, the database actions (export backup/CSV, import), the
// troubleshooting actions (bug report, repair) and the Links section (Help & FAQ, Rate, About). The Development
// section belongs to slice 4 and is left out.
// Keep the root id 'page_Settings', the pathStack consumer and this frame (Stack > Column > AppBar, then
// the content): the factory's walker and the navigation host rely on them. A floating button and the kit's
// overlay parts (ConfirmDialog, ContentDialog, BottomSheet, NavDrawer) go last in the Stack.
// Push other screens with this.pathStack.pushPathByName(<name>, <string param>).
import { common, Want } from '@kit.AbilityKit';
import { notificationManager } from '@kit.NotificationKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppColors, Radius, Space } from '../theme/Theme';
import { AppBar, ContentDialog, ListRow, Snackbar, ToggleRow } from '../kit/Kit';
import { Settings } from '../model/Settings';
import { SettingsStore } from '../model/SettingsStore';
import { HabitStore } from '../model/HabitStore';
import { Links } from '../common/Links';
import { FirstWeekdayPicker, NotificationPanel, SettingsSectionHeader } from '../components/settings/SettingsParts';
import { SettingsActionSections } from '../components/settings/SettingsActionSections';

const TAG = 'SettingsPage';
/** The reminder notification channel's own type: service information, the one reminders are published on. */
const REMINDER_SLOT: notificationManager.SlotType = notificationManager.SlotType.SERVICE_INFORMATION;

@ComponentV2
export struct SettingsPage {
  @Consumer('pathStack') pathStack: NavPathStack = new NavPathStack();
  @Local routeParam: string = '';
  @Local settings: Settings = new Settings();
  @Local firstWeekdayShown: boolean = false;
  @Local notificationShown: boolean = false;
  @Local notificationsEnabled: boolean = false;
  @Local reminderSlotOn: boolean = true;
  @Local errorShown: boolean = false;
  @Local noticeShown: boolean = false;
  @Local notice: ResourceStr = $r('app.string.settings_database_repaired');
  private store: SettingsStore = SettingsStore.getInstance();

  private context(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext;
  }

  /** Export the full native backup and offer it to the share sheet. */
  private async exportBackup(): Promise<void> {
    this.errorShown = false;
    try {
      await HabitStore.getInstance().backupDatabase();
    } catch (err) {
      hilog.error(0x0001, TAG, 'export backup failed: %{public}s', JSON.stringify(err));
      this.errorShown = true;
    }
  }

  /** Export every habit as the original CSV set and share the archive. */
  private async exportCsv(): Promise<void> {
    this.errorShown = false;
    try {
      await HabitStore.getInstance().exportCsv([]);
    } catch (err) {
      hilog.error(0x0001, TAG, 'export csv failed: %{public}s', JSON.stringify(err));
      this.errorShown = true;
    }
  }

  /** Open the platform document picker and import the chosen file. */
  private async importData(): Promise<void> {
    this.errorShown = false;
    try {
      await HabitStore.getInstance().importFromPicker();
    } catch (err) {
      hilog.error(0x0001, TAG, 'import failed: %{public}s', JSON.stringify(err));
      this.errorShown = true;
    }
  }

  /** Write a bug report to a file and open a mail to the developer. */
  private async generateBugReport(): Promise<void> {
    this.errorShown = false;
    try {
      await HabitStore.getInstance().generateBugReport();
    } catch (err) {
      hilog.error(0x0001, TAG, 'bug report failed: %{public}s', JSON.stringify(err));
      this.errorShown = true;
    }
  }

  /** Re-read the habits and rebuild their order, then say so. */
  private async repairDatabase(): Promise<void> {
    this.errorShown = false;
    try {
      await HabitStore.getInstance().repair();
      this.notice = $r('app.string.settings_database_repaired');
      this.noticeShown = true;
    } catch (err) {
      hilog.error(0x0001, TAG, 'repair failed: %{public}s', JSON.stringify(err));
      this.errorShown = true;
    }
  }

  /** Read every preference, so the rows show what a previous session saved. */
  private async load(): Promise<void> {
    try {
      this.settings = await this.store.get();
    } catch (err) {
      hilog.error(0x0001, TAG, 'load failed: %{public}s', JSON.stringify(err));
      this.errorShown = true;
    }
    await this.refreshNotificationState();
  }

  /** Write one changed setting and flush, so it survives the Back the user presses right after. */
  private async persist(next: Settings): Promise<void> {
    this.errorShown = false;
    try {
      await this.store.save(next);
      this.settings = next;
    } catch (err) {
      hilog.error(0x0001, TAG, 'save failed: %{public}s', JSON.stringify(err));
      this.errorShown = true;
    }
  }

  private async toggleShort(value: boolean): Promise<void> {
    const next = Settings.fromJSON(this.settings.toJSON());
    next.shortToggle = value;
    await this.persist(next);
  }

  private async toggleMidnightDelay(value: boolean): Promise<void> {
    const next = Settings.fromJSON(this.settings.toJSON());
    next.midnightDelayHours = value ? 3 : 0;
    await this.persist(next);
  }

  private async toggleSkip(value: boolean): Promise<void> {
    const next = Settings.fromJSON(this.settings.toJSON());
    next.skipEnabled = value;
    await this.persist(next);
  }

  private async toggleUnknown(value: boolean): Promise<void> {
    const next = Settings.fromJSON(this.settings.toJSON());
    next.unknownEnabled = value;
    await this.persist(next);
  }

  private async toggleReverseOrder(value: boolean): Promise<void> {
    const next = Settings.fromJSON(this.settings.toJSON());
    next.reverseOrder = value;
    await this.persist(next);
  }

  private async togglePureBlack(value: boolean): Promise<void> {
    const next = Settings.fromJSON(this.settings.toJSON());
    next.pureBlack = value;
    await this.persist(next);
  }

  private async toggleDisableAnimation(value: boolean): Promise<void> {
    const next = Settings.fromJSON(this.settings.toJSON());
    next.disableAnimation = value;
    await this.persist(next);
  }

  private async pickFirstWeekday(index: number): Promise<void> {
    const next = Settings.fromJSON(this.settings.toJSON());
    next.firstWeekday = index;
    this.firstWeekdayShown = false;
    await this.persist(next);
  }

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

  /** Whether the system currently lets the app post notifications. */
  private async refreshNotificationState(): Promise<void> {
    try {
      this.notificationsEnabled = await notificationManager.isNotificationEnabled();
    } catch (err) {
      hilog.error(0x0001, TAG, 'isNotificationEnabled failed: %{public}s', JSON.stringify(err));
      this.notificationsEnabled = false;
    }
  }

  private async openNotificationSettings(): Promise<void> {
    await this.refreshNotificationState();
    this.notificationShown = true;
  }

  /** The system's own prompt for the notification grant; the app only asks, the user answers. */
  private async requestNotifications(): Promise<void> {
    try {
      await notificationManager.requestEnableNotification();
    } catch (err) {
      hilog.error(0x0001, TAG, 'requestEnableNotification failed: %{public}s', JSON.stringify(err));
    }
    await this.refreshNotificationState();
  }

  /** The description of the reminder channel, as a plain string for the slot the system keeps. */
  private slotDescription(): string {
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      return context.resourceManager.getStringByNameSync('reminder_channel_description');
    } catch (err) {
      hilog.error(0x0001, TAG, 'slotDescription failed: %{public}s', JSON.stringify(err));
      return '';
    }
  }

  /**
   * Flip the reminder notification channel: add it (its default level) when on, and set its level to none when off,
   * so the system stops alerting for it. The request is logged, which is what the flow observes.
   */
  private async toggleReminderSlot(isOn: boolean): Promise<void> {
    this.reminderSlotOn = isOn;
    hilog.info(0x0001, TAG, 'NotificationSlot type=REMINDER enabled=%{public}s', isOn ? 'true' : 'false');
    try {
      if (isOn) {
        await notificationManager.addSlot(REMINDER_SLOT);
      } else {
        const slot: notificationManager.NotificationSlot = {
          notificationType: REMINDER_SLOT,
          desc: this.slotDescription(),
          notificationLevel: notificationManager.SlotLevel.LEVEL_NONE
        };
        await notificationManager.addSlot(slot);
      }
    } catch (err) {
      hilog.error(0x0001, TAG, 'addSlot failed: %{public}s', JSON.stringify(err));
    }
  }

  /** The system's notification settings for this app. */
  private async openNotificationSystemSettings(): Promise<void> {
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const want: Want = { bundleName: 'com.ohos.settings', uri: 'application_info_entry' };
      await context.startAbility(want);
    } catch (err) {
      hilog.error(0x0001, TAG, 'openNotificationSystemSettings failed: %{public}s', JSON.stringify(err));
    }
  }

  @Builder
  firstWeekdayContent() {
    FirstWeekdayPicker({
      selected: this.settings.firstWeekday,
      onPick: (index: number) => {
        this.pickFirstWeekday(index);
      }
    })
  }

  @Builder
  notificationContent() {
    NotificationPanel({
      notificationsEnabled: this.notificationsEnabled,
      slotOn: this.reminderSlotOn,
      onAllow: () => {
        this.requestNotifications();
      },
      onSlotChange: (isOn: boolean) => {
        this.toggleReminderSlot(isOn);
      },
      onOpenSystemSettings: () => {
        this.openNotificationSystemSettings();
      }
    })
  }

  @Builder
  interfaceSection() {
    Column({ space: Space.s }) {
      SettingsSectionHeader({ title: $r('app.string.interface_preferences'), eid: 'settings_section_interface' })
      Column() {
        ToggleRow({
          title: $r('app.string.pref_toggle_title'),
          subtitle: $r('app.string.pref_toggle_description'),
          isOn: this.settings.shortToggle,
          eid: 'pref_short_toggle',
          onChange: (isOn: boolean) => { this.toggleShort(isOn); }
        })
        Divider().color(AppColors.divider).margin({ left: Space.l })
        ToggleRow({
          title: $r('app.string.pref_midnight_delay_title'),
          subtitle: $r('app.string.pref_midnight_delay_description'),
          isOn: this.settings.midnightDelayHours > 0,
          eid: 'pref_midnight_delay',
          onChange: (isOn: boolean) => { this.toggleMidnightDelay(isOn); }
        })
        Divider().color(AppColors.divider).margin({ left: Space.l })
        ToggleRow({
          title: $r('app.string.pref_skip_title'),
          subtitle: $r('app.string.pref_skip_description'),
          isOn: this.settings.skipEnabled,
          eid: 'pref_skip_enabled',
          onChange: (isOn: boolean) => { this.toggleSkip(isOn); }
        })
        Divider().color(AppColors.divider).margin({ left: Space.l })
        ToggleRow({
          title: $r('app.string.pref_unknown_title'),
          subtitle: $r('app.string.pref_unknown_description'),
          isOn: this.settings.unknownEnabled,
          eid: 'pref_unknown_enabled',
          onChange: (isOn: boolean) => { this.toggleUnknown(isOn); }
        })
        Divider().color(AppColors.divider).margin({ left: Space.l })
        ToggleRow({
          title: $r('app.string.reverse_days'),
          subtitle: $r('app.string.reverse_days_description'),
          isOn: this.settings.reverseOrder,
          eid: 'pref_checkmark_reverse_order',
          onChange: (isOn: boolean) => { this.toggleReverseOrder(isOn); }
        })
        Divider().color(AppColors.divider).margin({ left: Space.l })
        ToggleRow({
          title: $r('app.string.use_pure_black'),
          subtitle: $r('app.string.pure_black_description'),
          isOn: this.settings.pureBlack,
          eid: 'pref_pure_black',
          onChange: (isOn: boolean) => { this.togglePureBlack(isOn); }
        })
        Divider().color(AppColors.divider).margin({ left: Space.l })
        ToggleRow({
          title: $r('app.string.pref_animations_title'),
          subtitle: $r('app.string.pref_animations_description'),
          isOn: this.settings.disableAnimation,
          eid: 'pref_disable_animation',
          onChange: (isOn: boolean) => { this.toggleDisableAnimation(isOn); }
        })
        Divider().color(AppColors.divider).margin({ left: Space.l })
        ListRow({
          title: $r('app.string.first_day_of_the_week'),
          value: this.weekdayName(this.settings.firstWeekday),
          valueId: 'pref_first_weekday',
          chevron: true,
          eid: 'pref_first_weekday_row',
          onTap: () => { this.firstWeekdayShown = true; }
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
  reminderSection() {
    Column({ space: Space.s }) {
      SettingsSectionHeader({ title: $r('app.string.reminder'), eid: 'settings_section_reminders' })
      Column() {
        ListRow({
          title: $r('app.string.customize_notification'),
          subtitle: $r('app.string.customize_notification_summary'),
          chevron: true,
          eid: 'pref_reminder_customize',
          onTap: () => { this.openNotificationSettings(); }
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
    NavDestination() {
      Stack({ alignContent: Alignment.BottomEnd }) {
        Column() {
          AppBar({
            title: $r('app.string.title_Settings'),
            titleId: 'settings_title',
            onBack: () => {
              this.pathStack.pop();
            }
          })
          Scroll() {
            Column({ space: Space.l }) {
              this.interfaceSection()
              this.reminderSection()
              SettingsActionSections({
                onExportBackup: () => { this.exportBackup(); },
                onExportCsv: () => { this.exportCsv(); },
                onImportData: () => { this.importData(); },
                onBugReport: () => { this.generateBugReport(); },
                onRepair: () => { this.repairDatabase(); },
                onHelpFaq: () => { Links.open(this.context(), Links.FAQ); },
                onRate: () => { Links.open(this.context(), Links.RATE); },
                onAbout: () => { this.pathStack.pushPathByName('About', ''); }
              })
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .padding(Space.l)
          }
          .width('100%')
          .layoutWeight(1)
          .align(Alignment.Top)
          .scrollBar(BarState.Auto)
          .id('settings_list')
        }
        .width('100%')
        .height('100%')
        ContentDialog({
          shown: this.firstWeekdayShown,
          title: $r('app.string.first_day_of_the_week'),
          showCancel: false,
          eid: 'first_weekday_picker',
          content: () => { this.firstWeekdayContent(); },
          onClose: () => { this.firstWeekdayShown = false; }
        })
        ContentDialog({
          shown: this.notificationShown,
          title: $r('app.string.customize_notification'),
          confirmLabel: $r('app.string.done'),
          confirmId: 'notification_done',
          showCancel: false,
          eid: 'notification_settings_dialog',
          content: () => { this.notificationContent(); },
          onConfirm: () => { this.notificationShown = false; },
          onClose: () => { this.notificationShown = false; }
        })
        if (this.errorShown) {
          Snackbar({ message: $r('app.string.could_not_save'), eid: 'settings_error', lifted: false })
        }
        if (this.noticeShown) {
          Snackbar({ message: this.notice, eid: 'settings_notice', lifted: false })
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor(AppColors.background)
    }
    .hideTitleBar(true)
    .id('page_Settings')
    .onReady((ctx: NavDestinationContext) => {
      this.routeParam = (ctx.pathInfo.param as string) ?? '';
    })
    .onShown(() => {
      this.load();
    })
  }
}
