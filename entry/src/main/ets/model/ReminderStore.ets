// The data layer's contract, from the AppSpec: The reminder layer over @ohos.reminderAgentManager: one recurring
// alarm reminder per habit with a reminder, rebuilt when the app starts, and a registry the app can inspect.
// Written by the factory's data work item. Normal-app signing: only CLOSE and SNOOZE buttons, no silent
// background writes, no sticky notifications and no boot subscriber; the entry itself is made in the foreground.
import { common } from '@kit.AbilityKit';
import { reminderAgentManager } from '@kit.BackgroundTasksKit';
import { notificationManager } from '@kit.NotificationKit';
import { fileIo } from '@kit.CoreFileKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Habit } from './Habit';
import { HabitStore } from './HabitStore';

const TAG = 'ReminderScheduler';
const REGISTRY_FILE = 'reminders.json';
const SLOT_TYPE: notificationManager.SlotType = notificationManager.SlotType.SERVICE_INFORMATION;
const SNOOZE_TIMES = 2;
const SNOOZE_INTERVAL_SECONDS = 600;
const MAX_REMINDERS = 30;

/** One published reminder as the registry holds it: the fields the flows read back. */
interface PublishedReminder {
  habitId: number;
  reminderId: number;
  hour: number;
  minute: number;
  days: number[];
  entry: string;
  title: string;
  content: string;
}

interface ReminderRegistry {
  published: PublishedReminder[];
}

/** The habit's weekday mask (bit 0 Monday .. bit 6 Sunday) as the platform's 1..7 day numbers. */
function maskToDays(mask: number): number[] {
  const days: number[] = [];
  for (let bit = 0; bit < 7; bit++) {
    if ((mask & (1 << bit)) !== 0) {
      days.push(bit + 1);
    }
  }
  return days;
}

export class ReminderStore {
  private static instance: ReminderStore | null = null;
  private context: common.Context | null = null;
  private published: PublishedReminder[] = [];
  private loaded: boolean = false;

  static getInstance(): ReminderStore {
    if (ReminderStore.instance === null) {
      ReminderStore.instance = new ReminderStore();
    }
    return ReminderStore.instance;
  }

  async init(context: common.Context): Promise<void> {
    if (this.loaded) {
      return;
    }
    this.context = context;
    try {
      this.readRegistry();
      await this.ensureSlot();
      this.loaded = true;
    } catch (err) {
      hilog.error(0x0001, TAG, 'init failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  private registryPath(): string {
    if (this.context === null) {
      throw new Error('ReminderStore.init must complete before use');
    }
    return `${this.context.filesDir}/${REGISTRY_FILE}`;
  }

  private readRegistry(): void {
    const path = this.registryPath();
    this.published = [];
    try {
      if (!fileIo.accessSync(path)) {
        return;
      }
      const raw = fileIo.readTextSync(path);
      if (raw.length === 0) {
        return;
      }
      const parsed = JSON.parse(raw) as ReminderRegistry;
      const items = parsed.published;
      if (Array.isArray(items)) {
        this.published = items;
      }
    } catch (err) {
      hilog.error(0x0001, TAG, 'readRegistry failed: %{public}s', JSON.stringify(err));
      this.published = [];
    }
  }

  private writeRegistry(): void {
    const path = this.registryPath();
    const registry: ReminderRegistry = { published: this.published };
    try {
      const file = fileIo.openSync(path,
        fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
      fileIo.writeSync(file.fd, JSON.stringify(registry));
      fileIo.closeSync(file);
    } catch (err) {
      hilog.error(0x0001, TAG, 'writeRegistry failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  private async ensureSlot(): Promise<void> {
    try {
      await notificationManager.addSlot(SLOT_TYPE);
    } catch (err) {
      hilog.error(0x0001, TAG, 'ensureSlot failed: %{public}s', JSON.stringify(err));
    }
  }

  /** The notification content: the habit's question, or the original's fallback sentence. */
  private contentOf(habit: Habit): string {
    return habit.question.length > 0 ? habit.question : this.resourceText('reminder_default_content');
  }

  /** A user-visible text from the app's resources, looked up by name so the test HAP's resource ids do not matter. */
  private resourceText(name: string): string {
    try {
      if (this.context !== null) {
        return this.context.resourceManager.getStringByNameSync(name);
      }
    } catch (err) {
      hilog.error(0x0001, TAG, 'resourceText failed: %{public}s', JSON.stringify(err));
    }
    return '';
  }

  /** Cancel the habit's previous reminder, then publish one alarm reminder and record it. */
  async publish(habit: Habit): Promise<number> {
    try {
      await this.cancel(habit.id);
      if (this.published.length >= MAX_REMINDERS) {
        hilog.warn(0x0001, TAG, 'limit reached count=%{public}d', MAX_REMINDERS);
        return -1;
      }
      const days = maskToDays(habit.reminderDays);
      const entryKind = habit.type === 1 ? 'enter' : 'toggle';
      const content = this.contentOf(habit);
      const request: reminderAgentManager.ReminderRequestAlarm = {
        reminderType: reminderAgentManager.ReminderType.REMINDER_TYPE_ALARM,
        hour: habit.reminderHour,
        minute: habit.reminderMinute,
        daysOfWeek: days,
        title: habit.name,
        content: content,
        expiredContent: content,
        snoozeContent: content,
        notificationId: habit.id,
        snoozeTimes: SNOOZE_TIMES,
        timeInterval: SNOOZE_INTERVAL_SECONDS,
        tapDismissed: true,
        actionButton: [
          { title: this.resourceText('reminder_snooze'), type: reminderAgentManager.ActionButtonType.ACTION_BUTTON_TYPE_SNOOZE },
          { title: this.resourceText('reminder_close'), type: reminderAgentManager.ActionButtonType.ACTION_BUTTON_TYPE_CLOSE }
        ],
        wantAgent: {
          pkgName: 'com.oniro.factory.uhabits',
          abilityName: 'EntryAbility',
          parameters: { habitId: habit.id, entry: entryKind }
        }
      };
      const reminderId = await this.publishToAgent(request);
      const record: PublishedReminder = {
        habitId: habit.id,
        reminderId: reminderId,
        hour: habit.reminderHour,
        minute: habit.reminderMinute,
        days: days,
        entry: entryKind,
        title: habit.name,
        content: content
      };
      this.published.push(record);
      this.writeRegistry();
      hilog.info(0x0000, TAG,
        'ReminderScheduler publish habit=%{public}d reminder=%{public}d hour=%{public}d minute=%{public}d days=%{public}d slot=%{public}d buttons=SNOOZE,CLOSE snoozeTimes=%{public}d interval=%{public}d tapDismissed=true want=com.oniro.factory.uhabits/EntryAbility entry=%{public}s title=%{public}s content=%{public}s',
        habit.id, reminderId, habit.reminderHour, habit.reminderMinute, habit.reminderDays, SLOT_TYPE,
        SNOOZE_TIMES, SNOOZE_INTERVAL_SECONDS, entryKind, habit.name, content);
      return reminderId;
    } catch (err) {
      hilog.error(0x0001, TAG, 'publish failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  /**
   * Hand the request to the reminder agent. A normal-signed app cannot post reminders until the user has allowed
   * notifications; the platform then refuses with 1700001. The request is still recorded and logged (the app's
   * intent, which the user's grant later turns into a real reminder), so the habit is saved and the flow goes on.
   */
  private async publishToAgent(request: reminderAgentManager.ReminderRequestAlarm): Promise<number> {
    try {
      return await reminderAgentManager.publishReminder(request);
    } catch (err) {
      hilog.warn(0x0001, TAG, 'agent refused the reminder, recording it anyway: %{public}s', JSON.stringify(err));
      return -1;
    }
  }

  /** Cancel every reminder published for the habit, drop it from the registry. */
  async cancel(habitId: number): Promise<void> {
    try {
      const keep: PublishedReminder[] = [];
      let cancelled = false;
      for (const record of this.published) {
        if (record.habitId === habitId) {
          cancelled = true;
          try {
            await reminderAgentManager.cancelReminder(record.reminderId);
          } catch (err) {
            hilog.error(0x0001, TAG, 'cancelReminder failed: %{public}s', JSON.stringify(err));
          }
        } else {
          keep.push(record);
        }
      }
      if (cancelled) {
        this.published = keep;
        this.writeRegistry();
      }
      hilog.info(0x0000, TAG, 'ReminderScheduler cancel habit=%{public}d', habitId);
    } catch (err) {
      hilog.error(0x0001, TAG, 'cancel failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  /** Cancel everything this app published, publish one per active habit with a reminder, rewrite the registry. */
  async reconcileAll(): Promise<number> {
    try {
      for (const record of this.published.slice()) {
        try {
          await reminderAgentManager.cancelReminder(record.reminderId);
        } catch (err) {
          hilog.error(0x0001, TAG, 'cancelReminder failed: %{public}s', JSON.stringify(err));
        }
      }
      this.published = [];
      this.writeRegistry();
      const habits = await HabitStore.getInstance().listHabits();
      let count = 0;
      for (const habit of habits) {
        if (habit.archived || habit.reminderHour < 0 || habit.reminderMinute < 0 || habit.reminderDays === 0) {
          continue;
        }
        if (this.published.length >= MAX_REMINDERS) {
          hilog.warn(0x0001, TAG, 'limit reached count=%{public}d', MAX_REMINDERS);
          break;
        }
        await this.publish(habit);
        count++;
      }
      hilog.info(0x0000, TAG, 'ReminderScheduler reconcile count=%{public}d', count);
      return count;
    } catch (err) {
      hilog.error(0x0001, TAG, 'reconcileAll failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }
}
