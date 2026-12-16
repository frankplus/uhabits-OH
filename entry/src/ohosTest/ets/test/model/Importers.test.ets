import { abilityDelegatorRegistry } from '@kit.TestKit';
import { common } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { fileIo } from '@kit.CoreFileKit';
import { afterEach, beforeAll, beforeEach, describe, expect, it } from '@ohos/hypium';
import { HabitStore } from '../../../../main/ets/model/HabitStore';
import { Habit } from '../../../../main/ets/model/Habit';
import { Entry } from '../../../../main/ets/model/Entry';
import { today } from '../../../../main/ets/common/DateUtils';

const delegator = abilityDelegatorRegistry.getAbilityDelegator();

function writeText(path: string, text: string): void {
  const file = fileIo.openSync(path,
    fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
  try {
    fileIo.writeSync(file.fd, text);
  } finally {
    fileIo.closeSync(file);
  }
}

function habitNamed(habits: Habit[], name: string): Habit | null {
  for (let i = 0; i < habits.length; i++) {
    if (habits[i].name === name) {
      return habits[i];
    }
  }
  return null;
}

export default function importersTest() {
  let context: common.Context;
  let fixtures: string[] = [];

  beforeAll(async () => {
    const ability = await delegator.getCurrentTopAbility();
    context = ability.context;
  })

  describe('ImportersTest', () => {
    afterEach(async () => {
      const store = new HabitStore();
      await store.init(context);
      const all = await store.listHabits();
      await store.deleteHabits(all.map((habit: Habit) => habit.id));
      for (let i = 0; i < fixtures.length; i++) {
        if (fileIo.accessSync(fixtures[i])) {
          fileIo.unlinkSync(fixtures[i]);
        }
      }
      fixtures = [];
    })

    // The app's data directory is shared with the walk that ran before the tests: start every case from no habits.
    beforeEach(async () => {
      const store = new HabitStore();
      await store.init(context);
      const all = await store.listHabits();
      await store.deleteHabits(all.map((habit: Habit) => habit.id));
    })
    it('mergesALoopBackupByUuidWithoutDuplicating', 0, async () => {
      const store = new HabitStore();
      await store.init(context);
      const habit = new Habit();
      habit.name = 'Loop habit';
      const id = await store.saveHabit(habit);
      await store.setEntry(id, today(), 2, 'kept');
      const backup = await store.backupDatabase();

      const result = await store.importData(backup);
      expect(result).assertEqual(1);
      const habits = await store.listHabits();
      expect(habits.length).assertEqual(1);
      expect(habits[0].name).assertEqual('Loop habit');
      const entries = await store.listEntries(habits[0].id);
      expect(entries.length).assertEqual(1);
      expect(entries[0].value).assertEqual(2);
      expect(entries[0].notes).assertEqual('kept');
    })

    it('importsALoopBackupIntoAnEmptyStore', 0, async () => {
      const store = new HabitStore();
      await store.init(context);
      const habit = new Habit();
      habit.name = 'Restored by import';
      const id = await store.saveHabit(habit);
      await store.setEntry(id, today(), 2, 'from the backup');
      const backup = await store.backupDatabase();
      await store.deleteHabits([id]);
      expect((await store.listHabits()).length).assertEqual(0);

      const result = await store.importData(backup);
      expect(result).assertEqual(1);
      const habits = await store.listHabits();
      expect(habits.length).assertEqual(1);
      expect(habits[0].name).assertEqual('Restored by import');
      const entries = await store.listEntries(habits[0].id);
      expect(entries.length).assertEqual(1);
      expect(entries[0].notes).assertEqual('from the backup');
    })

    it('importsAHabitBullCsv', 0, async () => {
      const store = new HabitStore();
      await store.init(context);
      const path = `${context.tempDir}/habitbull-${Date.now()}.csv`;
      fixtures.push(path);
      writeText(path,
        'HabitName,HabitDescription,HabitCategory,Date,Value,Notes\n' +
        'Run,Morning run,Health,2026-01-05,1,Easy\n' +
        'Run,Morning run,Health,2026-01-06,3,\n');
      const result = await store.importData(path);
      expect(result).assertEqual(1);
      const run = habitNamed(await store.listHabits(), 'Run');
      expect(run !== null).assertTrue();
      if (run === null) {
        return;
      }
      expect(run.type).assertEqual(1);
      expect(run.description).assertEqual('Morning run');
      const entries = await store.listEntries(run.id);
      expect(entries.length).assertEqual(2);
      const values: number[] = entries.map((entry: Entry) => entry.value);
      values.sort((a: number, b: number) => a - b);
      expect(values[0]).assertEqual(2);
      expect(values[1]).assertEqual(3000);
    })

    it('importsATickmateDatabase', 0, async () => {
      const store = new HabitStore();
      await store.init(context);
      const name = `tickmate-${Date.now()}.db`;
      const fixturePath = `${context.databaseDir}/rdb/${name}`;
      fixtures.push(fixturePath);
      const fixture = await relationalStore.getRdbStore(context, {
        name: name,
        securityLevel: relationalStore.SecurityLevel.S1
      });
      await fixture.executeSql('CREATE TABLE IF NOT EXISTS tracks (_id INTEGER PRIMARY KEY, name TEXT, description TEXT)');
      await fixture.executeSql('CREATE TABLE IF NOT EXISTS track2groups (_id INTEGER PRIMARY KEY, _track_id INTEGER, _group_id INTEGER)');
      await fixture.executeSql('CREATE TABLE IF NOT EXISTS ticks (_id INTEGER PRIMARY KEY, _track_id INTEGER, year INTEGER, month INTEGER, day INTEGER)');
      await fixture.executeSql("INSERT INTO tracks (_id, name, description) VALUES (1, 'Meditate', 'Daily')");
      await fixture.executeSql('INSERT INTO ticks (_id, _track_id, year, month, day) VALUES (1, 1, 2026, 0, 5)');
      await fixture.executeSql('PRAGMA wal_checkpoint(FULL)');
      fixture.close();

      const result = await store.importData(fixturePath);
      expect(result).assertEqual(1);
      const meditate = habitNamed(await store.listHabits(), 'Meditate');
      expect(meditate !== null).assertTrue();
      if (meditate === null) {
        return;
      }
      expect(meditate.description).assertEqual('Daily');
      const entries = await store.listEntries(meditate.id);
      expect(entries.length).assertEqual(1);
      expect(entries[0].value).assertEqual(2);
    })

    it('importsARewireDatabase', 0, async () => {
      const store = new HabitStore();
      await store.init(context);
      const name = `rewire-${Date.now()}.db`;
      const fixturePath = `${context.databaseDir}/rdb/${name}`;
      fixtures.push(fixturePath);
      const fixture = await relationalStore.getRdbStore(context, {
        name: name,
        securityLevel: relationalStore.SecurityLevel.S1
      });
      await fixture.executeSql('CREATE TABLE IF NOT EXISTS habits (_id INTEGER PRIMARY KEY, name TEXT, description TEXT, schedule INTEGER, active_days TEXT, repeating_count INTEGER, days INTEGER, period INTEGER)');
      await fixture.executeSql('CREATE TABLE IF NOT EXISTS checkins (_id INTEGER PRIMARY KEY, habit_id INTEGER, date TEXT, type INTEGER)');
      await fixture.executeSql('CREATE TABLE IF NOT EXISTS UNIT (_id INTEGER PRIMARY KEY)');
      await fixture.executeSql('CREATE TABLE IF NOT EXISTS reminders (_id INTEGER PRIMARY KEY, habit_id INTEGER, time INTEGER, active_days TEXT)');
      await fixture.executeSql("INSERT INTO habits (_id, name, description, schedule, active_days, repeating_count, days, period) VALUES (1, 'Rewire habit', 'from rewire', 0, '0,1,2', 0, 0, 0)");
      await fixture.executeSql("INSERT INTO checkins (_id, habit_id, date, type) VALUES (1, 1, '20260105', 2)");
      await fixture.executeSql("INSERT INTO reminders (_id, habit_id, time, active_days) VALUES (1, 1, 480, '0,1')");
      await fixture.executeSql('PRAGMA wal_checkpoint(FULL)');
      fixture.close();

      const result = await store.importData(fixturePath);
      expect(result).assertEqual(1);
      const rewire = habitNamed(await store.listHabits(), 'Rewire habit');
      expect(rewire !== null).assertTrue();
      if (rewire === null) {
        return;
      }
      expect(rewire.freqNum).assertEqual(3);
      expect(rewire.freqDen).assertEqual(7);
      expect(rewire.reminderHour).assertEqual(8);
      expect(rewire.reminderMinute).assertEqual(0);
      const entries = await store.listEntries(rewire.id);
      expect(entries.length).assertEqual(1);
      expect(entries[0].value).assertEqual(2);
    })

    it('returnsNotRecognizedForAnUnknownFile', 0, async () => {
      const store = new HabitStore();
      await store.init(context);
      const path = `${context.tempDir}/unknown-${Date.now()}.txt`;
      fixtures.push(path);
      writeText(path, 'this is not a habit file');
      expect(await store.importData(path)).assertEqual(2);
    })

    it('returnsFailedForACorruptFile', 0, async () => {
      const store = new HabitStore();
      await store.init(context);
      const path = `${context.tempDir}/corrupt-${Date.now()}.csv`;
      fixtures.push(path);
      writeText(path,
        'HabitName,HabitDescription,HabitCategory,Date,Value,Notes\n' +
        'Run,Morning run,Health,not-a-date,1,\n');
      expect(await store.importData(path)).assertEqual(3);
    })
  })
}
