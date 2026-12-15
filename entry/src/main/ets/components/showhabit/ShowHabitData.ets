// Derives what the habit-detail screen shows from one habit and its entries: the overview figures, the
// measurable target, and the Score and History charts. The math comes from common/HabitMath and common/DateUtils.
import { Habit } from '../../model/Habit';
import { Entry } from '../../model/Entry';
import {
  computedEntries,
  entryValueAt,
  scoreSeries,
  SKIP,
  UNKNOWN,
  YES_MANUAL
} from '../../common/HabitMath';
import {
  addDays,
  dateOf,
  monthLength,
  monthOf,
  today,
  truncateMonth,
  truncateQuarter,
  truncateWeek,
  truncateYear,
  yearOf
} from '../../common/DateUtils';
import { formatNumber } from '../../common/Palette';

/** The intervals of the original's two pickers, in their order: day, week, month, quarter, year. */
export const INTERVAL_COUNT: number = 5;

export function percentText(value: number): string {
  return `${Math.round(value * 100)}%`;
}

export function signedPercentText(value: number): string {
  const percent = Math.round(value * 100);
  return percent > 0 ? `+${percent}%` : `${percent}%`;
}

/** A civil day as a short number (a date is data, not a resource). */
export function shortDate(day: number): string {
  return `${dateOf(day)}/${monthOf(day) + 1}`;
}

export function bucketLabel(day: number, bucketIndex: number): string {
  return bucketIndex >= 4 ? `${yearOf(day)}` : shortDate(day);
}

function truncateTo(day: number, bucketIndex: number): number {
  switch (bucketIndex) {
    case 0: return day;
    case 1: return truncateWeek(day, 0);
    case 2: return truncateMonth(day);
    case 3: return truncateQuarter(day);
    default: return truncateYear(day);
  }
}

/** Today's habit strength and how it moved over a month and a year. */
export class OverviewData {
  ringValue: number = 0;
  scoreText: string = '0%';
  monthText: string = '0%';
  yearText: string = '0%';
  totalText: string = '0';
}

export function buildOverview(habit: Habit, entries: Entry[]): OverviewData {
  const data = new OverviewData();
  const todayDay = today();
  const computed = computedEntries(habit, entries);
  const oldest = computed.length === 0 ? todayDay : computed[computed.length - 1].day;
  const from = Math.min(oldest, addDays(todayDay, -365));
  const series = scoreSeries(habit, entries, from, todayDay);
  const score = series.get(todayDay) ?? 0.0;
  data.ringValue = Math.max(0, Math.min(100, score * 100));
  data.scoreText = percentText(score);
  data.monthText = signedPercentText(score - (series.get(addDays(todayDay, -30)) ?? 0.0));
  data.yearText = signedPercentText(score - (series.get(addDays(todayDay, -365)) ?? 0.0));
  let total = 0;
  entries.forEach((entry: Entry) => {
    if (entry.value === YES_MANUAL) {
      total++;
    }
  });
  data.totalText = `${total}`;
  return data;
}

export class TargetRow {
  label: ResourceStr = '';
  value: string = '';
  ratio: number = 0;
}

function targetSum(habit: Habit, computed: Entry[], begin: number, end: number): number {
  let total = 0.0;
  for (let day = begin; day <= end; day++) {
    const value = entryValueAt(computed, day);
    if (value !== UNKNOWN && value !== SKIP && value > 0) {
      total += value / 1000.0;
    }
  }
  return total;
}

function targetRow(label: ResourceStr, done: number, target: number): TargetRow {
  const row = new TargetRow();
  row.label = label;
  row.value = `${formatNumber(done)} / ${formatNumber(target)}`;
  row.ratio = target > 0 ? Math.max(0, Math.min(1, done / target)) : 1;
  return row;
}

/** A measurable habit's progress towards its target today, this week, month, quarter and year. */
export function buildTarget(habit: Habit, entries: Entry[]): TargetRow[] {
  const rows: TargetRow[] = [];
  if (habit.type !== 1) {
    return rows;
  }
  const computed = computedEntries(habit, entries);
  const todayDay = today();
  const denominator = habit.freqDen > 0 ? habit.freqDen : 1;
  const dailyTarget = habit.targetValue / denominator;
  if (habit.freqDen <= 1) {
    rows.push(targetRow($r('app.string.showhabit_today'),
      targetSum(habit, computed, todayDay, todayDay), dailyTarget));
  }
  if (habit.freqDen <= 7) {
    const weekTarget = habit.freqDen === 7 ? habit.targetValue : dailyTarget * 7;
    rows.push(targetRow($r('app.string.week'),
      targetSum(habit, computed, truncateWeek(todayDay, 0), todayDay), weekTarget));
  }
  const monthTarget = habit.freqDen === 30 ? habit.targetValue :
    (habit.freqDen === 7 ? habit.targetValue * 4 : dailyTarget * monthLength(todayDay));
  rows.push(targetRow($r('app.string.month'),
    targetSum(habit, computed, truncateMonth(todayDay), todayDay), monthTarget));
  const quarterTarget = habit.freqDen === 30 ? habit.targetValue * 3 :
    (habit.freqDen === 7 ? habit.targetValue * 13 : dailyTarget * 91);
  rows.push(targetRow($r('app.string.quarter'),
    targetSum(habit, computed, truncateQuarter(todayDay), todayDay), quarterTarget));
  const yearTarget = habit.freqDen === 30 ? habit.targetValue * 12 :
    (habit.freqDen === 7 ? habit.targetValue * 52 : dailyTarget * 365);
  rows.push(targetRow($r('app.string.year'),
    targetSum(habit, computed, truncateYear(todayDay), todayDay), yearTarget));
  return rows;
}

/** One bucket of a chart: its x-axis label and its value. */
export class ChartPoint {
  label: string = '';
  value: number = 0;
}

export class ChartData {
  points: ChartPoint[] = [];
  maxValue: number = 1;
}

function groupValues(values: number[], keys: number[], bucketIndex: number): ChartData {
  const sums = new Map<number, number>();
  const counts = new Map<number, number>();
  for (let index = 0; index < values.length; index++) {
    const key = truncateTo(keys[index], bucketIndex);
    sums.set(key, (sums.get(key) ?? 0.0) + values[index]);
    counts.set(key, (counts.get(key) ?? 0) + 1);
  }
  const starts: number[] = [];
  sums.forEach((value: number, key: number) => {
    starts.push(key);
  });
  starts.sort((a: number, b: number) => a - b);
  const data = new ChartData();
  const from = Math.max(0, starts.length - 12);
  for (let index = from; index < starts.length; index++) {
    const key = starts[index];
    const count = counts.get(key) ?? 1;
    const point = new ChartPoint();
    point.label = bucketLabel(key, bucketIndex);
    point.value = (sums.get(key) ?? 0.0) / count;
    data.points.push(point);
    data.maxValue = Math.max(data.maxValue, point.value);
  }
  return data;
}

/** The Score line chart: the average strength in each bucket, oldest first. */
export function buildScoreChart(habit: Habit, entries: Entry[], bucketIndex: number): ChartData {
  const todayDay = today();
  const computed = computedEntries(habit, entries);
  const oldest = computed.length === 0 ? todayDay : computed[computed.length - 1].day;
  const from = Math.min(oldest, todayDay);
  const series = scoreSeries(habit, entries, from, todayDay);
  const values: number[] = [];
  const keys: number[] = [];
  for (let day = from; day <= todayDay; day++) {
    const value = series.get(day);
    if (value !== undefined) {
      keys.push(day);
      values.push(value);
    }
  }
  const data = groupValues(values, keys, bucketIndex);
  data.maxValue = 1;
  return data;
}

/** The History bar chart: the grouped total of each bucket, oldest first. */
export function buildHistoryChart(habit: Habit, entries: Entry[], bucketIndex: number): ChartData {
  const data = new ChartData();
  const computed = computedEntries(habit, entries);
  if (computed.length === 0) {
    return data;
  }
  const todayDay = today();
  const oldest = computed[computed.length - 1].day;
  const values: number[] = [];
  const keys: number[] = [];
  for (let day = oldest; day <= todayDay; day++) {
    const value = entryValueAt(computed, day);
    if (habit.type === 1) {
      keys.push(day);
      values.push(value === UNKNOWN || value === SKIP || value <= 0 ? 0.0 : value / 1000.0);
    } else {
      keys.push(day);
      values.push(value === YES_MANUAL ? 1.0 : 0.0);
    }
  }
  const grouped = groupValues(values, keys, bucketIndex);
  let max = 1;
  grouped.points.forEach((point: ChartPoint) => {
    max = Math.max(max, point.value);
  });
  grouped.maxValue = max;
  return grouped;
}