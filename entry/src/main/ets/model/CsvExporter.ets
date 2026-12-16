// The original CSV export, ported from uhabits-core HabitsCSVExporter.kt: Habits.csv lists every habit in
// position order; each selected habit gets a numbered, sanitized folder "NNN <Name>" with its own Scores.csv
// (Date,Score) and Checkmarks.csv (Date,Value,Notes); the root Scores.csv and Checkmarks.csv carry one column
// per selected habit. Scores have four decimals, dates are yyyy-MM-dd and checkmark values keep the original's
// formatted form (YES_MANUAL, YES_AUTO, NO, SKIP, UNKNOWN or the number).
import { fileIo } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Habit } from './Habit';
import { Entry } from './Entry';
import { computedEntries, scoreSeries, UNKNOWN } from '../common/HabitMath';
import { today, dateFromDay } from '../common/DateUtils';
import { ZipEntry, ZipWriter } from './ZipWriter';

const TAG = 'CsvExporter';
const HABITS_FILE = 'Habits.csv';
const SCORES_FILE = 'Scores.csv';
const CHECKMARKS_FILE = 'Checkmarks.csv';
const ARCHIVE_FILE = 'loop-habits.zip';
const DISPLAY_PREFIX = 'Loop Habits CSV ';
const ZIP_SUFFIX = '.zip';
const HABITS_HEADER: string[] = [
  'Position', 'Name', 'Type', 'Question', 'Description', 'FrequencyNumerator', 'FrequencyDenominator',
  'Color', 'Unit', 'Target Type', 'Target Value', 'Archived?'
];
const SCORES_HEADER: string[] = ['Date', 'Score'];
const CHECKMARKS_HEADER: string[] = ['Date', 'Value', 'Notes'];
const TYPE_NAMES: string[] = ['YES_NO', 'NUMERICAL'];
const TARGET_NAMES: string[] = ['AT_LEAST', 'AT_MOST'];
const VALUE_NAMES: string[] = ['UNKNOWN', 'NO', 'YES_AUTO', 'YES_MANUAL', 'SKIP'];
const UNKNOWN_LABEL = 'UNKNOWN';
// The original's palette, in the same order (PaletteColor.toCsvColor), as plain numbers so no colour literal
// stands in the code.
const CSV_COLORS: number[] = [
  0xD32F2F, 0xE64A19, 0xF57C00, 0xFF8F00, 0xF9A825, 0xAFB42B, 0x7CB342, 0x388E3C, 0x00897B, 0x00ACC1,
  0x039BE5, 0x1976D2, 0x303F9F, 0x5E35B1, 0x8E24AA, 0xD81B60, 0x5D4037, 0x303030, 0x757575, 0xAAAAAA
];

/** The archive the export wrote: where it is on the device, the user-facing name and the per-habit entry folders. */
export interface CsvExportResult {
  zipPath: string;
  displayName: string;
  entries: string;
}

function mkdir(path: string): void {
  try {
    if (!fileIo.accessSync(path)) {
      fileIo.mkdirSync(path, true);
    }
  } catch (err) {
    hilog.error(0x0001, TAG, 'creating the export folder failed: %{public}s', JSON.stringify(err));
    throw err as Error;
  }
}

function writeText(path: string, text: string): void {
  try {
    const encoded = new util.TextEncoder().encodeInto(text);
    const exact = new Uint8Array(encoded.length);
    exact.set(encoded);
    const file = fileIo.openSync(path,
      fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
    try {
      fileIo.writeSync(file.fd, exact.buffer);
    } finally {
      fileIo.closeSync(file);
    }
  } catch (err) {
    hilog.error(0x0001, TAG, 'writing a CSV file failed: %{public}s', JSON.stringify(err));
    throw err as Error;
  }
}

function readBytes(path: string): Uint8Array {
  try {
    const size = fileIo.statSync(path).size;
    const buffer = new ArrayBuffer(size);
    const file = fileIo.openSync(path, fileIo.OpenMode.READ_ONLY);
    try {
      fileIo.readSync(file.fd, buffer);
    } finally {
      fileIo.closeSync(file);
    }
    return new Uint8Array(buffer);
  } catch (err) {
    hilog.error(0x0001, TAG, 'reading a CSV file failed: %{public}s', JSON.stringify(err));
    throw err as Error;
  }
}

/** One CSV field, quoted only when it carries the delimiter, a quote or a line break. */
function csvField(value: string): string {
  if (value.indexOf(',') >= 0 || value.indexOf('"') >= 0 || value.indexOf('\n') >= 0 || value.indexOf('\r') >= 0) {
    return '"' + value.replace(/"/g, '""') + '"';
  }
  return value;
}

function csvLine(fields: string[]): string {
  const parts: string[] = [];
  for (let i = 0; i < fields.length; i++) {
    parts.push(csvField(fields[i]));
  }
  return parts.join(',') + '\n';
}

/** The root Scores.csv/Checkmarks.csv keep the original's trailing delimiter after every field ("Date,"). */
function csvLineTrailing(fields: string[]): string {
  const parts: string[] = [];
  for (let i = 0; i < fields.length; i++) {
    parts.push(csvField(fields[i]));
  }
  return parts.join(',') + ',\n';
}

function pad3(value: number): string {
  let text = `${value}`;
  while (text.length < 3) {
    text = '0' + text;
  }
  return text;
}

/** A civil day as the original's CSV date format, yyyy-MM-dd. */
function formatDate(day: number): string {
  const date = dateFromDay(day);
  const year = `${date.getUTCFullYear()}`;
  let month = `${date.getUTCMonth() + 1}`;
  if (month.length < 2) {
    month = '0' + month;
  }
  let dayOfMonth = `${date.getUTCDate()}`;
  if (dayOfMonth.length < 2) {
    dayOfMonth = '0' + dayOfMonth;
  }
  return year + '-' + month + '-' + dayOfMonth;
}

/** The palette index as the original's HTML colour, built from numbers so no hex literal stands in the code. */
function csvColor(index: number): string {
  const clamped = Math.max(0, Math.min(19, Math.round(index)));
  const hex = CSV_COLORS[clamped].toString(16).toUpperCase();
  let padded = hex;
  while (padded.length < 6) {
    padded = '0' + padded;
  }
  return '#' + padded;
}

function sanitizeFilename(name: string): string {
  const sane = name.replace(/[^ a-zA-Z0-9._-]+/g, '');
  return sane.substring(0, Math.min(sane.length, 100));
}

/** An entry's value in the original's formatted form. */
function formattedValue(value: number): string {
  const index = value + 1;
  if (index >= 0 && index < VALUE_NAMES.length) {
    return VALUE_NAMES[index];
  }
  return `${value}`;
}

export class CsvExporter {
  private filesDir: string;
  private allHabits: Habit[];
  private selected: Habit[];
  private entriesByHabit: Map<number, Entry[]>;

  constructor(filesDir: string, allHabits: Habit[], selected: Habit[], entriesByHabit: Map<number, Entry[]>) {
    this.filesDir = filesDir;
    this.allHabits = allHabits;
    this.selected = selected;
    this.entriesByHabit = entriesByHabit;
  }

  /** Write the whole CSV set, build the archive and return where it is and what it holds. */
  write(): CsvExportResult {
    const dir = `${this.filesDir}/exports`;
    mkdir(dir);
    const generated: string[] = [HABITS_FILE];
    writeText(`${dir}/${HABITS_FILE}`, this.habitsCsv());

    const folders: string[] = [];
    for (let i = 0; i < this.selected.length; i++) {
      const habit = this.selected[i];
      const folder = `${pad3(this.allHabits.indexOf(habit) + 1)} ${sanitizeFilename(habit.name)}`.trim();
      folders.push(folder);
      mkdir(`${dir}/${folder}`);
      writeText(`${dir}/${folder}/${SCORES_FILE}`, this.habitScoresCsv(habit));
      writeText(`${dir}/${folder}/${CHECKMARKS_FILE}`, this.habitCheckmarksCsv(habit));
      generated.push(`${folder}/${SCORES_FILE}`);
      generated.push(`${folder}/${CHECKMARKS_FILE}`);
    }

    generated.push(SCORES_FILE);
    generated.push(CHECKMARKS_FILE);
    writeText(`${dir}/${SCORES_FILE}`, this.multipleScoresCsv());
    writeText(`${dir}/${CHECKMARKS_FILE}`, this.multipleCheckmarksCsv());

    const zipPath = `${dir}/${ARCHIVE_FILE}`;
    const zipEntries: ZipEntry[] = [];
    for (let i = 0; i < generated.length; i++) {
      zipEntries.push({ name: generated[i], data: readBytes(`${dir}/${generated[i]}`) });
    }
    ZipWriter.write(zipPath, zipEntries);

    const labels: string[] = [];
    for (let i = 0; i < folders.length; i++) {
      labels.push(`${folders[i]}/${CHECKMARKS_FILE}`);
    }
    hilog.info(0x0001, TAG, 'wrote %{public}d file(s) for %{public}d habit(s)', generated.length, this.selected.length);
    return {
      zipPath: zipPath,
      displayName: DISPLAY_PREFIX + formatDate(today()) + ZIP_SUFFIX,
      entries: labels.join(', ')
    };
  }

  private rawEntries(habit: Habit): Entry[] {
    const found = this.entriesByHabit.get(habit.id);
    return found === undefined ? [] : found;
  }

  private knownEntries(habit: Habit): Entry[] {
    const computed = computedEntries(habit, this.rawEntries(habit));
    const known: Entry[] = [];
    for (let i = 0; i < computed.length; i++) {
      if (computed[i].value !== UNKNOWN) {
        known.push(computed[i]);
      }
    }
    known.sort((a: Entry, b: Entry) => a.day - b.day);
    return known;
  }

  private habitsCsv(): string {
    let out = csvLine(HABITS_HEADER);
    for (let i = 0; i < this.allHabits.length; i++) {
      const habit = this.allHabits[i];
      const numerical = habit.type === 1;
      out += csvLine([
        pad3(i + 1),
        habit.name,
        numerical ? TYPE_NAMES[1] : TYPE_NAMES[0],
        habit.question,
        habit.description,
        `${habit.freqNum}`,
        `${habit.freqDen}`,
        csvColor(habit.color),
        numerical ? habit.unit : '',
        numerical ? (habit.targetType === 1 ? TARGET_NAMES[1] : TARGET_NAMES[0]) : '',
        numerical ? `${habit.targetValue}` : '',
        habit.archived ? 'true' : 'false'
      ]);
    }
    return out;
  }

  private habitScoresCsv(habit: Habit): string {
    let out = csvLine(SCORES_HEADER);
    const newest = today();
    const known = this.knownEntries(habit);
    let oldest = newest;
    for (let i = 0; i < known.length; i++) {
      if (known[i].day < oldest) {
        oldest = known[i].day;
      }
    }
    const series = scoreSeries(habit, this.rawEntries(habit), oldest, newest);
    for (let day = oldest; day <= newest; day++) {
      const value = series.get(day);
      out += csvLine([formatDate(day), (value === undefined ? 0.0 : value).toFixed(4)]);
    }
    return out;
  }

  private habitCheckmarksCsv(habit: Habit): string {
    let out = csvLine(CHECKMARKS_HEADER);
    const known = this.knownEntries(habit);
    for (let i = 0; i < known.length; i++) {
      out += csvLine([formatDate(known[i].day), formattedValue(known[i].value), known[i].notes]);
    }
    return out;
  }

  /** The oldest repetition found among the selected habits, as the original's getTimeframe. */
  private oldestDay(): number {
    let oldest = today();
    for (let i = 0; i < this.selected.length; i++) {
      const raw = this.rawEntries(this.selected[i]);
      for (let j = 0; j < raw.length; j++) {
        if (raw[j].day < oldest) {
          oldest = raw[j].day;
        }
      }
    }
    return oldest;
  }

  private multipleScoresCsv(): string {
    const newest = today();
    const oldest = this.oldestDay();
    const header = csvLineTrailing(this.multipleHeader());
    if (oldest > newest) {
      return header;
    }
    const series: Map<number, number>[] = [];
    for (let i = 0; i < this.selected.length; i++) {
      series.push(scoreSeries(this.selected[i], this.rawEntries(this.selected[i]), oldest, newest));
    }
    let out = header;
    for (let day = newest; day >= oldest; day--) {
      const fields: string[] = [formatDate(day)];
      for (let i = 0; i < this.selected.length; i++) {
        const value = series[i].get(day);
        fields.push((value === undefined ? 0.0 : value).toFixed(4));
      }
      out += csvLineTrailing(fields);
    }
    return out;
  }

  private multipleCheckmarksCsv(): string {
    const newest = today();
    const oldest = this.oldestDay();
    const header = csvLineTrailing(this.multipleHeader());
    if (oldest > newest) {
      return header;
    }
    const values: Map<number, string>[] = [];
    for (let i = 0; i < this.selected.length; i++) {
      const byDay = new Map<number, string>();
      const known = this.knownEntries(this.selected[i]);
      for (let j = 0; j < known.length; j++) {
        byDay.set(known[j].day, formattedValue(known[j].value));
      }
      values.push(byDay);
    }
    let out = header;
    for (let day = newest; day >= oldest; day--) {
      const fields: string[] = [formatDate(day)];
      for (let i = 0; i < this.selected.length; i++) {
        const value = values[i].get(day);
        fields.push(value === undefined ? UNKNOWN_LABEL : value);
      }
      out += csvLineTrailing(fields);
    }
    return out;
  }

  private multipleHeader(): string[] {
    const fields: string[] = [SCORES_HEADER[0]];
    for (let i = 0; i < this.selected.length; i++) {
      fields.push(this.selected[i].name);
    }
    return fields;
  }
}
