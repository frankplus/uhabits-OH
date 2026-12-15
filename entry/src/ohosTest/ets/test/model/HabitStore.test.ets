import { abilityDelegatorRegistry } from '@kit.TestKit';
import { common } from '@kit.AbilityKit';
import { afterEach, beforeAll, describe, expect, it } from '@ohos/hypium';
import { HabitStore } from '../../../../main/ets/model/HabitStore';
import { Habit } from '../../../../main/ets/model/Habit';
import { Entry } from '../../../../main/ets/model/Entry';
import { today } from '../../../../main/ets/common/DateUtils';

const delegator = abilityDelegatorRegistry.getAbilityDelegator();

async function clear(context: common.Context): Promise<void> {
  const store = new HabitStore();
  await store.init(context);
  const all = await store.listHabits();
  await store.deleteHabits(all.map((habit: Habit) => habit.id));
}

export default function habitStoreTest() {
  let context: common.Context;

  beforeAll(async () => {
    const ability = await delegator.getCurrentTopAbility();
    context = ability.context;
  })

  describe('HabitStoreTest', () => {
    afterEach(async () => {
      await clear(context);
    })

    it('saveRecreateAndLoadEveryField', 0, async () => {
      const first = new HabitStore();
      await first.init(context);
      const habit = new Habit();
      habit.name = 'Run';
      habit.question = 'How far did you run?';
      habit.description = 'Easy runs';
      habit.type = 1;
      habit.color = 8;
      habit.freqNum = 3;
      habit.freqDen = 7;
      habit.targetValue = 5.5;
      habit.targetType = 1;
      habit.unit = 'km';
      habit.reminderHour = 8;
      habit.reminderMinute = 30;
      habit.reminderDays = 65;
      habit.archived = true;
      const id = await first.saveHabit(habit);
      expect(id).assertLarger(0);
      await first.setEntry(id, today(), 5500, 'Park run');

      const recreated = new HabitStore();
      await recreated.init(context);
      const loaded = await recreated.getHabit(id);
      expect(loaded.id).assertEqual(id);
      expect(loaded.uuid.length).assertEqual(32);
      expect(loaded.name).assertEqual('Run');
      expect(loaded.question).assertEqual('How far did you run?');
      expect(loaded.description).assertEqual('Easy runs');
      expect(loaded.type).assertEqual(1);
      expect(loaded.color).assertEqual(8);
      expect(loaded.freqNum).assertEqual(3);
      expect(loaded.freqDen).assertEqual(7);
      expect(loaded.targetValue).assertClose(5.5, 0.000001);
      expect(loaded.targetType).assertEqual(1);
      expect(loaded.unit).assertEqual('km');
      expect(loaded.reminderHour).assertEqual(8);
      expect(loaded.reminderMinute).assertEqual(30);
      expect(loaded.reminderDays).assertEqual(65);
      expect(loaded.archived).assertTrue();
      const entries: Entry[] = await recreated.listEntries(id);
      expect(entries.length).assertEqual(1);
      expect(entries[0].habitId).assertEqual(id);
      expect(entries[0].day).assertEqual(today());
      expect(entries[0].value).assertEqual(5500);
      expect(entries[0].notes).assertEqual('Park run');
    })

    it('updateArchiveColorAndEntryReplacementPersist', 0, async () => {
      const store = new HabitStore();
      await store.init(context);
      const habit = new Habit();
      habit.name = 'Read';
      const id = await store.saveHabit(habit);
      habit.name = 'Read books';
      habit.id = id;
      expect(await store.saveHabit(habit)).assertEqual(id);
      await store.setArchived([id], true);
      await store.setColor([id], 14);
      await store.setEntry(id, today(), 2, 'first');
      await store.setEntry(id, today(), 0, 'replacement');
      const loaded = await store.getHabit(id);
      expect(loaded.name).assertEqual('Read books');
      expect(loaded.archived).assertTrue();
      expect(loaded.color).assertEqual(14);
      const entries = await store.listEntries(id);
      expect(entries.length).assertEqual(1);
      expect(entries[0].value).assertEqual(0);
      expect(entries[0].notes).assertEqual('replacement');
    })

    it('manualReorderingAndDeleteIncludeEntries', 0, async () => {
      const store = new HabitStore();
      await store.init(context);
      const one = new Habit();
      one.name = 'One';
      const oneId = await store.saveHabit(one);
      const two = new Habit();
      two.name = 'Two';
      const twoId = await store.saveHabit(two);
      await store.moveHabit(twoId, oneId);
      const reordered = await store.listHabits();
      expect(reordered[0].id).assertEqual(twoId);
      expect(reordered[0].position).assertEqual(0);
      expect(reordered[1].id).assertEqual(oneId);
      await store.setEntry(twoId, today(), 2, '');
      await store.deleteHabits([twoId]);
      expect((await store.listHabits()).length).assertEqual(1);
      expect((await store.listEntries(twoId)).length).assertEqual(0);
    })
  })
}
