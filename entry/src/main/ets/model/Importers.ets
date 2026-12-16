// The import dispatcher, ported from uhabits-core io/GenericImporter.kt: a HabitBull CSV, or a SQLite file (Loop,
// Rewire or Tickmate) that SqlImporters reads. Detection keeps the original's rules; a file that matches none is
// not recognized, and one that cannot be read is a failure. 1 success, 2 not recognized, 3 failed.
import { common } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Habit } from './Habit';
import { ImportTarget } from './ImportTarget';
import { SqlImporters } from './SqlImporters';
import { dayFromParts } from '../common/DateUtils';
import { YES_MANUAL, NO } from '../common/HabitMath';

const TAG = 'Importers';
const SQLITE_MAGIC = 'SQLite format 3';
const HABITBULL_HEADER = 'HabitName,HabitDescription,HabitCategory';
const RESULT_SUCCESS = 1;
const RESULT_NOT_RECOGNIZED = 2;
const RESULT_FAILED = 3;

function readFirstBytes(path: string, count: number): Uint8Array {
  try {
    const size = fileIo.statSync(path).size;
    const length = Math.min(size, count);
    const buffer = new ArrayBuffer(length);
    const file = fileIo.openSync(path, fileIo.OpenMode.READ_ONLY);
    try {
      fileIo.readSync(file.fd, buffer);
    } finally {
      fileIo.closeSync(file);
    }
    return new Uint8Array(buffer);
  } catch (err) {
    hilog.error(0x0001, TAG, 'reading the file header failed: %{public}s', JSON.stringify(err));
    throw err as Error;
  }
}

function isSqlite(path: string): boolean {
  const header = readFirstBytes(path, 16);
  if (header.length < 15) {
    return false;
  }
  let magic = '';
  for (let i = 0; i < 15; i++) {
    magic += String.fromCharCode(header[i]);
  }
  return magic === SQLITE_MAGIC;
}

function readText(path: string): string {
  try {
    return fileIo.readTextSync(path);
  } catch (err) {
    hilog.error(0x0001, TAG, 'reading the file failed: %{public}s', JSON.stringify(err));
    throw err as Error;
  }
}

function firstLine(path: string): string {
  const text = readText(path);
  const index = text.indexOf('\n');
  return (index < 0 ? text : text.substring(0, index)).trim();
}

function isHabitBull(path: string): boolean {
  return firstLine(path).startsWith(HABITBULL_HEADER);
}

function parseIntOr(raw: string, fallback: number): number {
  const value = Number.parseInt(raw.trim(), 10);
  return Number.isNaN(value) ? fallback : value;
}

/** A date part the original's SimpleDateFormat would reject when it is not a number ("not-a-date" must fail). */
function datePart(raw: string, min: number, max: number): number {
  const trimmed = raw.trim();
  if (!/^\d+$/.test(trimmed)) {
    throw new Error(`Unrecognized date part: ${raw}`);
  }
  const value = Number.parseInt(trimmed, 10);
  if (value < min || value > max) {
    throw new Error(`Date part out of range: ${raw}`);
  }
  return value;
}

/** yyyy-MM-dd or MM/dd/yyyy, the original's two explicit HabitBull formats; anything else is unreadable. */
function parseDate(raw: string): number {
  const trimmed = raw.trim();
  if (trimmed.indexOf('-') > 0) {
    const parts = trimmed.split('-');
    if (parts.length === 3) {
      return dayFromParts(datePart(parts[0], 1, 9999), datePart(parts[1], 1, 12) - 1, datePart(parts[2], 1, 31));
    }
  }
  if (trimmed.indexOf('/') > 0) {
    const parts = trimmed.split('/');
    if (parts.length === 3) {
      return dayFromParts(datePart(parts[2], 1, 9999), datePart(parts[0], 1, 12) - 1, datePart(parts[1], 1, 31));
    }
  }
  throw new Error(`Unrecognized date format: ${raw}`);
}

export class Importers {
  /** Detect and import the file; 1 success, 2 not recognized, 3 failed, as the original ImportDataTask. */
  static async importFile(context: common.Context, store: ImportTarget, path: string): Promise<number> {
    try {
      if (!fileIo.accessSync(path)) {
        hilog.error(0x0001, TAG, 'file not found: %{public}s', path);
        return RESULT_FAILED;
      }
      if (isSqlite(path)) {
        return await SqlImporters.importSqlite(context, store, path);
      }
      if (isHabitBull(path)) {
        await Importers.importHabitBull(path, store);
        await store.repair();
        hilog.info(0x0001, TAG, 'imported a HabitBull CSV');
        return RESULT_SUCCESS;
      }
      hilog.warn(0x0001, TAG, 'file not recognized: %{public}s', path);
      return RESULT_NOT_RECOGNIZED;
    } catch (err) {
      hilog.error(0x0001, TAG, 'import failed: %{public}s', JSON.stringify(err));
      return RESULT_FAILED;
    }
  }

  private static async importHabitBull(path: string, store: ImportTarget): Promise<void> {
    const lines = readText(path).split('\n');
    const byName = new Map<string, Habit>();
    for (let i = 1; i < lines.length; i++) {
      const line = lines[i].trim();
      if (line.length === 0) {
        continue;
      }
      const cols = line.split(',');
      if (cols.length < 5) {
        continue;
      }
      const name = cols[0];
      let habit = byName.get(name);
      if (habit === undefined) {
        habit = new Habit();
        habit.name = name;
        habit.description = cols[1];
        await store.saveHabit(habit);
        byName.set(name, habit);
      }
      const day = parseDate(cols[3]);
      const notes = cols.length > 5 ? cols[5] : '';
      const value = parseIntOr(cols[4], 0);
      if (value === 1) {
        await store.setEntry(habit.id, day, YES_MANUAL, notes);
      } else if (value === 0) {
        await store.setEntry(habit.id, day, NO, notes);
      } else {
        if (habit.type !== 1) {
          habit.type = 1;
          await store.saveHabit(habit);
        }
        await store.setEntry(habit.id, day, value * 1000, notes);
      }
    }
  }
}
