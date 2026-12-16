// Screen "Settings": Every preference as native list rows: what a tap on a checkmark means, how the calendar reads,
// the theme, the widget cards and their opacity, the reminder notification controls, the database actions (export
// backup/CSV, import), the troubleshooting actions (bug report, repair), the Links section (Help & FAQ, Rate, About)
// and, once developer mode is on, the Development section (the developer switch, the automation editor and the sync
// and encryption placeholders).
// Keep the root id 'page_Settings', the pathStack consumer and this frame (Stack > Column > AppBar, then
// the content): the factory's walker and the navigation host rely on them. A floating button and the kit's
// overlay parts (ConfirmDialog, ContentDialog, BottomSheet, NavDrawer) go last in the Stack.
// Push other screens with this.pathStack.pushPathByName(<name>, <string param>).
import { common, Want } from '@kit.AbilityKit';
import { notificationManager } from '@kit.NotificationKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppColors, Radius, Space } from '../theme/Theme';
import { AppBar, ContentDialog, ListRow, Snackbar } from '../kit/Kit';
import { Settings } from '../model/Settings';
import { SettingsStore } from '../model/SettingsStore';
import { HabitStore } from '../model/HabitStore';
import { Links } from '../common/Links';
import { FirstWeekdayPicker, NotificationPanel, SettingsSectionHeader } from '../components/settings/SettingsParts';
import { SettingsActionSections } from '../components/settings/SettingsActionSections';
import { SettingsInterfaceSection } from '../components/settings/SettingsInterface';
import { SettingsDevelopmentSection } from '../components/settings/SettingsDevelopment';
import { SettingsOverlays } from '../components/settings/SettingsOverlays';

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
  @Local widgetOpacityShown: boolean = false;
  @Local textSettingShown: boolean = false;
  @Local textSettingField: string = 'server';
  @Local textSettingValue: string = '';
  @Local automationShown: boolean = false;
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

  /** Write the chosen widget alpha, tell the card layer to repaint and show it on the row. */
  private async pickOpacity(value: number): Promise<void> {
    this.errorShown = false;
    this.widgetOpacityShown = false;
    try {
      await SettingsStore.getInstance().setWidgetOpacity(value);
      const next = Settings.fromJSON(this.settings.toJSON());
      next.widgetOpacity = value;
      this.settings = next;
    } catch (err) {
      hilog.error(0x0001, TAG, 'setWidgetOpacity failed: %{public}s', JSON.stringify(err));
      this.errorShown = true;
    }
  }

  /** Turn developer mode off; the stored values stay and the Development section goes with the flag. */
  private async toggleDeveloper(isOn: boolean): Promise<void> {
    this.errorShown = false;
    try {
      await SettingsStore.getInstance().setDeveloper(isOn);
      const next = Settings.fromJSON(this.settings.toJSON());
      next.developer = isOn;
      this.settings = next;
    } catch (err) {
      hilog.error(0x0001, TAG, 'setDeveloper failed: %{public}s', JSON.stringify(err));
      this.errorShown = true;
    }
  }

  /** Open the shared text dialog on one Development field, with its stored value in the field. */
  private openTextSetting(field: string): void {
    this.textSettingField = field;
    this.textSettingValue = field === 'key' ? this.settings.syncKey
      : (field === 'encryption' ? this.settings.encryptionKey : this.settings.syncBaseUrl);
    this.textSettingShown = true;
  }

  /** The title of the text dialog: the row it was opened from. */
  private textSettingTitle(): ResourceStr {
    if (this.textSettingField === 'key') {
      return $r('app.string.sync_key');
    }
    if (this.textSettingField === 'encryption') {
      return $r('app.string.encryption_key');
    }
    return $r('app.string.sync_server');
  }

  /** Write the edited value with the other two, as the store's setSync takes all three at once. */
  private async saveTextSetting(): Promise<void> {
    this.errorShown = false;
    const server = this.textSettingField === 'server' ? this.textSettingValue : this.settings.syncBaseUrl;
    const key = this.textSettingField === 'key' ? this.textSettingValue : this.settings.syncKey;
    const encryption = this.textSettingField === 'encryption' ? this.textSettingValue : this.settings.encryptionKey;
    this.textSettingShown = false;
    try {
      await SettingsStore.getInstance().setSync(server, key, encryption);
      const next = Settings.fromJSON(this.settings.toJSON());
      next.syncBaseUrl = server;
      next.syncKey = key;
      next.encryptionKey = encryption;
      this.settings = next;
      this.getUIContext().getFocusController().clearFocus();
    } catch (err) {
      hilog.error(0x0001, TAG, 'setSync failed: %{public}s', JSON.stringify(err));
      this.errorShown = true;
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
              SettingsInterfaceSection({
                settings: this.settings,
                onShort: (isOn: boolean) => { this.toggleShort(isOn); },
                onMidnight: (isOn: boolean) => { this.toggleMidnightDelay(isOn); },
                onSkip: (isOn: boolean) => { this.toggleSkip(isOn); },
                onUnknown: (isOn: boolean) => { this.toggleUnknown(isOn); },
                onReverse: (isOn: boolean) => { this.toggleReverseOrder(isOn); },
                onPureBlack: (isOn: boolean) => { this.togglePureBlack(isOn); },
                onDisableAnimation: (isOn: boolean) => { this.toggleDisableAnimation(isOn); },
                onFirstWeekday: () => { this.firstWeekdayShown = true; },
                onWidgets: () => { this.pathStack.pushPathByName('WidgetPicker', ''); },
                onWidgetOpacity: () => { this.widgetOpacityShown = true; }
              })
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
              if (this.settings.developer) {
                SettingsDevelopmentSection({
                  developer: this.settings.developer,
                  syncBaseUrl: this.settings.syncBaseUrl,
                  syncKey: this.settings.syncKey,
                  encryptionKey: this.settings.encryptionKey,
                  onToggleDeveloper: (isOn: boolean) => { this.toggleDeveloper(isOn); },
                  onAutomation: () => { this.automationShown = true; },
                  onEditSync: () => { this.openTextSetting('server'); },
                  onEditKey: () => { this.openTextSetting('key'); },
                  onEditEncryption: () => { this.openTextSetting('encryption'); }
                })
              }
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
        SettingsOverlays({
          widgetOpacityShown: this.widgetOpacityShown,
          widgetOpacity: this.settings.widgetOpacity,
          textSettingShown: this.textSettingShown,
          textSettingTitle: this.textSettingTitle(),
          textSettingValue: this.textSettingValue,
          automationShown: this.automationShown,
          onPickOpacity: (value: number) => { this.pickOpacity(value); },
          onCloseOpacity: () => { this.widgetOpacityShown = false; },
          onTextValue: (value: string) => { this.textSettingValue = value; },
          onSaveText: () => { this.saveTextSetting(); },
          onCloseText: () => { this.textSettingShown = false; },
          onCloseAutomation: () => { this.automationShown = false; }
        })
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
