// The home-screen card payloads: one flat, plain-JSON record per card, built from a habit, its entries and
// Settings. Every user-facing string is formatted here, so a card only renders it. Pure and deterministic: the
// same (card, habit, entries, settings, day) always gives the same JSON. No class instance and no Resource ever
// crosses to a card, only numbers, strings, booleans and arrays of them.
import { Habit } from '../model/Habit';
import { Entry } from '../model/Entry';
import { Settings } from '../model/Settings';
import {
  computedEntries,
  entryNotesAt,
  entryValueAt,
  isCompletedToday,
  scoreSeries,
  scoreToday,
  streaks,
  SKIP,
  StreakData,
  UNKNOWN,
  YES_AUTO,
  YES_MANUAL
} from '../common/HabitMath';
import {
  dateOf,
  dayFromParts,
  monthLength,
  monthOf,
  truncateMonth,
  truncateQuarter,
  truncateWeek,
  truncateYear,
  weekdayOf,
  yearOf
} from '../common/DateUtils';
import { formatNumber } from '../common/Palette';

/** The six cards of the original, in the order the picker offers them. */
export const CARD_NAMES: string[] = ['checkmark', 'score', 'streaks', 'history', 'frequency', 'target'];

const DEFAULT_DIMENSIONS: string[] = ['2*2', '2*2', '2*2', '2*4', '2*2', '2*2'];

/** The kind of habit a card can show: 0 yes/no, 1 measurable, -1 either. */
const CARD_KINDS: number[] = [0, -1, 0, -1, -1, 1];

/** Loop's twenty palette colours as 0xFFRRGGBB, the values of the app's own color.json. */
const PALETTE: number[] = [
  0xFFD32F2F, 0xFFE64A19, 0xFFF57C00, 0xFFFF8F00, 0xFFF9A825,
  0xFFAFB42B, 0xFF7CB342, 0xFF388E3C, 0xFF00897B, 0xFF00ACC1,
  0xFF039BE5, 0xFF1976D2, 0xFF303F9F, 0xFF5E35B1, 0xFF8E24AA,
  0xFFD81B60, 0xFF5D4037, 0xFF424242, 0xFF757575, 0xFF9E9E9E
];

const WEEKDAYS: string[] = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const SHORT_WEEKDAYS: string[] = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const INTERVALS: string[] = ['Day', 'Week', 'Month', 'Quarter', 'Year'];
const SCORE_BUCKETS: number = 30;
const HISTORY_WEEKS: number = 8;
const FREQUENCY_WEEKS: number = 12;

export function isKnownCard(card: string): boolean {
  return CARD_NAMES.indexOf(card) >= 0;
}

/** The dimension a card gets when nothing else is said: the launcher's grid units. */
export function defaultDimension(card: string): string {
  const index = CARD_NAMES.indexOf(card);
  return index < 0 ? '2*2' : DEFAULT_DIMENSIONS[index];
}

/** The kind of habit the card needs: 0 yes/no, 1 measurable, -1 either. */
export function cardKind(card: string): number {
  const index = CARD_NAMES.indexOf(card);
  return index < 0 ? -1 : CARD_KINDS[index];
}

/** The habit's palette colour as an ARGB int; an index outside the palette is clamped. */
export function paletteArgb(index: number): number {
  const clamped = Math.max(0, Math.min(PALETTE.length - 1, Math.round(index)));
  return PALETTE[clamped];
}

export interface CheckmarkRecord {
  habitId: number;
  name: string;
  color: number;
  value: number;
  isNumerical: boolean;
  valueText: string;
  scoreText: string;
  dayLabel: string;
  alpha: number;
}

export interface ScoreRecord {
  habitId: number;
  name: string;
  color: number;
  scoreText: string;
  points: number[];
  bucketLabel: string;
  alpha: number;
}

export interface StreaksRecord {
  habitId: number;
  name: string;
  color: number;
  bestLen: number;
  bestRange: string;
  curLen: number;
  curRange: string;
  alpha: number;
}

export interface HistoryRecord {
  habitId: number;
  name: string;
  color: number;
  weeks: number[][];
  firstWeekday: number;
  todayIndex: number;
  notesDays: number[];
  alpha: number;
}

export interface FrequencyRecord {
  habitId: number;
  name: string;
  color: number;
  bars: number[];
  labels: string[];
  alpha: number;
}

export interface TargetRecord {
  habitId: number;
  name: string;
  color: number;
  target: number;
  values: number[];
  targets: number[];
  unit: string;
  labels: string[];
  alpha: number;
}

function percentText(value: number): string {
  return `${Math.round(value * 100)}%`;
}

function round3(value: number): number {
  return Math.round(value * 1000) / 1000;
}

function symbolOf(value: number, unknownEnabled: boolean): string {
  if (value === YES_MANUAL || value === YES_AUTO) {
    return '✓';
  }
  if (value === SKIP) {
    return '→';
  }
  if (value === UNKNOWN) {
    return unknownEnabled ? '?' : '×';
  }
  return '×';
}

function dayLabelOf(day: number): string {
  return `${WEEKDAYS[weekdayOf(day)]} ${dateOf(day)}`;
}

function rangeText(begin: number, end: number): string {
  return `${dateOf(begin)}/${monthOf(begin) + 1} - ${dateOf(end)}/${monthOf(end) + 1}`;
}

function oldestDay(computed: Entry[], fallback: number): number {
  return computed.length === 0 ? fallback : computed[computed.length - 1].day;
}

function monthStart(year: number, month: number): number {
  const total = year * 12 + month;
  const normalized = Math.floor(total / 12);
  return dayFromParts(normalized, total - normalized * 12, 1);
}

/** The civil days on which the last `count` buckets of one interval start, oldest first. */
function bucketStarts(day: number, bucketIndex: number, count: number): number[] {
  const starts: number[] = [];
  const quarterStart = Math.floor(monthOf(day) / 3) * 3;
  for (let index = 0; index < count; index++) {
    const back = count - 1 - index;
    if (bucketIndex === 0) {
      starts.push(day - back);
    } else if (bucketIndex === 1) {
      starts.push(truncateWeek(day, 0) - 7 * back);
    } else if (bucketIndex === 2) {
      starts.push(monthStart(yearOf(day), monthOf(day) - back));
    } else if (bucketIndex === 3) {
      starts.push(monthStart(yearOf(day), quarterStart - 3 * back));
    } else {
      starts.push(dayFromParts(yearOf(day) - back, 0, 1));
    }
  }
  return starts;
}

/** Whether the habit's entry for the day counts as done, exactly as HabitMath.streaks reads it. */
function isSuccessful(habit: Habit, computed: Entry[], day: number): boolean {
  const value = entryValueAt(computed, day);
  if (habit.type === 1) {
    return habit.targetType === 0 ? value / 1000.0 >= habit.targetValue :
      value !== UNKNOWN && value / 1000.0 <= habit.targetValue;
  }
  return value > 0;
}

function sumRange(computed: Entry[], begin: number, end: number): number {
  let total = 0.0;
  for (let day = begin; day <= end; day++) {
    const value = entryValueAt(computed, day);
    if (value !== UNKNOWN && value !== SKIP && value > 0) {
      total += value / 1000.0;
    }
  }
  return round3(total);
}

/** The checkmark card: today's value, the habit strength and the name. */
export function checkmarkRecord(habit: Habit, entries: Entry[], settings: Settings, day: number): CheckmarkRecord {
  const computed = computedEntries(habit, entries);
  const raw = entryValueAt(computed, day);
  const numerical = habit.type === 1;
  let value = raw;
  let valueText = symbolOf(raw, settings.unknownEnabled);
  if (numerical) {
    value = isCompletedToday(habit, entries, day) ? YES_MANUAL : 0;
    const shown = raw === UNKNOWN ? 0 : Math.max(0, raw);
    valueText = formatNumber(shown / 1000.0);
  }
  return {
    habitId: habit.id,
    name: habit.name,
    color: paletteArgb(habit.color),
    value: value,
    isNumerical: numerical,
    valueText: valueText,
    scoreText: percentText(scoreToday(habit, entries, day)),
    dayLabel: dayLabelOf(day),
    alpha: settings.widgetOpacity
  };
}

/** The score card: the habit strength over the last thirty buckets of the chosen interval, each 0-100. */
export function scoreRecord(habit: Habit, entries: Entry[], settings: Settings, day: number): ScoreRecord {
  const computed = computedEntries(habit, entries);
  const bucketIndex = Math.max(0, Math.min(INTERVALS.length - 1, Math.round(settings.scoreInterval)));
  const starts = bucketStarts(day, bucketIndex, SCORE_BUCKETS);
  const from = Math.min(oldestDay(computed, day), starts[0]);
  const series = scoreSeries(habit, entries, from, day);
  const points: number[] = [];
  for (let index = 0; index < starts.length; index++) {
    const start = starts[index];
    const end = index + 1 < starts.length ? Math.min(day, starts[index + 1] - 1) : day;
    let sum = 0.0;
    let count = 0;
    for (let cursor = start; cursor <= end; cursor++) {
      const value = series.get(cursor);
      if (value !== undefined) {
        sum += value;
        count++;
      }
    }
    points.push(count === 0 ? 0 : Math.round((sum / count) * 100));
  }
  return {
    habitId: habit.id,
    name: habit.name,
    color: paletteArgb(habit.color),
    scoreText: percentText(scoreToday(habit, entries, day)),
    points: points,
    bucketLabel: INTERVALS[bucketIndex],
    alpha: settings.widgetOpacity
  };
}

/** The streaks card: the longest streak and the one running today. */
export function streaksRecord(habit: Habit, entries: Entry[], settings: Settings, day: number): StreaksRecord {
  const computed = computedEntries(habit, entries);
  const from = oldestDay(computed, day);
  const all = streaks(habit, entries, Math.min(from, day), day);
  let best: StreakData | null = null;
  let current: StreakData | null = null;
  for (let index = 0; index < all.length; index++) {
    const streak = all[index];
    if (best === null || streak.length > best.length) {
      best = streak;
    }
    if (streak.end === day) {
      current = streak;
    }
  }
  const bestLen = best === null ? 0 : best.length;
  const curLen = current === null ? 0 : current.length;
  let bestRange = '';
  let curRange = '';
  if (best !== null) {
    bestRange = rangeText(best.begin, best.end);
  }
  if (current !== null) {
    curRange = rangeText(current.begin, current.end);
  }
  return {
    habitId: habit.id,
    name: habit.name,
    color: paletteArgb(habit.color),
    bestLen: bestLen,
    bestRange: bestRange,
    curLen: curLen,
    curRange: curRange,
    alpha: settings.widgetOpacity
  };
}

/**
 * The history card: eight weeks of day values as columns, each ordered from `firstWeekday`. `todayIndex` is
 * today's row in its own week and `notesDays` the flat cell index (week * 7 + row) of every day with a note.
 */
export function historyRecord(habit: Habit, entries: Entry[], settings: Settings, day: number): HistoryRecord {
  const firstWeekday = Math.max(0, Math.min(6, Math.round(settings.firstWeekday)));
  const computed = computedEntries(habit, entries);
  const todayRow = (weekdayOf(day) - firstWeekday + 7) % 7;
  const thisWeekStart = day - todayRow;
  const weeks: number[][] = [];
  const notesDays: number[] = [];
  for (let week = 0; week < HISTORY_WEEKS; week++) {
    const weekStart = thisWeekStart - 7 * (HISTORY_WEEKS - 1 - week);
    const column: number[] = [];
    for (let row = 0; row < 7; row++) {
      const cellDay = weekStart + row;
      const value = cellDay > day ? UNKNOWN : entryValueAt(computed, cellDay);
      column.push(value);
      if (cellDay <= day && entryNotesAt(computed, cellDay).length > 0) {
        notesDays.push(week * 7 + row);
      }
    }
    weeks.push(column);
  }
  return {
    habitId: habit.id,
    name: habit.name,
    color: paletteArgb(habit.color),
    weeks: weeks,
    firstWeekday: firstWeekday,
    todayIndex: todayRow,
    notesDays: notesDays,
    alpha: settings.widgetOpacity
  };
}

/** The frequency card: how often each weekday was done over the last twelve weeks, as 0-100 bars. */
export function frequencyRecord(habit: Habit, entries: Entry[], settings: Settings, day: number): FrequencyRecord {
  const firstWeekday = Math.max(0, Math.min(6, Math.round(settings.firstWeekday)));
  const computed = computedEntries(habit, entries);
  const startDay = day - FREQUENCY_WEEKS * 7 + 1;
  const bars: number[] = [];
  const labels: string[] = [];
  for (let index = 0; index < 7; index++) {
    const weekday = (firstWeekday + index) % 7;
    labels.push(SHORT_WEEKDAYS[weekday]);
    let done = 0;
    let total = 0;
    for (let cursor = startDay; cursor <= day; cursor++) {
      if (weekdayOf(cursor) !== weekday) {
        continue;
      }
      total++;
      if (isSuccessful(habit, computed, cursor)) {
        done++;
      }
    }
    bars.push(total === 0 ? 0 : Math.round((done * 100) / total));
  }
  return {
    habitId: habit.id,
    name: habit.name,
    color: paletteArgb(habit.color),
    bars: bars,
    labels: labels,
    alpha: settings.widgetOpacity
  };
}

/** The target card: the measurable habit's progress against its target today, this week, month, quarter and year. */
export function targetRecord(habit: Habit, entries: Entry[], settings: Settings, day: number): TargetRecord {
  const computed = computedEntries(habit, entries);
  const denominator = habit.freqDen > 0 ? habit.freqDen : 1;
  const dailyTarget = habit.targetValue / denominator;
  const weekStart = truncateWeek(day, Math.max(0, Math.min(6, Math.round(settings.firstWeekday))));
  const values: number[] = [];
  const targets: number[] = [];
  const labels: string[] = [];
  if (habit.freqDen <= 1) {
    values.push(sumRange(computed, day, day));
    targets.push(round3(dailyTarget));
    labels.push('Today');
  }
  if (habit.freqDen <= 7) {
    const weekTarget = habit.freqDen === 7 ? habit.targetValue : dailyTarget * 7;
    values.push(sumRange(computed, weekStart, day));
    targets.push(round3(weekTarget));
    labels.push('Week');
  }
  const monthTarget = habit.freqDen === 30 ? habit.targetValue :
    (habit.freqDen === 7 ? habit.targetValue * 4 : dailyTarget * monthLength(day));
  values.push(sumRange(computed, truncateMonth(day), day));
  targets.push(round3(monthTarget));
  labels.push('Month');
  const quarterTarget = habit.freqDen === 30 ? habit.targetValue * 3 :
    (habit.freqDen === 7 ? habit.targetValue * 13 : dailyTarget * 91);
  values.push(sumRange(computed, truncateQuarter(day), day));
  targets.push(round3(quarterTarget));
  labels.push('Quarter');
  const yearTarget = habit.freqDen === 30 ? habit.targetValue * 12 :
    (habit.freqDen === 7 ? habit.targetValue * 52 : dailyTarget * 365);
  values.push(sumRange(computed, truncateYear(day), day));
  targets.push(round3(yearTarget));
  labels.push('Year');
  return {
    habitId: habit.id,
    name: habit.name,
    color: paletteArgb(habit.color),
    target: habit.targetValue,
    values: values,
    targets: targets,
    unit: habit.unit,
    labels: labels,
    alpha: settings.widgetOpacity
  };
}

/** The flat JSON record of one card; an unknown card is '{}' and the caller skips the form. */
export function buildPayload(card: string, habit: Habit, entries: Entry[], settings: Settings, day: number): string {
  if (card === 'checkmark') {
    return JSON.stringify(checkmarkRecord(habit, entries, settings, day));
  }
  if (card === 'score') {
    return JSON.stringify(scoreRecord(habit, entries, settings, day));
  }
  if (card === 'streaks') {
    return JSON.stringify(streaksRecord(habit, entries, settings, day));
  }
  if (card === 'history') {
    return JSON.stringify(historyRecord(habit, entries, settings, day));
  }
  if (card === 'frequency') {
    return JSON.stringify(frequencyRecord(habit, entries, settings, day));
  }
  if (card === 'target') {
    return JSON.stringify(targetRecord(habit, entries, settings, day));
  }
  return '{}';
}
