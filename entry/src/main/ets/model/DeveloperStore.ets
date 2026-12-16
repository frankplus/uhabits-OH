// The data layer's contract, from the AppSpec: The developer extras the original hides behind developer mode: unlocking it, randomizing a habit's history and posting the test notification.
// Written by the factory's data work item. The screens are written against these signatures.
import { common } from '@kit.AbilityKit';
import { notificationManager } from '@kit.NotificationKit';
import { image } from '@kit.ImageKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Entry } from './Entry';
import { Habit } from './Habit';
import { HabitStore } from './HabitStore';
import { SettingsStore } from './SettingsStore';
import { today } from '../common/DateUtils';
import { YES_MANUAL } from '../common/HabitMath';

const TAG = 'Developer';
const RANDOMIZED_DAYS = 365 * 5;
const SLOT_TYPE: notificationManager.SlotType = notificationManager.SlotType.SERVICE_INFORMATION;
const DEFAULT_CONTENT = 'reminder_default_content';

/**
 * The one NotificationRequest the test posts, built so the test can inspect it: title the habit name, text its
 * question (or the app's fallback sentence), id the habit id, on the app's reminder slot.
 */
export function buildTestNotification(habit: Habit, fallbackContent: string): notificationManager.NotificationRequest {
  const text = habit.question.length > 0 ? habit.question : fallbackContent;
  const request: notificationManager.NotificationRequest = {
    id: habit.id,
    notificationSlotType: SLOT_TYPE,
    content: {
      notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
      normal: { title: habit.name, text: text }
    }
  };
  return request;
}

/** A standard normal draw (Box-Muller), so randomize does not depend on a nextGaussian the platform lacks. */
function gaussian(): number {
  let u = 0.0;
  while (u <= 0.0) {
    u = Math.random();
  }
  const v = Math.random();
  return Math.sqrt(-2.0 * Math.log(u)) * Math.cos(2.0 * Math.PI * v);
}

export class DeveloperStore {
  private static instance: DeveloperStore | null = null;
  private context: common.Context | null = null;
  private loaded: boolean = false;

  static getInstance(): DeveloperStore {
    if (DeveloperStore.instance === null) {
      DeveloperStore.instance = new DeveloperStore();
    }
    return DeveloperStore.instance;
  }

  /** Opens what the store keeps (a database, a preferences file) and loads it. Awaited once by the entry ability; a second call does nothing. */
  async init(context: common.Context): Promise<void> {
    if (this.loaded) {
      return;
    }
    this.context = context;
    this.loaded = true;
  }

  /** Set Settings.developer to true and save, log `Developer unlock enabled=true` once (a second call changes nothing and logs nothing), so About's five taps only need to count on the page and the state survives a relaunch. */
  async unlock(): Promise<void> {
    try {
      const settings = await SettingsStore.getInstance().get();
      if (settings.developer) {
        return;
      }
      await SettingsStore.getInstance().setDeveloper(true);
      hilog.info(0x0001, TAG, 'Developer unlock enabled=true');
    } catch (err) {
      hilog.error(0x0001, TAG, 'unlock failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  /** Replace every entry of the habit with the original's generated five years: strength 50, every 7th day strength += 10*nextGaussian() clamped to 0..100, skip when a uniform draw over 100 exceeds strength, YES_MANUAL for a yes/no habit and (1000 + 250*g*strength/100).toInt()*1000 for a measurable one, day i counted back from today. Write them in one transaction through HabitStore.replaceEntries, log `Developer randomize habit=<id> entries=<n> first=<day> last=<day>` and resolve with the count. */
  async randomize(habitId: number): Promise<number> {
    try {
      const habit = await HabitStore.getInstance().getHabit(habitId);
      const entries: Entry[] = [];
      let strength = 50.0;
      for (let i = 0; i < RANDOMIZED_DAYS; i++) {
        if (i % 7 === 0) {
          strength = Math.max(0.0, Math.min(100.0, strength + 10 * gaussian()));
        }
        if (Math.floor(Math.random() * 100) > strength) {
          continue;
        }
        const entry = new Entry();
        entry.habitId = habitId;
        entry.day = today() - i;
        if (habit.type === 1) {
          entry.value = Math.trunc(1000 + 250 * gaussian() * strength / 100) * 1000;
        } else {
          entry.value = YES_MANUAL;
        }
        entries.push(entry);
      }
      const count = await HabitStore.getInstance().replaceEntries(habitId, entries);
      const first = entries.length > 0 ? entries[0].day : 0;
      const last = entries.length > 0 ? entries[entries.length - 1].day : 0;
      hilog.info(0x0001, TAG, 'Developer randomize habit=%{public}d entries=%{public}d first=%{public}d last=%{public}d',
        habitId, count, first, last);
      return count;
    } catch (err) {
      hilog.error(0x0001, TAG, 'randomize failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  /** A user-visible text from the app's resources, looked up by name so the test HAP's resource ids do not matter. */
  private resourceText(name: string): string {
    if (this.context !== null) {
      try {
        return this.context.resourceManager.getStringByNameSync(name);
      } catch (err) {
        hilog.warn(0x0001, TAG, 'resourceText failed: %{public}s', JSON.stringify(err));
      }
    }
    return '';
  }

  /** The app icon as a PixelMap for the notification's small icon; unavailable is not fatal, the system falls back. */
  private appIcon(): image.PixelMap | undefined {
    if (this.context === null) {
      return undefined;
    }
    try {
      return this.context.resourceManager.getDrawableDescriptor($r('app.media.startIcon').id).getPixelMap();
    } catch (err) {
      hilog.warn(0x0001, TAG, 'app icon unavailable: %{public}s', JSON.stringify(err));
      return undefined;
    }
  }

  /** Publish on the reminder slot; a declined grant is recorded in the log and does not throw. */
  private async publish(request: notificationManager.NotificationRequest): Promise<void> {
    try {
      await notificationManager.addSlot(SLOT_TYPE);
    } catch (err) {
      hilog.warn(0x0001, TAG, 'addSlot failed: %{public}s', JSON.stringify(err));
    }
    try {
      await notificationManager.publish(request);
    } catch (err) {
      hilog.warn(0x0001, TAG, 'publish refused: %{public}s', JSON.stringify(err));
    }
  }

  /** Publish one NotificationRequest for the habit on the app's reminder slot: title the habit name, content its question or 'Have you completed this habit today?', notificationId the habit id, the app icon as small icon and the app name as creator bundle. Log `NotificationTest show habit=<id> id=<id> enabled=<true|false>` from notificationManager.isNotificationEnabled before publishing, so a declined grant is recorded instead of throwing, and resolve with the notification id. */
  async showTestNotification(habitId: number): Promise<number> {
    try {
      const habit = await HabitStore.getInstance().getHabit(habitId);
      let enabled = false;
      try {
        enabled = await notificationManager.isNotificationEnabled();
      } catch (err) {
        hilog.warn(0x0001, TAG, 'isNotificationEnabled failed: %{public}s', JSON.stringify(err));
        enabled = false;
      }
      hilog.info(0x0001, TAG, 'NotificationTest show habit=%{public}d id=%{public}d enabled=%{public}s',
        habitId, habit.id, enabled ? 'true' : 'false');
      const request = buildTestNotification(habit, this.resourceText(DEFAULT_CONTENT));
      const icon = this.appIcon();
      if (icon !== undefined) {
        request.smallIcon = icon;
      }
      await this.publish(request);
      return habit.id;
    } catch (err) {
      hilog.error(0x0001, TAG, 'showTestNotification failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }
}
