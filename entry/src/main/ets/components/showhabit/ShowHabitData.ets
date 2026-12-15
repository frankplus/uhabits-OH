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
  dayFromParts,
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

/** The number of buckets a chart shows; the window always ends with today's bucket. */
export const CHART_BUCKETS: number = 12;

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

/** The compact x-axis label of a bucket: the day number, the day/month, the month or the year. */
export function bucketLabel(day: number, bucketIndex: number): string {
  switch (bucketIndex) {
    case 0: return `${dateOf(day)}`;
    case 1: return shortDate(day);
    case 2: return `${monthOf(day) + 1}`;
    case 3: return `${monthOf(day) + 1}`;
    default: return `${yearOf(day)}`;
  }
}

function monthStart(year: number, month: number): number {
  const total = year * 12 + month;
  const normalizedYear = Math.floor(total / 12);
  return dayFromParts(normalizedYear, total - normalizedYear * 12, 1);
}

/** The civil days on which the last `count` buckets of one interval start, oldest first. */
export function bucketStarts(todayDay: number, bucketIndex: number, count: number): number[] {
  const starts: number[] = [];
  const quarterStart = Math.floor(monthOf(todayDay) / 3) * 3;
  for (let index = 0; index < count; index++) {
    const back = count - 1 - index;
    switch (bucketIndex) {
      case 0:
        starts.push(addDays(todayDay, -back));
        break;
      case 1:
        starts.push(addDays(truncateWeek(todayDay, 0), -7 * back));
        break;
      case 2:
        starts.push(monthStart(yearOf(todayDay), monthOf(todayDay) - back));
        break;
      case 3:
        starts.push(monthStart(yearOf(todayDay), quarterStart - 3 * back));
        break;
      default:
        starts.push(dayFromParts(yearOf(todayDay) - back, 0, 1));
        break;
    }
  }
  return starts;
}

function bucketEnd(nextStart: number, todayDay: number): number {
  return Math.min(todayDay, nextStart - 1);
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

/** The Score line chart: the average strength of the last twelve buckets of one interval, ending today. */
export function buildScoreChart(habit: Habit, entries: Entry[], bucketIndex: number): ChartData {
  const data = new ChartData();
  const todayDay = today();
  const computed = computedEntries(habit, entries);
  const oldest = computed.length === 0 ? todayDay : computed[computed.length - 1].day;
  const starts = bucketStarts(todayDay, bucketIndex, CHART_BUCKETS);
  const from = Math.min(oldest, starts[0]);
  const series = scoreSeries(habit, entries, from, todayDay);
  for (let index = 0; index < starts.length; index++) {
    const start = starts[index];
    const end = index + 1 < starts.length ? bucketEnd(starts[index + 1], todayDay) : todayDay;
    let sum = 0.0;
    let days = 0;
    for (let day = start; day <= end; day++) {
      const value = series.get(day);
      if (value !== undefined) {
        sum += value;
        days++;
      }
    }
    const point = new ChartPoint();
    point.label = bucketLabel(start, bucketIndex);
    point.value = days === 0 ? 0.0 : sum / days;
    data.points.push(point);
  }
  data.maxValue = 1;
  return data;
}

/** The History bar chart: the grouped total of the last twelve buckets of one interval, ending today. */
export function buildHistoryChart(habit: Habit, entries: Entry[], bucketIndex: number): ChartData {
  const data = new ChartData();
  const todayDay = today();
  const computed = computedEntries(habit, entries);
  const starts = bucketStarts(todayDay, bucketIndex, CHART_BUCKETS);
  let max = 1;
  for (let index = 0; index < starts.length; index++) {
    const start = starts[index];
    const end = index + 1 < starts.length ? bucketEnd(starts[index + 1], todayDay) : todayDay;
    let total = 0.0;
    for (let day = start; day <= end; day++) {
      const value = entryValueAt(computed, day);
      if (habit.type === 1) {
        if (value !== UNKNOWN && value !== SKIP && value > 0) {
          total += value / 1000.0;
        }
      } else if (value === YES_MANUAL) {
        total += 1.0;
      }
    }
    const point = new ChartPoint();
    point.label = bucketLabel(start, bucketIndex);
    point.value = total;
    data.points.push(point);
    max = Math.max(max, total);
  }
  data.maxValue = max;
  return data;
}