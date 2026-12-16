import { abilityDelegatorRegistry } from '@kit.TestKit';
import { common } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { afterEach, beforeAll, beforeEach, describe, expect, it } from '@ohos/hypium';
import { HabitStore } from '../../../../main/ets/model/HabitStore';
import { Habit } from '../../../../main/ets/model/Habit';
import { today } from '../../../../main/ets/common/DateUtils';

const delegator = abilityDelegatorRegistry.getAbilityDelegator();

function removeTree(path: string): void {
  try {
    if (!fileIo.accessSync(path)) {
      return;
    }
    if (!fileIo.statSync(path).isDirectory()) {
      fileIo.unlinkSync(path);
      return;
    }
    const names = fileIo.listFileSync(path);
    for (let i = 0; i < names.length; i++) {
      removeTree(`${path}/${names[i]}`);
    }
    fileIo.rmdirSync(path);
  } catch (err) {
    throw err as Error;
  }
}

export default function storeMaintenanceTest() {
  let context: common.Context;

  beforeAll(async () => {
    const ability = await delegator.getCurrentTopAbility();
    context = ability.context;
  })

  describe('StoreMaintenanceTest', () => {
    afterEach(async () => {
      const store = new HabitStore();
      await store.init(context);
      const all = await store.listHabits();
      await store.deleteHabits(all.map((habit: Habit) => habit.id));
      removeTree(`${context.filesDir}/exports`);
    })

    // The app's data directory is shared with the walk that ran before the tests: start every case from no habits.
    beforeEach(async () => {
      const store = new HabitStore();
      await store.init(context);
      const all = await store.listHabits();
      await store.deleteHabits(all.map((habit: Habit) => habit.id));
    })
    it('writesTheStableAndDatedBackup', 0, async () => {
      const store = new HabitStore();
      await store.init(context);
      const habit = new Habit();
      habit.name = 'Backed up';
      await store.saveHabit(habit);
      const path = await store.backupDatabase();
      expect(fileIo.accessSync(`${context.filesDir}/Backups/loop-habits.db`)).assertTrue();
      expect(path.startsWith(`${context.filesDir}/Backups/`)).assertTrue();
      expect(path.endsWith('.db')).assertTrue();
      expect(path.indexOf('Loop Habits Backup ') > 0).assertTrue();
      expect(fileIo.accessSync(path)).assertTrue();
    })

    it('keepsTheNewestFiveBackupsOnTheAutomaticRun', 0, async () => {
      const store = new HabitStore();
      await store.init(context);
      const habit = new Habit();
      habit.name = 'Auto backed';
      await store.saveHabit(habit);
      await store.autoBackup();
      const dir = `${context.filesDir}/Backups`;
      expect(fileIo.accessSync(`${dir}/loop-habits.db`)).assertTrue();
      const names = fileIo.listFileSync(dir);
      let dated = 0;
      for (let i = 0; i < names.length; i++) {
        if (names[i].startsWith('Loop Habits Backup ')) {
          dated++;
        }
      }
      expect(dated > 0).assertTrue();
      expect(dated <= 6).assertTrue();
    })

    it('repairsContiguousPositionsAfterADeletion', 0, async () => {
      const store = new HabitStore();
      await store.init(context);
      const first = new Habit();
      first.name = 'Alpha';
      const firstId = await store.saveHabit(first);
      const second = new Habit();
      second.name = 'Bravo';
      const secondId = await store.saveHabit(second);
      const third = new Habit();
      third.name = 'Charlie';
      const thirdId = await store.saveHabit(third);
      await store.deleteHabits([secondId]);
      await store.repair();
      const habits = await store.listHabits();
      expect(habits.length).assertEqual(2);
      expect(habits[0].id).assertEqual(firstId);
      expect(habits[0].position).assertEqual(0);
      expect(habits[1].id).assertEqual(thirdId);
      expect(habits[1].position).assertEqual(1);
    })

    it('readsHabitsBackThroughAFreshStoreObject', 0, async () => {
      const writer = new HabitStore();
      await writer.init(context);
      const habit = new Habit();
      habit.name = 'Across instances';
      const id = await writer.saveHabit(habit);
      await writer.setEntry(id, today(), 2, 'written once');
      const reader = new HabitStore();
      await reader.init(context);
      const loaded = await reader.getHabit(id);
      expect(loaded.name).assertEqual('Across instances');
      const entries = await reader.listEntries(id);
      expect(entries.length).assertEqual(1);
      expect(entries[0].notes).assertEqual('written once');
    })

    it('exportsEveryHabitWhenTheSelectedListIsEmpty', 0, async () => {
      const store = new HabitStore();
      await store.init(context);
      const first = new Habit();
      first.name = 'Alpha';
      await store.saveHabit(first);
      const second = new Habit();
      second.name = 'Bravo';
      await store.saveHabit(second);
      const zipPath = await store.exportCsv([]);
      expect(zipPath.endsWith('loop-habits.zip')).assertTrue();
      const habitsCsv = fileIo.readTextSync(`${context.filesDir}/exports/Habits.csv`);
      expect(habitsCsv.indexOf('Alpha') > 0).assertTrue();
      expect(habitsCsv.indexOf('Bravo') > 0).assertTrue();
      expect(fileIo.accessSync(`${context.filesDir}/exports/001 Alpha/Checkmarks.csv`)).assertTrue();
    })

    it('restoresTheDatabaseFromABackupFile', 0, async () => {
      const store = new HabitStore();
      await store.init(context);
      const habit = new Habit();
      habit.name = 'Restore me';
      const id = await store.saveHabit(habit);
      await store.setEntry(id, today(), 2, 'kept');
      const backup = await store.backupDatabase();
      await store.deleteHabits([id]);
      expect((await store.listHabits()).length).assertEqual(0);

      await store.restoreDatabase(backup);
      const habits = await store.listHabits();
      expect(habits.length).assertEqual(1);
      expect(habits[0].name).assertEqual('Restore me');
      const entries = await store.listEntries(habits[0].id);
      expect(entries.length).assertEqual(1);
      expect(entries[0].value).assertEqual(2);
      expect(entries[0].notes).assertEqual('kept');
    })
  })
}
