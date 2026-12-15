// Habit calculations derived from Loop Habit Tracker v2.3.2 (GPL v3).
// Original Copyright (C) 2016-2021 Álinson Santos Xavier <git@axavier.org>.
import { Entry } from '../model/Entry';
import { Habit } from '../model/Habit';
import { addDays, daysBetween, monthLength, today } from './DateUtils';

export const UNKNOWN: number = -1;
export const NO: number = 0;
export const YES_AUTO: number = 1;
export const YES_MANUAL: number = 2;
export const SKIP: number = 3;

export interface Interval {
  begin: number;
  center: number;
  end: number;
}

export interface StreakData {
  begin: number;
  end: number;
  length: number;
}

export function nextToggleValue(value: number, skipEnabled: boolean, questionMarksEnabled: boolean): number {
  if (value === YES_AUTO) {
    return YES_MANUAL;
  }
  if (value === YES_MANUAL) {
    return skipEnabled ? SKIP : NO;
  }
  if (value === SKIP) {
    return NO;
  }
  if (value === NO) {
    return questionMarksEnabled ? UNKNOWN : YES_MANUAL;
  }
  return YES_MANUAL;
}

/** Loop's exponential moving average, ported from Score.compute. */
export function computeScore(frequency: number, previousScore: number, checkmarkValue: number): number {
  const multiplier = Math.pow(0.5, Math.sqrt(frequency) / 13.0);
  return previousScore * multiplier + checkmarkValue * (1.0 - multiplier);
}

function entryOf(day: number, value: number, notes: string = ''): Entry {
  const entry = new Entry();
  entry.day = day;
  entry.value = value;
  entry.notes = notes;
  return entry;
}

export function buildIntervals(habit: Habit, original: Entry[]): Interval[] {
  const filtered = original.filter((item: Entry) => item.value === YES_MANUAL);
  const intervals: Interval[] = [];
  for (let i = habit.freqNum - 1; i < filtered.length; i++) {
    const begin = filtered[i].day;
    const center = filtered[i - habit.freqNum + 1].day;
    let size = habit.freqDen;
    if (habit.freqDen === 30 || habit.freqDen === 31) {
      size = monthLength(begin);
    }
    if (daysBetween(begin, center) < size) {
      intervals.push({ begin: begin, center: center, end: addDays(begin, size - 1) });
    }
  }
  return intervals;
}

export function snapIntervalsTogether(intervals: Interval[]): void {
  for (let i = 1; i < intervals.length; i++) {
    const current = intervals[i];
    const next = intervals[i - 1];
    const gapNextToCurrent = daysBetween(next.begin, current.end);
    const gapCenterToEnd = daysBetween(current.center, current.end);
    if (gapNextToCurrent >= 0) {
      const shift = Math.min(gapCenterToEnd, gapNextToCurrent + 1);
      intervals[i] = {
        begin: addDays(current.begin, -shift),
        center: current.center,
        end: addDays(current.end, -shift)
      };
    }
  }
}

/** Compute YES_AUTO entries for non-daily yes/no habits exactly as EntryList does. */
export function computedEntries(habit: Habit, originalEntries: Entry[]): Entry[] {
  const original = originalEntries.slice().sort((a: Entry, b: Entry) => b.day - a.day);
  if (habit.type === 1) {
    return original;
  }
  if (original.length === 0) {
    return [];
  }
  const intervals = buildIntervals(habit, original);
  snapIntervalsTogether(intervals);
  let from = original[original.length - 1].day;
  let to = original[0].day;
  intervals.forEach((interval: Interval) => {
    from = Math.min(from, interval.begin);
    to = Math.max(to, interval.end);
  });
  const values = new Map<number, Entry>();
  for (let day = from; day <= to; day++) {
    values.set(day, entryOf(day, UNKNOWN));
  }
  intervals.forEach((interval: Interval) => {
    for (let day = interval.begin; day <= interval.end; day++) {
      values.set(day, entryOf(day, YES_AUTO));
    }
  });
  original.forEach((entry: Entry) => {
    const previous = values.get(entry.day);
    const value = previous === undefined || previous.value === UNKNOWN || entry.value === SKIP ||
      entry.value === YES_MANUAL ? entry.value : YES_AUTO;
    values.set(entry.day, entryOf(entry.day, value, entry.notes));
  });
  const result: Entry[] = [];
  values.forEach((entry: Entry) => {
    if (entry.value !== UNKNOWN || entry.notes.length > 0) {
      result.push(entry);
    }
  });
  return result.sort((a: Entry, b: Entry) => b.day - a.day);
}

export function entryValueAt(entries: Entry[], day: number): number {
  const found = entries.find((item: Entry) => item.day === day);
  return found === undefined ? UNKNOWN : found.value;
}

export function entryNotesAt(entries: Entry[], day: number): string {
  const found = entries.find((item: Entry) => item.day === day);
  return found === undefined ? '' : found.notes;
}

/** Scores for every day in the inclusive interval, from the oldest to the newest. */
export function scoreSeries(habit: Habit, originalEntries: Entry[], from: number, to: number): Map<number, number> {
  const result = new Map<number, number>();
  if (from > to) {
    return result;
  }
  const entries = computedEntries(habit, originalEntries);
  let rollingSum = 0.0;
  let numerator = habit.freqNum;
  let denominator = habit.freqDen;
  const frequency = habit.freqNum / habit.freqDen;
  if (habit.type === 0 && frequency < 1.0) {
    numerator *= 2;
    denominator *= 2;
  }
  let previousValue = habit.type === 1 && habit.targetType === 1 ? 1.0 : 0.0;
  for (let day = from; day <= to; day++) {
    const value = entryValueAt(entries, day);
    if (habit.type === 1) {
      rollingSum += Math.max(0, value);
      if (day - denominator >= from) {
        rollingSum -= Math.max(0, entryValueAt(entries, day - denominator));
      }
      const normalized = rollingSum / 1000.0;
      if (value !== SKIP) {
        let completed = 0.0;
        if (habit.targetType === 0) {
          completed = habit.targetValue > 0 ? Math.min(1.0, normalized / habit.targetValue) : 1.0;
        } else if (habit.targetValue > 0) {
          completed = Math.max(0.0, Math.min(1.0, 1.0 - ((normalized - habit.targetValue) / habit.targetValue)));
        } else {
          completed = normalized > 0 ? 0.0 : 1.0;
        }
        previousValue = computeScore(frequency, previousValue, completed);
      }
    } else {
      if (value === YES_MANUAL) {
        rollingSum += 1.0;
      }
      if (day - denominator >= from && entryValueAt(entries, day - denominator) === YES_MANUAL) {
        rollingSum -= 1.0;
      }
      if (value !== SKIP) {
        previousValue = computeScore(frequency, previousValue, Math.min(1.0, rollingSum / numerator));
      }
    }
    result.set(day, previousValue);
  }
  return result;
}

export function scoreToday(habit: Habit, entries: Entry[], atDay?: number): number {
  const day = atDay === undefined ? today() : atDay;
  const computed = computedEntries(habit, entries);
  if (computed.length === 0) {
    return 0.0;
  }
  const oldest = computed[computed.length - 1].day;
  const from = Math.min(oldest, day);
  const values = scoreSeries(habit, entries, from, day);
  return values.get(day) ?? 0.0;
}

export function streaks(habit: Habit, originalEntries: Entry[], from: number, to: number): StreakData[] {
  const entries = computedEntries(habit, originalEntries);
  const successful: number[] = [];
  for (let day = from; day <= to; day++) {
    const value = entryValueAt(entries, day);
    let done = false;
    if (habit.type === 1) {
      done = habit.targetType === 0 ? value / 1000.0 >= habit.targetValue :
        value !== UNKNOWN && value / 1000.0 <= habit.targetValue;
    } else {
      done = value > 0;
    }
    if (done) {
      successful.push(day);
    }
  }
  const result: StreakData[] = [];
  let index = 0;
  while (index < successful.length) {
    const begin = successful[index];
    let end = begin;
    while (index + 1 < successful.length && successful[index + 1] === end + 1) {
      index++;
      end = successful[index];
    }
    result.push({ begin: begin, end: end, length: end - begin + 1 });
    index++;
  }
  return result;
}

export function bestStreaks(habit: Habit, entries: Entry[], from: number, to: number, limit: number): StreakData[] {
  return streaks(habit, entries, from, to)
    .sort((a: StreakData, b: StreakData) => b.length - a.length || b.end - a.end)
    .slice(0, limit)
    .sort((a: StreakData, b: StreakData) => b.end - a.end);
}

export function isCompletedToday(habit: Habit, entries: Entry[], day: number): boolean {
  const value = entryValueAt(computedEntries(habit, entries), day);
  if (habit.type === 1) {
    return habit.targetType === 0 && value / 1000.0 >= habit.targetValue;
  }
  return value !== NO && value !== UNKNOWN;
}

export function isEnteredToday(habit: Habit, entries: Entry[], day: number): boolean {
  return entryValueAt(computedEntries(habit, entries), day) !== UNKNOWN;
}
