import { abilityDelegatorRegistry } from '@kit.TestKit';
import { common } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { afterEach, beforeAll, beforeEach, describe, expect, it } from '@ohos/hypium';
import { HabitStore } from '../../../../main/ets/model/HabitStore';
import { Habit } from '../../../../main/ets/model/Habit';
import { addDays, today } from '../../../../main/ets/common/DateUtils';

const delegator = abilityDelegatorRegistry.getAbilityDelegator();

function readText(path: string): string {
  return fileIo.readTextSync(path);
}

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

/** The names in the archive's central directory, in the order it lists them. */
function zipEntryNames(path: string): string[] {
  const size = fileIo.statSync(path).size;
  const buffer = new ArrayBuffer(size);
  const file = fileIo.openSync(path, fileIo.OpenMode.READ_ONLY);
  try {
    fileIo.readSync(file.fd, buffer);
  } finally {
    fileIo.closeSync(file);
  }
  const bytes = new Uint8Array(buffer);
  const view = new DataView(buffer);
  let end = -1;
  for (let i = size - 22; i >= 0; i--) {
    if (view.getUint32(i, true) === 0x06054b50) {
      end = i;
      break;
    }
  }
  if (end < 0) {
    return [];
  }
  const count = view.getUint16(end + 10, true);
  let offset = view.getUint32(end + 16, true);
  const names: string[] = [];
  for (let n = 0; n < count; n++) {
    if (view.getUint32(offset, true) !== 0x02014b50) {
      break;
    }
    const nameLength = view.getUint16(offset + 28, true);
    const extraLength = view.getUint16(offset + 30, true);
    const commentLength = view.getUint16(offset + 32, true);
    let name = '';
    for (let i = 0; i < nameLength; i++) {
      name += String.fromCharCode(bytes[offset + 46 + i]);
    }
    names.push(name);
    offset += 46 + nameLength + extraLength + commentLength;
  }
  return names;
}

export default function csvExporterTest() {
  let context: common.Context;

  beforeAll(async () => {
    const ability = await delegator.getCurrentTopAbility();
    context = ability.context;
  })

  describe('CsvExporterTest', () => {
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
    it('writesTheOriginalCsvSetAndTheZipEntries', 0, async () => {
      const store = new HabitStore();
      await store.init(context);
      const habit = new Habit();
      habit.name = 'Exercise';
      habit.question = 'Did you exercise today?';
      const id = await store.saveHabit(habit);
      await store.setEntry(id, today(), 2, 'Morning workout');
      await store.setEntry(id, addDays(today(), -1), 0, '');

      const zipPath = await store.exportCsv([id]);
      expect(zipPath.endsWith('loop-habits.zip')).assertTrue();

      const dir = `${context.filesDir}/exports`;
      expect(fileIo.accessSync(`${dir}/Habits.csv`)).assertTrue();
      expect(fileIo.accessSync(`${dir}/Scores.csv`)).assertTrue();
      expect(fileIo.accessSync(`${dir}/Checkmarks.csv`)).assertTrue();

      const habits = readText(`${dir}/Habits.csv`).split('\n');
      expect(habits[0]).assertEqual(
        'Position,Name,Type,Question,Description,FrequencyNumerator,FrequencyDenominator,Color,Unit,Target Type,Target Value,Archived?');
      expect(habits[1].startsWith('001,Exercise,YES_NO,Did you exercise today?')).assertTrue();
      expect(habits[1].indexOf('#1976D2') > 0).assertTrue();
      expect(habits[1].endsWith(',false')).assertTrue();

      const rootScores = readText(`${dir}/Scores.csv`).split('\n');
      expect(rootScores[0].startsWith('Date,')).assertTrue();
      expect(rootScores[0]).assertEqual('Date,Exercise,');
      const rootChecks = readText(`${dir}/Checkmarks.csv`).split('\n');
      expect(rootChecks[0].startsWith('Date,')).assertTrue();

      const habitChecks = readText(`${dir}/001 Exercise/Checkmarks.csv`).split('\n');
      expect(habitChecks[0]).assertEqual('Date,Value,Notes');
      expect(habitChecks[1].indexOf(',NO,') >= 0).assertTrue();
      expect(habitChecks[2].indexOf('YES_MANUAL,Morning workout') >= 0).assertTrue();

      const habitScores = readText(`${dir}/001 Exercise/Scores.csv`).split('\n');
      expect(habitScores[0]).assertEqual('Date,Score');
      const scoreValue = habitScores[1].split(',')[1];
      expect(scoreValue.length).assertEqual(6);
      expect(scoreValue.indexOf('.')).assertEqual(1);
      expect(scoreValue.substring(2).length).assertEqual(4);

      const names = zipEntryNames(zipPath);
      expect(names.indexOf('Habits.csv') >= 0).assertTrue();
      expect(names.indexOf('Scores.csv') >= 0).assertTrue();
      expect(names.indexOf('Checkmarks.csv') >= 0).assertTrue();
      expect(names.indexOf('001 Exercise/Scores.csv') >= 0).assertTrue();
      expect(names.indexOf('001 Exercise/Checkmarks.csv') >= 0).assertTrue();
    })

    it('exportsOnlyTheRequestedHabitInItsNumberedFolder', 0, async () => {
      const store = new HabitStore();
      await store.init(context);
      const first = new Habit();
      first.name = 'Exercise';
      await store.saveHabit(first);
      const second = new Habit();
      second.name = 'Run';
      const secondId = await store.saveHabit(second);

      const zipPath = await store.exportCsv([secondId]);
      const dir = `${context.filesDir}/exports`;
      expect(fileIo.accessSync(`${dir}/002 Run/Checkmarks.csv`)).assertTrue();
      const names = zipEntryNames(zipPath);
      expect(names.indexOf('002 Run/Checkmarks.csv') >= 0).assertTrue();
      expect(names.indexOf('001 Exercise/Checkmarks.csv') >= 0).assertFalse();
    })
  })
}
