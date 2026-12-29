// The SQLite importers: a Loop backup (the original's Habits/Repetitions or the port's own habits/entries, merged
// by UUID, never replacing the database), a Rewire database and a Tickmate database. A foreign SQLite file is
// copied into the app's database directory, opened with relationalStore and read; the copy is removed afterwards.
import { common } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { fileIo } from '@kit.CoreFileKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Habit } from './Habit';
import { Entry } from './Entry';
import { ImportTarget } from './ImportTarget';
import { dayFromParts, dayFromDate } from '../common/DateUtils';
import { YES_MANUAL } from '../common/HabitMath';

const TAG = 'SqlImporters';
const RESULT_SUCCESS = 1;
const RESULT_NOT_RECOGNIZED = 2;
const RDB_DIR = 'rdb';
const IMPORT_PREFIX = 'import-';
const DB_SUFFIX = '.db';
const DATABASE_VERSION = 25;
const REWIRE_PERIODS: number[] = [7, 31, 365];

function parseIntOr(raw: string, fallback: number): number {
  const value = Number.parseInt(raw.trim(), 10);
  return Number.isNaN(value) ? fallback : value;
}

/** Rewire stores the date as yyyyMMdd. */
function parseRewireDate(raw: string): number {
  const year = parseIntOr(raw.substring(0, 4), 1970);
  const month = parseIntOr(raw.substring(4, 6), 1);
  const day = parseIntOr(raw.substring(6, 8), 1);
  return dayFromParts(year, month - 1, day);
}

/** Rewire's weekday list as the port's mask (bit 0 Monday .. bit 6 Sunday), as the original shifts it. */
function reminderMask(activeDays: string): number {
  let mask = 0;
  const parts = activeDays.split(',');
  for (let i = 0; i < parts.length; i++) {
    const value = parseIntOr(parts[i], -1);
    if (value >= 0) {
      mask = mask | (1 << ((value + 1) % 7));
    }
  }
  return mask;
}

function hasTable(tables: string[], want: string): boolean {
  for (let i = 0; i < tables.length; i++) {
    if (tables[i].toLowerCase() === want.toLowerCase()) {
      return true;
    }
  }
  return false;
}

/** A result-set row read by column name, so a foreign schema's missing column reads as its default. */
class Row {
  private rs: relationalStore.ResultSet;
  private columns: Map<string, number> = new Map();

  constructor(rs: relationalStore.ResultSet) {
    this.rs = rs;
    const names = rs.getColumnNames();
    for (let i = 0; i < names.length; i++) {
      this.columns.set(names[i].toLowerCase(), i);
    }
  }

  has(name: string): boolean {
    return this.columns.has(name.toLowerCase());
  }

  long(name: string): number {
    const index = this.columns.get(name.toLowerCase());
    if (index === undefined || this.rs.isColumnNull(index)) {
      return 0;
    }
    return this.rs.getLong(index);
  }

  double(name: string): number {
    const index = this.columns.get(name.toLowerCase());
    if (index === undefined || this.rs.isColumnNull(index)) {
      return 0;
    }
    return this.rs.getDouble(index);
  }

  text(name: string): string {
    const index = this.columns.get(name.toLowerCase());
    if (index === undefined || this.rs.isColumnNull(index)) {
      return '';
    }
    return this.rs.getString(index);
  }
}

/** Loop's own backup: a habits table with a repetitions table (the original) or the port's entries table. */
function isLoop(tables: string[]): boolean {
  return hasTable(tables, 'habits') && (hasTable(tables, 'repetitions') || hasTable(tables, 'entries'));
}

function isRewire(tables: string[]): boolean {
  return hasTable(tables, 'checkins') && hasTable(tables, 'unit');
}

function isTickmate(tables: string[]): boolean {
  return hasTable(tables, 'tracks') && hasTable(tables, 'track2groups');
}

export class SqlImporters {
  /** Copy the SQLite file into the database directory, open it, run whichever importer it matches, and clean up. */
  static async importSqlite(context: common.Context, store: ImportTarget, path: string): Promise<number> {
    const name = `${IMPORT_PREFIX}${Date.now()}${DB_SUFFIX}`;
    const dir = `${context.databaseDir}/${RDB_DIR}`;
    const target = `${dir}/${name}`;
    let db: relationalStore.RdbStore | null = null;
    try {
      if (!fileIo.accessSync(dir)) {
        fileIo.mkdirSync(dir, true);
      }
      await fileIo.copyFile(path, target);
      // A foreign SQLite file may be in WAL mode: copy its sidecar files too, or the copy loses the newest rows.
      const sidecars: string[] = ['-wal', '-shm'];
      for (let i = 0; i < sidecars.length; i++) {
        if (fileIo.accessSync(path + sidecars[i])) {
          await fileIo.copyFile(path + sidecars[i], target + sidecars[i]);
        }
      }
      db = await relationalStore.getRdbStore(context, {
        name: name,
        securityLevel: relationalStore.SecurityLevel.S1
      });
      const tables = await SqlImporters.tableNames(db);
      let handled = false;
      if (isLoop(tables) && db.version <= DATABASE_VERSION) {
        await SqlImporters.importLoop(db, tables, store);
        handled = true;
      }
      if (isRewire(tables)) {
        await SqlImporters.importRewire(db, tables, store);
        handled = true;
      }
      if (isTickmate(tables)) {
        await SqlImporters.importTickmate(db, tables, store);
        handled = true;
      }
      if (!handled) {
        return RESULT_NOT_RECOGNIZED;
      }
      await store.repair();
      return RESULT_SUCCESS;
    } finally {
      if (db !== null) {
        try {
          db.close();
        } catch (err) {
          hilog.error(0x0001, TAG, 'closing the imported store failed: %{public}s', JSON.stringify(err));
        }
      }
      try {
        const cleanup: string[] = [target, target + '-wal', target + '-shm'];
        for (let i = 0; i < cleanup.length; i++) {
          if (fileIo.accessSync(cleanup[i])) {
            fileIo.unlinkSync(cleanup[i]);
          }
        }
      } catch (err) {
        hilog.error(0x0001, TAG, 'removing the import copy failed: %{public}s', JSON.stringify(err));
      }
    }
  }

  private static async tableNames(db: relationalStore.RdbStore): Promise<string[]> {
    try {
      const rows = await db.querySql("select name from sqlite_master where type = 'table'");
      const names: string[] = [];
      while (rows.goToNextRow()) {
        names.push(rows.getString(0));
      }
      rows.close();
      return names;
    } catch (err) {
      hilog.error(0x0001, TAG, 'reading the table names failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  /** Merge a Loop backup by UUID: an existing habit is updated, a new one appended, never a replacement. */
  private static async importLoop(db: relationalStore.RdbStore, tables: string[], store: ImportTarget): Promise<void> {
    const byUuid = new Map<string, Habit>();
    const existing = await store.listHabits();
    for (let i = 0; i < existing.length; i++) {
      byUuid.set(existing[i].uuid, existing[i]);
    }
    const habitsTable = hasTable(tables, 'repetitions') ? 'Habits' : 'habits';
    const entriesTable = hasTable(tables, 'repetitions') ? 'Repetitions' : 'entries';
    const rows = await db.querySql(`select * from ${habitsTable}`);
    const imported: Habit[] = [];
    const sourceIds: number[] = [];
    while (rows.goToNextRow()) {
      const row = new Row(rows);
      const habit = new Habit();
      habit.uuid = row.text('uuid');
      habit.name = row.text('name');
      habit.question = row.text('question');
      habit.description = row.text('description');
      habit.type = row.long('type');
      habit.color = row.long('color');
      habit.freqNum = row.long('freq_num') > 0 ? row.long('freq_num') : 1;
      habit.freqDen = row.long('freq_den') > 0 ? row.long('freq_den') : 1;
      habit.targetValue = row.double('target_value');
      habit.targetType = row.long('target_type');
      habit.unit = row.text('unit');
      habit.reminderHour = row.has('reminder_hour') ? row.long('reminder_hour') : -1;
      habit.reminderMinute = row.has('reminder_minute') ? row.long('reminder_minute')
        : (row.has('reminder_min') ? row.long('reminder_min') : -1);
      habit.reminderDays = row.has('reminder_days') ? row.long('reminder_days') : 0;
      habit.archived = row.long('archived') !== 0;
      imported.push(habit);
      sourceIds.push(row.long('id'));
    }
    rows.close();

    for (let i = 0; i < imported.length; i++) {
      const habit = imported[i];
      const found = byUuid.get(habit.uuid);
      if (found === undefined) {
        await store.saveHabit(habit);
      } else {
        habit.id = found.id;
        habit.position = found.position;
        await store.saveHabit(habit);
      }
      await SqlImporters.importLoopEntries(db, entriesTable, sourceIds[i], habit.id, store);
    }
  }

  private static async importLoopEntries(db: relationalStore.RdbStore, entriesTable: string,
    sourceId: number, habitId: number, store: ImportTarget): Promise<void> {
    const original = entriesTable === 'Repetitions';
    const column = original ? 'habit' : 'habit_id';
    const rows = await db.querySql(`select * from ${entriesTable} where ${column} = ?`, [sourceId]);
    const entries: Entry[] = [];
    while (rows.goToNextRow()) {
      const row = new Row(rows);
      const entry = new Entry();
      entry.day = original ? dayFromDate(new Date(row.long('timestamp'))) : row.long('day');
      entry.value = row.long('value');
      entry.notes = row.text('notes');
      entries.push(entry);
    }
    rows.close();
    const current = await store.listEntries(habitId);
    for (let i = 0; i < entries.length; i++) {
      const entry = entries[i];
      const match = current.find((item: Entry) => item.day === entry.day);
      if (match === undefined || match.value !== entry.value || match.notes !== entry.notes) {
        await store.setEntry(habitId, entry.day, entry.value, entry.notes);
      }
    }
  }

  private static async importTickmate(db: relationalStore.RdbStore, tables: string[], store: ImportTarget): Promise<void> {
    const rows = await db.querySql('select * from tracks');
    const tracks: Habit[] = [];
    const trackIds: number[] = [];
    while (rows.goToNextRow()) {
      const row = new Row(rows);
      const habit = new Habit();
      habit.name = row.text('name');
      habit.description = row.text('description');
      tracks.push(habit);
      trackIds.push(row.long('_id'));
    }
    rows.close();
    for (let i = 0; i < tracks.length; i++) {
      const habit = tracks[i];
      await store.saveHabit(habit);
      const ticks = await db.querySql('select distinct year, month, day from ticks where _track_id = ?', [trackIds[i]]);
      while (ticks.goToNextRow()) {
        const row = new Row(ticks);
        const day = dayFromParts(row.long('year'), row.long('month'), row.long('day'));
        await store.setEntry(habit.id, day, YES_MANUAL, '');
      }
      ticks.close();
    }
  }

  private static async importRewire(db: relationalStore.RdbStore, tables: string[], store: ImportTarget): Promise<void> {
    const rows = await db.querySql('select * from habits');
    const habits: Habit[] = [];
    const rewireIds: number[] = [];
    while (rows.goToNextRow()) {
      const row = new Row(rows);
      const habit = new Habit();
      habit.name = row.text('name');
      habit.description = row.text('description');
      const schedule = row.long('schedule');
      const activeDays = row.text('active_days');
      const repeatingCount = row.long('repeating_count');
      const days = row.long('days');
      const periodIndex = row.long('period');
      if (schedule === 0) {
        const parts = activeDays.split(',');
        habit.freqNum = parts.length > 0 && parts[0].length > 0 ? parts.length : 1;
        habit.freqDen = 7;
      } else if (schedule === 1) {
        habit.freqNum = days > 0 ? days : 1;
        habit.freqDen = periodIndex >= 0 && periodIndex < REWIRE_PERIODS.length ? REWIRE_PERIODS[periodIndex] : 7;
      } else if (schedule === 2) {
        habit.freqNum = 1;
        habit.freqDen = repeatingCount > 0 ? repeatingCount : 1;
      } else {
        throw new Error(`Unsupported Rewire schedule: ${schedule}`);
      }
      await SqlImporters.readRewireReminder(db, row.long('_id'), habit);
      habits.push(habit);
      rewireIds.push(row.long('_id'));
    }
    rows.close();
    for (let i = 0; i < habits.length; i++) {
      const habit = habits[i];
      await store.saveHabit(habit);
      const checkins = await db.querySql('select distinct date from checkins where habit_id = ? and type = 2', [rewireIds[i]]);
      while (checkins.goToNextRow()) {
        const date = new Row(checkins).text('date');
        await store.setEntry(habit.id, parseRewireDate(date), YES_MANUAL, '');
      }
      checkins.close();
    }
  }

  private static async readRewireReminder(db: relationalStore.RdbStore, rewireId: number, habit: Habit): Promise<void> {
    const rows = await db.querySql('select time, active_days from reminders where habit_id = ?', [rewireId]);
    if (rows.goToNextRow()) {
      const row = new Row(rows);
      const minutes = row.long('time');
      if (minutes > 0 && minutes < 1440) {
        habit.reminderHour = Math.floor(minutes / 60);
        habit.reminderMinute = minutes % 60;
        habit.reminderDays = reminderMask(row.text('active_days'));
      }
    }
    rows.close();
  }
}
