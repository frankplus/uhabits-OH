// The platform's own RDB backup, its restore, and the daily auto-backup. backup(name) writes the native backup
// beside the database file (context.databaseDir/rdb); it is copied to files/Backups/loop-habits.db and to a dated
// "Loop Habits Backup yyyy-MM-dd HHmmss.db". restore() reads a file from the database directory, so a backup is
// copied there first; the caller closes and reopens the store around it.
import { common } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { fileIo } from '@kit.CoreFileKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'Backups';
const BACKUPS_DIR = 'Backups';
const BACKUP_PREFIX = 'Loop Habits Backup ';
const STABLE_BACKUP = 'loop-habits.db';
const RESTORE_FILE = 'loop-restore.db';
const DB_DIR = 'rdb';
const DB_SUFFIX = '.db';
const KEEP_BACKUPS = 5;
const DAY_MS = 86400000;

/** One file in files/Backups/ with the time it was last written, for the newest five. */
interface BackupFile {
  path: string;
  time: number;
}

/** yyyy-MM-dd HHmmss, the original's backup file name. */
function stamp(): string {
  const now = new Date();
  const year = `${now.getFullYear()}`;
  let month = `${now.getMonth() + 1}`;
  if (month.length < 2) {
    month = '0' + month;
  }
  let day = `${now.getDate()}`;
  if (day.length < 2) {
    day = '0' + day;
  }
  let hour = `${now.getHours()}`;
  if (hour.length < 2) {
    hour = '0' + hour;
  }
  let minute = `${now.getMinutes()}`;
  if (minute.length < 2) {
    minute = '0' + minute;
  }
  let second = `${now.getSeconds()}`;
  if (second.length < 2) {
    second = '0' + second;
  }
  return year + '-' + month + '-' + day + ' ' + hour + minute + second;
}

export class Backups {
  /** The directory the platform keeps the RDB store and its native backups in. */
  static rdbDir(context: common.Context): string {
    return `${context.databaseDir}/${DB_DIR}`;
  }

  /** The native backup as the platform wrote it, beside the database file. */
  static find(context: common.Context, name: string): string | null {
    try {
      const beside = `${Backups.rdbDir(context)}/${name}`;
      if (fileIo.accessSync(beside)) {
        return beside;
      }
      const database = `${context.databaseDir}/${name}`;
      if (fileIo.accessSync(database)) {
        return database;
      }
      return null;
    } catch (err) {
      hilog.error(0x0001, TAG, 'looking for the backup failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  // Automatic and manual backups share the same native file until both copies finish.
  private static pendingWrite: Promise<string> = Promise.resolve('');

  /** Back the store up natively, copy it to the stable and the dated file, and return the dated path. */
  static write(context: common.Context, db: relationalStore.RdbStore): Promise<string> {
    const run = (): Promise<string> => Backups.writeFiles(context, db);
    Backups.pendingWrite = Backups.pendingWrite.then(run, run);
    return Backups.pendingWrite;
  }

  private static async writeFiles(context: common.Context, db: relationalStore.RdbStore): Promise<string> {
    try {
      await db.backup(STABLE_BACKUP);
      const source = Backups.find(context, STABLE_BACKUP);
      if (source === null) {
        throw new Error(`Native backup ${STABLE_BACKUP} was not found`);
      }
      const backups = `${context.filesDir}/${BACKUPS_DIR}`;
      if (!fileIo.accessSync(backups)) {
        fileIo.mkdirSync(backups, true);
      }
      await fileIo.copyFile(source, `${backups}/${STABLE_BACKUP}`);
      const dated = `${backups}/${BACKUP_PREFIX}${stamp()}${DB_SUFFIX}`;
      await fileIo.copyFile(source, dated);
      return dated;
    } catch (err) {
      hilog.error(0x0001, TAG, 'writing the backup failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  /** Put the backup in the database directory and let the store restore it; the caller reopens the store. */
  static async restore(db: relationalStore.RdbStore, dir: string, path: string): Promise<void> {
    try {
      if (!fileIo.accessSync(dir)) {
        fileIo.mkdirSync(dir, true);
      }
      const target = `${dir}/${RESTORE_FILE}`;
      fileIo.copyFileSync(path, target);
      try {
        await db.restore(RESTORE_FILE);
      } catch (err) {
        hilog.warn(0x0001, TAG, 'restore by name failed, retrying with the path: %{public}s', JSON.stringify(err));
        await db.restore(target);
      }
      if (fileIo.accessSync(target)) {
        fileIo.unlinkSync(target);
      }
    } catch (err) {
      hilog.error(0x0001, TAG, 'restoring the backup failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  /** Keep the newest five backups and write one when the newest is older than a day. */
  static async auto(context: common.Context, db: relationalStore.RdbStore): Promise<void> {
    try {
      const dir = `${context.filesDir}/${BACKUPS_DIR}`;
      if (!fileIo.accessSync(dir)) {
        fileIo.mkdirSync(dir, true);
      }
      const names = fileIo.listFileSync(dir);
      const backups: BackupFile[] = [];
      for (let i = 0; i < names.length; i++) {
        const path = `${dir}/${names[i]}`;
        backups.push({ path: path, time: fileIo.statSync(path).mtime });
      }
      backups.sort((a: BackupFile, b: BackupFile) => b.time - a.time);
      for (let i = KEEP_BACKUPS; i < backups.length; i++) {
        fileIo.unlinkSync(backups[i].path);
      }
      const now = Date.now();
      if (backups.length > 0 && now - backups[0].time <= DAY_MS) {
        return;
      }
      await Backups.write(context, db);
    } catch (err) {
      hilog.warn(0x0001, TAG, 'the automatic backup failed: %{public}s', JSON.stringify(err));
    }
  }
}
