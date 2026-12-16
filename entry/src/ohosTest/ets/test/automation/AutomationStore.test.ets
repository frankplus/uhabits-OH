import { abilityDelegatorRegistry } from '@kit.TestKit';
import { common } from '@kit.AbilityKit';
import { afterEach, beforeAll, beforeEach, describe, expect, it } from '@ohos/hypium';
import { AutomationStore } from '../../../../main/ets/model/AutomationStore';
import { HabitStore } from '../../../../main/ets/model/HabitStore';
import { SettingsStore } from '../../../../main/ets/model/SettingsStore';
import { Settings } from '../../../../main/ets/model/Settings';
import { Habit } from '../../../../main/ets/model/Habit';
import { Entry } from '../../../../main/ets/model/Entry';
import { todayWithDelay } from '../../../../main/ets/common/DateUtils';
import { NO, SKIP, UNKNOWN, YES_AUTO, YES_MANUAL } from '../../../../main/ets/common/HabitMath';

const delegator = abilityDelegatorRegistry.getAbilityDelegator();

async function clearHabits(): Promise<void> {
  const store = HabitStore.getInstance();
  const all = await store.listHabits();
  await store.deleteHabits(all.map((habit: Habit) => habit.id));
}

async function createHabit(type: number): Promise<number> {
  const habit = new Habit();
  habit.name = 'Automation';
  habit.question = 'Did you do it?';
  habit.type = type;
  if (type === 1) {
    habit.unit = 'km';
    habit.targetValue = 5;
  }
  return await HabitStore.getInstance().saveHabit(habit);
}

async function expectedDay(): Promise<number> {
  const settings = await SettingsStore.getInstance().get();
  return todayWithDelay(settings.midnightDelayHours);
}

async function valueAt(habitId: number, day: number): Promise<number> {
  const entries = await HabitStore.getInstance().listEntries(habitId);
  const found = entries.find((entry: Entry) => entry.day === day);
  return found === undefined ? UNKNOWN : found.value;
}

async function setToggleSettings(skip: boolean, unknown: boolean): Promise<void> {
  const store = SettingsStore.getInstance();
  const current = await store.get();
  const next = Settings.fromJSON(current.toJSON());
  next.skipEnabled = skip;
  next.unknownEnabled = unknown;
  await store.save(next);
}

export default function automationStoreTest() {
  let context: common.Context;

  beforeAll(async () => {
    const ability = await delegator.getCurrentTopAbility();
    context = ability.context;
    await HabitStore.getInstance().init(context);
    await SettingsStore.getInstance().init(context);
    await AutomationStore.getInstance().init(context);
  })

  describe('AutomationStoreTest', () => {
    beforeEach(async () => {
      await clearHabits();
    })

    afterEach(async () => {
      await clearHabits();
      await setToggleSettings(false, false);
      await AutomationStore.getInstance().save(0, 'toggle');
    })

    it('checkWritesYesManualAndUncheckWritesNo', 0, async () => {
      const habitId = await createHabit(0);
      const day = await expectedDay();
      expect(await AutomationStore.getInstance().apply('check', habitId)).assertEqual(YES_MANUAL);
      expect(await valueAt(habitId, day)).assertEqual(YES_MANUAL);
      expect(await AutomationStore.getInstance().apply('uncheck', habitId)).assertEqual(NO);
      expect(await valueAt(habitId, day)).assertEqual(NO);
    })

    it('toggleFollowsTheOriginalFromEveryEntryState', 0, async () => {
      const habitId = await createHabit(0);
      const day = await expectedDay();
      const store = HabitStore.getInstance();

      await setToggleSettings(false, false);
      await store.setEntry(habitId, day, UNKNOWN, '');
      expect(await AutomationStore.getInstance().apply('toggle', habitId)).assertEqual(YES_MANUAL);

      await store.setEntry(habitId, day, YES_MANUAL, '');
      expect(await AutomationStore.getInstance().apply('toggle', habitId)).assertEqual(NO);

      await store.setEntry(habitId, day, NO, '');
      expect(await AutomationStore.getInstance().apply('toggle', habitId)).assertEqual(YES_MANUAL);

      await setToggleSettings(false, true);
      await store.setEntry(habitId, day, NO, '');
      expect(await AutomationStore.getInstance().apply('toggle', habitId)).assertEqual(UNKNOWN);

      await setToggleSettings(true, false);
      await store.setEntry(habitId, day, YES_MANUAL, '');
      expect(await AutomationStore.getInstance().apply('toggle', habitId)).assertEqual(SKIP);

      await store.setEntry(habitId, day, SKIP, '');
      expect(await AutomationStore.getInstance().apply('toggle', habitId)).assertEqual(NO);

      await store.setEntry(habitId, day, YES_AUTO, '');
      expect(await AutomationStore.getInstance().apply('toggle', habitId)).assertEqual(YES_MANUAL);
    })

    it('incrementAndDecrementMoveByOneUnitAndKeepTheNote', 0, async () => {
      const habitId = await createHabit(1);
      const day = await expectedDay();
      expect(await AutomationStore.getInstance().apply('increment', habitId)).assertEqual(1000);
      expect(await AutomationStore.getInstance().apply('increment', habitId)).assertEqual(2000);
      expect(await AutomationStore.getInstance().apply('decrement', habitId)).assertEqual(1000);

      await HabitStore.getInstance().setEntry(habitId, day, 500, 'kept');
      expect(await AutomationStore.getInstance().apply('increment', habitId)).assertEqual(1500);
      const entries = await HabitStore.getInstance().listEntries(habitId);
      const found = entries.find((entry: Entry) => entry.day === day);
      expect(found?.notes).assertEqual('kept');
    })

    it('unknownActionOrUnknownHabitChangesNothing', 0, async () => {
      const habitId = await createHabit(0);
      expect(await AutomationStore.getInstance().apply('bogus', habitId)).assertEqual(-1);
      expect(await AutomationStore.getInstance().apply('check', 999999)).assertEqual(-1);
      expect((await HabitStore.getInstance().listEntries(habitId)).length).assertEqual(0);
    })

    it('applyWantParsesTheLoopParameters', 0, async () => {
      const habitId = await createHabit(0);
      const day = await expectedDay();
      expect(await AutomationStore.getInstance().applyWant(`{"loop_action":"check","habit_id":${habitId}}`))
        .assertEqual(YES_MANUAL);
      expect(await valueAt(habitId, day)).assertEqual(YES_MANUAL);
      expect(await AutomationStore.getInstance().applyWant(`{"loop_action":"uncheck","habit":"${habitId}"}`))
        .assertEqual(NO);
      expect(await AutomationStore.getInstance().applyWant(`{"loop_action":"open_habit","habit_id":${habitId}}`))
        .assertEqual(habitId);
      const past = day - 3;
      expect(await AutomationStore.getInstance().applyWant(`{"loop_action":"toggle_entry","habit_id":${habitId},"day":${past}}`))
        .assertEqual(YES_MANUAL);
      expect(await valueAt(habitId, past)).assertEqual(YES_MANUAL);
      expect(await AutomationStore.getInstance().applyWant('{not json')).assertEqual(-1);
    })

    it('saveAndGetRoundTripThePreset', 0, async () => {
      await AutomationStore.getInstance().save(7, 'toggle');
      const setting = await AutomationStore.getInstance().get();
      expect(setting.habitId).assertEqual(7);
      expect(setting.action).assertEqual('toggle');
    })
  })
}
