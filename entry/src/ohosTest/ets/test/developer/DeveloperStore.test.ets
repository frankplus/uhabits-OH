import { abilityDelegatorRegistry } from '@kit.TestKit';
import { common } from '@kit.AbilityKit';
import { afterAll, afterEach, beforeAll, beforeEach, describe, expect, it } from '@ohos/hypium';
import { buildTestNotification, DeveloperStore } from '../../../../main/ets/model/DeveloperStore';
import { HabitStore } from '../../../../main/ets/model/HabitStore';
import { SettingsStore } from '../../../../main/ets/model/SettingsStore';
import { Habit } from '../../../../main/ets/model/Habit';
import { today } from '../../../../main/ets/common/DateUtils';
import { YES_MANUAL } from '../../../../main/ets/common/HabitMath';

const delegator = abilityDelegatorRegistry.getAbilityDelegator();
const FIVE_YEARS = 365 * 5;
const MAX_VALUE = 10000000;

async function clearHabits(): Promise<void> {
  const store = HabitStore.getInstance();
  const all = await store.listHabits();
  await store.deleteHabits(all.map((habit: Habit) => habit.id));
}

async function createHabit(name: string, question: string, type: number): Promise<number> {
  const habit = new Habit();
  habit.name = name;
  habit.question = question;
  habit.type = type;
  if (type === 1) {
    habit.unit = 'km';
    habit.targetValue = 5;
  }
  return await HabitStore.getInstance().saveHabit(habit);
}

export default function developerStoreTest() {
  let context: common.Context;
  let originalDeveloper: boolean = false;

  beforeAll(async () => {
    const ability = await delegator.getCurrentTopAbility();
    context = ability.context;
    await HabitStore.getInstance().init(context);
    await SettingsStore.getInstance().init(context);
    await DeveloperStore.getInstance().init(context);
    originalDeveloper = (await SettingsStore.getInstance().get()).developer;
  })

  afterAll(async () => {
    await SettingsStore.getInstance().setDeveloper(originalDeveloper);
  })

  describe('DeveloperStoreTest', () => {
    beforeEach(async () => {
      await clearHabits();
    })

    afterEach(async () => {
      await clearHabits();
    })

    it('unlockEnablesDeveloperModeOnce', 0, async () => {
      await SettingsStore.getInstance().setDeveloper(false);
      await DeveloperStore.getInstance().unlock();
      expect((await SettingsStore.getInstance().get()).developer).assertTrue();
      await DeveloperStore.getInstance().unlock();
      expect((await SettingsStore.getInstance().get()).developer).assertTrue();
    })

    it('randomizeReplacesTheHistoryWithFiveYearsOfYesNoEntries', 0, async () => {
      const id = await createHabit('Random', '', 0);
      await HabitStore.getInstance().setEntry(id, today(), YES_MANUAL, '');
      const count = await DeveloperStore.getInstance().randomize(id);
      const entries = await HabitStore.getInstance().listEntries(id);
      expect(count).assertEqual(entries.length);
      expect(entries.length).assertLarger(0);
      expect(entries.length <= FIVE_YEARS).assertTrue();
      const oldest = today() - (FIVE_YEARS - 1);
      const days = new Set<number>();
      for (const entry of entries) {
        expect(entry.value).assertEqual(YES_MANUAL);
        expect(entry.day <= today()).assertTrue();
        expect(entry.day >= oldest).assertTrue();
        days.add(entry.day);
      }
      expect(days.size).assertEqual(entries.length);
    })

    it('randomizeWritesNumericValuesForAMeasurableHabit', 0, async () => {
      const id = await createHabit('Run', 'How far?', 1);
      const count = await DeveloperStore.getInstance().randomize(id);
      const entries = await HabitStore.getInstance().listEntries(id);
      expect(count).assertEqual(entries.length);
      expect(entries.length).assertLarger(0);
      expect(entries.length <= FIVE_YEARS).assertTrue();
      for (const entry of entries) {
        expect(Number.isFinite(entry.value)).assertTrue();
        expect(Math.abs(entry.value) < MAX_VALUE).assertTrue();
        expect(entry.value % 1000 === 0).assertTrue();
      }
    })

    it('showTestNotificationBuildsTheHabitsRequest', 0, async () => {
      const id = await createHabit('Notify me', 'Did you notify?', 0);
      const habit = await HabitStore.getInstance().getHabit(id);
      const request = buildTestNotification(habit, 'fallback');
      expect(request.id).assertEqual(id);
      expect(request.content.normal?.title).assertEqual('Notify me');
      expect(request.content.normal?.text).assertEqual('Did you notify?');
      expect(await DeveloperStore.getInstance().showTestNotification(id)).assertEqual(id);
    })

    it('showTestNotificationFallsBackToTheDefaultQuestion', 0, async () => {
      const id = await createHabit('Notify me', '', 0);
      const habit = await HabitStore.getInstance().getHabit(id);
      const fallback = context.resourceManager.getStringByNameSync('reminder_default_content');
      expect(fallback.length).assertLarger(0);
      const request = buildTestNotification(habit, fallback);
      expect(request.content.normal?.title).assertEqual('Notify me');
      expect(request.content.normal?.text).assertEqual(fallback);
      expect(await DeveloperStore.getInstance().showTestNotification(id)).assertEqual(id);
    })
  })
}
