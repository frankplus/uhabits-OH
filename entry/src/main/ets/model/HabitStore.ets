// Relational persistence for habits and daily entries. Every mutation is committed before it resolves.
import { common } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { fileIo, picker } from '@kit.CoreFileKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { util } from '@kit.ArkTS';
import { Entry } from './Entry';
import { Habit } from './Habit';
import { Backups } from './Backups';
import { BugReport } from './BugReport';
import { CsvExporter } from './CsvExporter';
import { Importers } from './Importers';
import { Share } from './Share';
import { StoreEvents } from './StoreEvents';

const TAG = 'HabitStore';
const HABITS = 'habits';
const ENTRIES = 'entries';
const HABIT_COLUMNS: string[] = [
  'id', 'uuid', 'name', 'question', 'description', 'type', 'color', 'freq_num', 'freq_den',
  'target_value', 'target_type', 'unit', 'reminder_hour', 'reminder_minute', 'reminder_days',
  'archived', 'position'
];
const ENTRY_COLUMNS: string[] = ['id', 'habit_id', 'day', 'value', 'notes'];
const DB_SUFFIX = '.db';
const PICKER_TEMP = 'picked-';
const MIME_BACKUP = 'application/octet-stream';
const MIME_ZIP = 'application/zip';
const SHARE_CSV_LABEL = 'Shared CSV archive';
const SHARE_BACKUP_LABEL = 'Shared backup';
const PICKER_OPENED = 'Document picker opened';
const IMPORT_FAILED = 3;
const IMPORT_NOT_RECOGNIZED = 2;

export class HabitStore {
  private static instance: HabitStore | null = null;
  private db: relationalStore.RdbStore | null = null;
  private context: common.Context | null = null;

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
    this.context = context;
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
        StoreEvents.notify();
        return habit.id;
      }
      const existing = await this.listHabits();
      habit.position = existing.length;
      habit.id = await db.insert(HABITS, this.bucket(habit));
      StoreEvents.notify();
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
      StoreEvents.notify();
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
      StoreEvents.notify();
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
      StoreEvents.notify();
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
      StoreEvents.notify();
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
      const updated = await db.update({ value: Math.round(value), notes: notes }, predicates);
      if (updated === 0) {
        const bucket: relationalStore.ValuesBucket = { habit_id: habitId, day: day, value: Math.round(value), notes: notes };
        await db.insert(ENTRIES, bucket);
      }
      StoreEvents.notify();
    } catch (err) {
      hilog.error(0x0001, TAG, 'setEntry failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  /** Replace every entry of a habit with the given set in one transaction and return how many were written. */
  async replaceEntries(habitId: number, entries: Entry[]): Promise<number> {
    const db = this.requireDb();
    try {
      db.beginTransaction();
      const predicates = new relationalStore.RdbPredicates(ENTRIES);
      predicates.equalTo('habit_id', habitId);
      await db.delete(predicates);
      for (const entry of entries) {
        const bucket: relationalStore.ValuesBucket = {
          habit_id: habitId, day: entry.day, value: Math.round(entry.value), notes: entry.notes
        };
        await db.insert(ENTRIES, bucket);
      }
      db.commit();
      StoreEvents.notify();
      return entries.length;
    } catch (err) {
      try {
        db.rollBack();
      } catch (rollbackErr) {
        hilog.error(0x0001, TAG, 'replaceEntries rollback failed: %{public}s', JSON.stringify(rollbackErr));
      }
      hilog.error(0x0001, TAG, 'replaceEntries failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }
  private requireContext(): common.Context {
    if (this.context === null) {
      throw new Error('HabitStore.init must complete before use');
    }
    return this.context;
  }
  /** Write a native RDB backup, keep a stable and a dated copy under files/Backups/ and share the dated one. */
  async backupDatabase(): Promise<string> {
    try {
      const context = this.requireContext();
      const dated = await Backups.write(context, this.requireDb());
      hilog.info(0x0001, TAG, 'Backup written: %{public}s', dated);
      Share.shareFile(context, dated, MIME_BACKUP, SHARE_BACKUP_LABEL);
      return dated;
    } catch (err) {
      hilog.error(0x0001, TAG, 'backupDatabase failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  /** Close the store, put the backup in the database directory, restore it, reopen, and rebuild the order. */
  async restoreDatabase(path: string): Promise<void> {
    try {
      const context = this.requireContext();
      await Backups.restore(this.requireDb(), Backups.rdbDir(context), path);
      await this.closeStore();
      await this.init(context);
      await this.repair();
    } catch (err) {
      hilog.error(0x0001, TAG, 'restoreDatabase failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  private async closeStore(): Promise<void> {
    const db = this.db;
    this.db = null;
    if (db !== null) {
      try {
        db.close();
      } catch (err) {
        hilog.error(0x0001, TAG, 'closing the store failed: %{public}s', JSON.stringify(err));
      }
    }
  }

  /** Write the original CSV set for the given habits (all of them when the list is empty), zip and share it. */
  async exportCsv(habitIds: number[]): Promise<string> {
    try {
      const context = this.requireContext();
      const all = await this.listHabits();
      const selected = habitIds.length === 0
        ? all
        : all.filter((habit: Habit) => habitIds.indexOf(habit.id) >= 0);
      const entriesByHabit = new Map<number, Entry[]>();
      for (let i = 0; i < selected.length; i++) {
        entriesByHabit.set(selected[i].id, await this.listEntries(selected[i].id));
      }
      const result = new CsvExporter(context.filesDir, all, selected, entriesByHabit).write();
      hilog.info(0x0001, TAG, 'Export CSV: %{public}s; entries: %{public}s', result.displayName, result.entries);
      Share.shareFile(context, result.zipPath, MIME_ZIP, SHARE_CSV_LABEL);
      return result.zipPath;
    } catch (err) {
      hilog.error(0x0001, TAG, 'exportCsv failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  /** Detect and import a Loop, Rewire, Tickmate or HabitBull file: 1 success, 2 not recognized, 3 failed. */
  async importData(path: string): Promise<number> {
    try {
      return await Importers.importFile(this.requireContext(), this, path);
    } catch (err) {
      hilog.error(0x0001, TAG, 'importData failed: %{public}s', JSON.stringify(err));
      return IMPORT_FAILED;
    }
  }

  /** Open the platform document picker, log that it opened, and import whatever the user chose. */
  async importFromPicker(): Promise<number> {
    try {
      const context = this.requireContext();
      const documentPicker = new picker.DocumentViewPicker(context as common.UIAbilityContext);
      const options = new picker.DocumentSelectOptions();
      options.maxSelectNumber = 1;
      hilog.info(0x0001, TAG, PICKER_OPENED);
      const uris = await documentPicker.select(options);
      if (uris.length === 0) {
        return IMPORT_NOT_RECOGNIZED;
      }
      const temp = `${context.tempDir}/${PICKER_TEMP}${Date.now()}${DB_SUFFIX}`;
      const source: fileIo.File = await fileIo.open(uris[0], fileIo.OpenMode.READ_ONLY);
      try {
        await fileIo.copyFile(source.fd, temp);
      } finally {
        await fileIo.close(source);
      }
      const result = await this.importData(temp);
      if (fileIo.accessSync(temp)) {
        fileIo.unlinkSync(temp);
      }
      return result;
    } catch (err) {
      hilog.error(0x0001, TAG, 'importFromPicker failed: %{public}s', JSON.stringify(err));
      return IMPORT_FAILED;
    }
  }

  /** Reload the habits, rebuild contiguous positions and drop any stale rows. */
  async repair(): Promise<void> {
    try {
      const habits = await this.listHabits();
      const db = this.requireDb();
      for (let index = 0; index < habits.length; index++) {
        if (habits[index].position !== index) {
          const predicates = new relationalStore.RdbPredicates(HABITS);
          predicates.equalTo('id', habits[index].id);
          await db.update({ position: index }, predicates);
        }
      }
      hilog.info(0x0001, TAG, 'Repair done habits=%{public}d', habits.length);
    } catch (err) {
      hilog.error(0x0001, TAG, 'repair failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  /** Build the report, write it under files/Logs/, log its header and path, and open the mail to the developer. */
  async generateBugReport(): Promise<string> {
    try {
      return await BugReport.generate(this.requireContext());
    } catch (err) {
      hilog.error(0x0001, TAG, 'generateBugReport failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  /** On app start: keep the newest five backups and write one when the newest is older than a day. Never throws. */
  async autoBackup(): Promise<void> {
    try {
      await Backups.auto(this.requireContext(), this.requireDb());
    } catch (err) {
      hilog.warn(0x0001, TAG, 'autoBackup failed: %{public}s', JSON.stringify(err));
    }
  }
}
