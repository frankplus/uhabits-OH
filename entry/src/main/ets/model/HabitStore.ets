// Relational persistence for habits and daily entries. Every mutation is committed before it resolves.
import { common } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { util } from '@kit.ArkTS';
import { Entry } from './Entry';
import { Habit } from './Habit';

const TAG = 'HabitStore';
const HABITS = 'habits';
const ENTRIES = 'entries';
const HABIT_COLUMNS: string[] = [
  'id', 'uuid', 'name', 'question', 'description', 'type', 'color', 'freq_num', 'freq_den',
  'target_value', 'target_type', 'unit', 'reminder_hour', 'reminder_minute', 'reminder_days',
  'archived', 'position'
];
const ENTRY_COLUMNS: string[] = ['id', 'habit_id', 'day', 'value', 'notes'];

export class HabitStore {
  private static instance: HabitStore | null = null;
  private db: relationalStore.RdbStore | null = null;

  static getInstance(): HabitStore {
    if (HabitStore.instance === null) {
      HabitStore.instance = new HabitStore();
    }
    return HabitStore.instance;
  }

  async init(context: common.Context): Promise<void> {
    if (this.db !== null) {
      return;
    }
    try {
      this.db = await relationalStore.getRdbStore(context, {
        name: 'loop.db',
        securityLevel: relationalStore.SecurityLevel.S1
      });
      await this.db.executeSql(`CREATE TABLE IF NOT EXISTS ${HABITS} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        question TEXT NOT NULL DEFAULT '',
        description TEXT NOT NULL DEFAULT '',
        type INTEGER NOT NULL DEFAULT 0,
        color INTEGER NOT NULL DEFAULT 11,
        freq_num INTEGER NOT NULL DEFAULT 1,
        freq_den INTEGER NOT NULL DEFAULT 1,
        target_value REAL NOT NULL DEFAULT 0,
        target_type INTEGER NOT NULL DEFAULT 0,
        unit TEXT NOT NULL DEFAULT '',
        reminder_hour INTEGER NOT NULL DEFAULT -1,
        reminder_minute INTEGER NOT NULL DEFAULT -1,
        reminder_days INTEGER NOT NULL DEFAULT 127,
        archived INTEGER NOT NULL DEFAULT 0,
        position INTEGER NOT NULL DEFAULT 0
      )`);
      await this.db.executeSql(`CREATE TABLE IF NOT EXISTS ${ENTRIES} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        habit_id INTEGER NOT NULL,
        day INTEGER NOT NULL,
        value INTEGER NOT NULL DEFAULT -1,
        notes TEXT NOT NULL DEFAULT '',
        UNIQUE(habit_id, day),
        FOREIGN KEY(habit_id) REFERENCES ${HABITS}(id) ON DELETE CASCADE
      )`);
      await this.db.executeSql('PRAGMA foreign_keys = ON');
    } catch (err) {
      hilog.error(0x0001, TAG, 'init failed: %{public}s', JSON.stringify(err));
      this.db = null;
      throw err as Error;
    }
  }

  private requireDb(): relationalStore.RdbStore {
    if (this.db === null) {
      throw new Error('HabitStore.init must complete before use');
    }
    return this.db;
  }

  private habitFromRow(row: relationalStore.ResultSet): Habit {
    try {
      const habit = new Habit();
    habit.id = row.getLong(row.getColumnIndex('id'));
    habit.uuid = row.getString(row.getColumnIndex('uuid'));
    habit.name = row.getString(row.getColumnIndex('name'));
    habit.question = row.getString(row.getColumnIndex('question'));
    habit.description = row.getString(row.getColumnIndex('description'));
    habit.type = row.getLong(row.getColumnIndex('type'));
    habit.color = row.getLong(row.getColumnIndex('color'));
    habit.freqNum = row.getLong(row.getColumnIndex('freq_num'));
    habit.freqDen = row.getLong(row.getColumnIndex('freq_den'));
    habit.targetValue = row.getDouble(row.getColumnIndex('target_value'));
    habit.targetType = row.getLong(row.getColumnIndex('target_type'));
    habit.unit = row.getString(row.getColumnIndex('unit'));
    habit.reminderHour = row.getLong(row.getColumnIndex('reminder_hour'));
    habit.reminderMinute = row.getLong(row.getColumnIndex('reminder_minute'));
    habit.reminderDays = row.getLong(row.getColumnIndex('reminder_days'));
    habit.archived = row.getLong(row.getColumnIndex('archived')) !== 0;
    habit.position = row.getLong(row.getColumnIndex('position'));
      return habit;
    } catch (err) {
      hilog.error(0x0001, TAG, 'habitFromRow failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  private entryFromRow(row: relationalStore.ResultSet): Entry {
    try {
      const entry = new Entry();
    entry.id = row.getLong(row.getColumnIndex('id'));
    entry.habitId = row.getLong(row.getColumnIndex('habit_id'));
    entry.day = row.getLong(row.getColumnIndex('day'));
    entry.value = row.getLong(row.getColumnIndex('value'));
    entry.notes = row.getString(row.getColumnIndex('notes'));
      return entry;
    } catch (err) {
      hilog.error(0x0001, TAG, 'entryFromRow failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  private bucket(habit: Habit): relationalStore.ValuesBucket {
    return {
      uuid: habit.uuid,
      name: habit.name,
      question: habit.question,
      description: habit.description,
      type: habit.type,
      color: habit.color,
      freq_num: habit.freqNum,
      freq_den: habit.freqDen,
      target_value: habit.targetValue,
      target_type: habit.targetType,
      unit: habit.unit,
      reminder_hour: habit.reminderHour,
      reminder_minute: habit.reminderMinute,
      reminder_days: habit.reminderDays,
      archived: habit.archived ? 1 : 0,
      position: habit.position
    };
  }

  async listHabits(): Promise<Habit[]> {
    try {
      const predicates = new relationalStore.RdbPredicates(HABITS);
      predicates.orderByAsc('position').orderByAsc('id');
      const rows = await this.requireDb().query(predicates, HABIT_COLUMNS);
      const habits: Habit[] = [];
      while (rows.goToNextRow()) {
        habits.push(this.habitFromRow(rows));
      }
      rows.close();
      return habits;
    } catch (err) {
      hilog.error(0x0001, TAG, 'listHabits failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  async getHabit(id: number): Promise<Habit> {
    try {
      const predicates = new relationalStore.RdbPredicates(HABITS);
      predicates.equalTo('id', id);
      const rows = await this.requireDb().query(predicates, HABIT_COLUMNS);
      if (!rows.goToFirstRow()) {
        rows.close();
        throw new Error(`Habit ${id} not found`);
      }
      const habit = this.habitFromRow(rows);
      rows.close();
      return habit;
    } catch (err) {
      hilog.error(0x0001, TAG, 'getHabit failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  async saveHabit(habit: Habit): Promise<number> {
    try {
      const db = this.requireDb();
      if (habit.uuid.length === 0) {
        habit.uuid = util.generateRandomUUID(true).replace(/-/g, '');
      }
      if (habit.freqNum === habit.freqDen) {
        habit.freqNum = 1;
        habit.freqDen = 1;
      }
      if (habit.id > 0) {
        const predicates = new relationalStore.RdbPredicates(HABITS);
        predicates.equalTo('id', habit.id);
        const changed = await db.update(this.bucket(habit), predicates);
        if (changed !== 1) {
          throw new Error(`Habit ${habit.id} could not be updated`);
        }
        return habit.id;
      }
      const existing = await this.listHabits();
      habit.position = existing.length;
      habit.id = await db.insert(HABITS, this.bucket(habit));
      return habit.id;
    } catch (err) {
      hilog.error(0x0001, TAG, 'saveHabit failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  async deleteHabits(ids: number[]): Promise<void> {
    try {
      const db = this.requireDb();
      for (const id of ids.slice()) {
        const entryPredicates = new relationalStore.RdbPredicates(ENTRIES);
        entryPredicates.equalTo('habit_id', id);
        await db.delete(entryPredicates);
        const habitPredicates = new relationalStore.RdbPredicates(HABITS);
        habitPredicates.equalTo('id', id);
        await db.delete(habitPredicates);
      }
    } catch (err) {
      hilog.error(0x0001, TAG, 'deleteHabits failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  async setArchived(ids: number[], archived: boolean): Promise<void> {
    try {
      const db = this.requireDb();
      for (const id of ids.slice()) {
        const predicates = new relationalStore.RdbPredicates(HABITS);
        predicates.equalTo('id', id);
        await db.update({ archived: archived ? 1 : 0 }, predicates);
      }
    } catch (err) {
      hilog.error(0x0001, TAG, 'setArchived failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  async setColor(ids: number[], color: number): Promise<void> {
    try {
      const db = this.requireDb();
      for (const id of ids.slice()) {
        const predicates = new relationalStore.RdbPredicates(HABITS);
        predicates.equalTo('id', id);
        await db.update({ color: color }, predicates);
      }
    } catch (err) {
      hilog.error(0x0001, TAG, 'setColor failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  async moveHabit(id: number, targetId: number): Promise<void> {
    try {
      const habits = await this.listHabits();
      const from = habits.findIndex((habit: Habit) => habit.id === id);
      const to = habits.findIndex((habit: Habit) => habit.id === targetId);
      if (from < 0 || to < 0 || from === to) {
        return;
      }
      const moved = habits.splice(from, 1)[0];
      habits.splice(to, 0, moved);
      const db = this.requireDb();
      for (let index = 0; index < habits.length; index++) {
        const predicates = new relationalStore.RdbPredicates(HABITS);
        predicates.equalTo('id', habits[index].id);
        await db.update({ position: index }, predicates);
      }
    } catch (err) {
      hilog.error(0x0001, TAG, 'moveHabit failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  async listEntries(habitId: number): Promise<Entry[]> {
    try {
      const predicates = new relationalStore.RdbPredicates(ENTRIES);
      predicates.equalTo('habit_id', habitId).orderByDesc('day');
      const rows = await this.requireDb().query(predicates, ENTRY_COLUMNS);
      const entries: Entry[] = [];
      while (rows.goToNextRow()) {
        entries.push(this.entryFromRow(rows));
      }
      rows.close();
      return entries;
    } catch (err) {
      hilog.error(0x0001, TAG, 'listEntries failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  async setEntry(habitId: number, day: number, value: number, notes: string): Promise<void> {
    try {
      const db = this.requireDb();
      const predicates = new relationalStore.RdbPredicates(ENTRIES);
      predicates.equalTo('habit_id', habitId).equalTo('day', day);
      const bucket: relationalStore.ValuesBucket = {
        habit_id: habitId,
        day: day,
        value: Math.round(value),
        notes: notes
      };
      const updated = await db.update({ value: Math.round(value), notes: notes }, predicates);
      if (updated === 0) {
        await db.insert(ENTRIES, bucket);
      }
    } catch (err) {
      hilog.error(0x0001, TAG, 'setEntry failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }
}
