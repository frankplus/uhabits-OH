// Focused tests for the habit-detail derivations: the overview row, the target ratios and the two chart series.
// Date-anchored expectations use days relative to the shared today() so they hold on any device date;
// the formatting helpers are pinned to fixed civil days. Both charts always carry a full window of buckets.
import { describe, expect, it } from '@ohos/hypium';
import { Entry } from '../../../../../main/ets/model/Entry';
import { Habit } from '../../../../../main/ets/model/Habit';
import {
  buildHistoryChart,
  buildOverview,
  buildScoreChart,
  buildTarget,
  bucketLabel,
  percentText,
  shortDate,
  signedPercentText,
  ChartData,
  ChartPoint
} from '../../../../../main/ets/components/showhabit/ShowHabitData';
import { NO, SKIP, YES_AUTO, YES_MANUAL } from '../../../../../main/ets/common/HabitMath';
import { dateOf, dayFromParts, today, truncateWeek } from '../../../../../main/ets/common/DateUtils';

const CHART_POINTS: number = 12;

function entry(day: number, value: number, notes: string = ''): Entry {
  const result = new Entry();
  result.day = day;
  result.value = value;
  result.notes = notes;
  return result;
}

function habit(type: number = 0): Habit {
  const result = new Habit();
  result.type = type;
  if (type === 1) {
    result.targetValue = 5;
    result.targetType = 0;
    result.unit = 'km';
  }
  return result;
}

export default function showHabitDataTest() {
  describe('ShowHabitDataTest', () => {
    it('formatsFixedCivilDaysWithoutLocale', 0, () => {
      const day = dayFromParts(2026, 11, 15);
      expect(shortDate(day)).assertEqual('15/12');
      expect(bucketLabel(day, 0)).assertEqual('15');
      expect(bucketLabel(day, 1)).assertEqual('15/12');
      expect(bucketLabel(day, 2)).assertEqual('12');
      expect(bucketLabel(day, 3)).assertEqual('12');
      expect(bucketLabel(day, 4)).assertEqual('2026');
      expect(shortDate(dayFromParts(2025, 0, 3))).assertEqual('3/1');
      expect(percentText(0)).assertEqual('0%');
      expect(percentText(0.051922)).assertEqual('5%');
      expect(percentText(0.14784)).assertEqual('15%');
      expect(signedPercentText(0.051922)).assertEqual('+5%');
      expect(signedPercentText(0)).assertEqual('0%');
      expect(signedPercentText(-0.03)).assertEqual('-3%');
    })

    it('overviewRowMatchesOriginalFirstCheck', 0, () => {
      const current = today();
      const data = buildOverview(habit(), [entry(current, YES_MANUAL)]);
      expect(data.scoreText).assertEqual('5%');
      expect(data.monthText).assertEqual('+5%');
      expect(data.yearText).assertEqual('+5%');
      expect(data.totalText).assertEqual('1');
      expect(data.ringValue).assertClose(5.1922, 0.001);
    })

    it('overviewTotalsCountManualChecksOnly', 0, () => {
      const current = today();
      const entries = [
        entry(current, YES_MANUAL),
        entry(current - 1, YES_AUTO),
        entry(current - 2, YES_MANUAL),
        entry(current - 3, NO)
      ];
      const data = buildOverview(habit(), entries);
      expect(data.totalText).assertEqual('2');
    })

    it('targetRatiosFollowCompletedOverTarget', 0, () => {
      const current = today();
      const full = buildTarget(habit(1), [entry(current, 5000)]);
      expect(full.length).assertEqual(5);
      expect(full[0].value).assertEqual('5 / 5');
      expect(full[0].ratio).assertEqual(1);
      const half = buildTarget(habit(1), [entry(current, 2500)]);
      expect(half[0].value).assertEqual('2.5 / 5');
      expect(half[0].ratio).assertEqual(0.5);
      const over = buildTarget(habit(1), [entry(current, 8000)]);
      expect(over[0].ratio).assertEqual(1);
      expect(buildTarget(habit(), []).length).assertEqual(0);
    })

    it('scoreChartDailyBucketsMatchReferenceStrength', 0, () => {
      const current = today();
      const entries = [
        entry(current - 2, YES_MANUAL),
        entry(current - 1, YES_MANUAL),
        entry(current, YES_MANUAL)
      ];
      const chart: ChartData = buildScoreChart(habit(), entries, 0);
      expect(chart.points.length).assertEqual(CHART_POINTS);
      expect(percentText(chart.points[0].value)).assertEqual('0%');
      expect(percentText(chart.points[8].value)).assertEqual('0%');
      expect(percentText(chart.points[9].value)).assertEqual('5%');
      expect(percentText(chart.points[10].value)).assertEqual('10%');
      expect(percentText(chart.points[11].value)).assertEqual('15%');
      expect(chart.points[9].label).assertEqual(`${dateOf(current - 2)}`);
      expect(chart.points[11].label).assertEqual(`${dateOf(current)}`);
      expect(chart.maxValue).assertEqual(1);
    })

    it('scoreChartWithoutEntriesKeepsAFullAxisWindow', 0, () => {
      const current = today();
      const chart = buildScoreChart(habit(), [], 0);
      expect(chart.points.length).assertEqual(CHART_POINTS);
      expect(chart.points[0].value).assertEqual(0);
      expect(chart.points[CHART_POINTS - 1].value).assertEqual(0);
      expect(chart.points[0].label).assertEqual(`${dateOf(current - 11)}`);
      expect(chart.points[CHART_POINTS - 1].label).assertEqual(`${dateOf(current)}`);
    })

    it('scoreChartCoversEveryInterval', 0, () => {
      const current = today();
      const entries = [entry(current, YES_MANUAL)];
      for (let interval = 0; interval < 5; interval++) {
        const chart = buildScoreChart(habit(), entries, interval);
        expect(chart.points.length).assertEqual(CHART_POINTS);
        expect(chart.points[CHART_POINTS - 1].value > 0).assertTrue();
        expect(chart.points[CHART_POINTS - 1].label.length > 0).assertTrue();
      }
    })

    it('historyChartDailySumsMeasurableValues', 0, () => {
      const current = today();
      const entries = [
        entry(current - 2, SKIP),
        entry(current - 1, 2500),
        entry(current, 5000)
      ];
      const chart = buildHistoryChart(habit(1), entries, 0);
      expect(chart.points.length).assertEqual(CHART_POINTS);
      expect(chart.points[8].value).assertEqual(0);
      expect(chart.points[9].value).assertEqual(0);
      expect(chart.points[10].value).assertEqual(2.5);
      expect(chart.points[11].value).assertEqual(5);
      expect(chart.maxValue).assertEqual(5);
      expect(chart.points[9].label).assertEqual(`${dateOf(current - 2)}`);
    })

    it('historyChartDailyCountsManualChecks', 0, () => {
      const current = today();
      const entries = [entry(current - 2, YES_MANUAL), entry(current, YES_MANUAL)];
      const chart = buildHistoryChart(habit(), entries, 0);
      expect(chart.points.length).assertEqual(CHART_POINTS);
      expect(chart.points[9].value).assertEqual(1);
      expect(chart.points[10].value).assertEqual(0);
      expect(chart.points[11].value).assertEqual(1);
      expect(chart.maxValue).assertEqual(1);
    })

    it('historyChartWithoutEntriesKeepsAFullLabelledWindow', 0, () => {
      const current = today();
      const chart = buildHistoryChart(habit(), [], 0);
      expect(chart.points.length).assertEqual(CHART_POINTS);
      expect(chart.points[0].value).assertEqual(0);
      expect(chart.points[CHART_POINTS - 1].value).assertEqual(0);
      expect(chart.points[0].label).assertEqual(`${dateOf(current - 11)}`);
      expect(chart.points[CHART_POINTS - 1].label).assertEqual(`${dateOf(current)}`);
      expect(chart.maxValue).assertEqual(1);
    })

    it('historyChartWeeklyBucketsAlignToMonday', 0, () => {
      const current = today();
      const chart = buildHistoryChart(habit(), [entry(current, YES_MANUAL)], 1);
      expect(chart.points.length).assertEqual(CHART_POINTS);
      expect(chart.points[CHART_POINTS - 2].value).assertEqual(0);
      expect(chart.points[CHART_POINTS - 1].value).assertEqual(1);
      expect(chart.points[CHART_POINTS - 1].label).assertEqual(shortDate(truncateWeek(current, 0)));
      expect(chart.maxValue).assertEqual(1);
    })

    it('historyChartCoversEveryInterval', 0, () => {
      const current = today();
      const entries = [entry(current, 5000)];
      for (let interval = 0; interval < 5; interval++) {
        const chart = buildHistoryChart(habit(1), entries, interval);
        expect(chart.points.length).assertEqual(CHART_POINTS);
        expect(chart.points[CHART_POINTS - 1].value).assertEqual(5);
        expect(chart.points[CHART_POINTS - 1].label.length > 0).assertTrue();
        let total = 0;
        chart.points.forEach((point: ChartPoint) => {
          total += point.value;
        });
        expect(total).assertEqual(5);
      }
    })
  })
}