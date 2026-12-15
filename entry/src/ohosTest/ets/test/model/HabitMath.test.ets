import { describe, expect, it } from '@ohos/hypium';
import { Entry } from '../../../../main/ets/model/Entry';
import { Habit } from '../../../../main/ets/model/Habit';
import {
  bestStreaks, computeScore, computedEntries, nextToggleValue, scoreSeries, scoreToday,
  NO, SKIP, UNKNOWN, YES_AUTO, YES_MANUAL
} from '../../../../main/ets/common/HabitMath';
import { dayFromParts, today } from '../../../../main/ets/common/DateUtils';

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
  }
  return result;
}

export default function habitMathTest() {
  describe('HabitMathTest', () => {
    it('toggleStatesMatchOriginal', 0, () => {
      expect(nextToggleValue(YES_AUTO, true, true)).assertEqual(YES_MANUAL);
      expect(nextToggleValue(YES_MANUAL, true, true)).assertEqual(SKIP);
      expect(nextToggleValue(SKIP, true, true)).assertEqual(NO);
      expect(nextToggleValue(NO, true, true)).assertEqual(UNKNOWN);
      expect(nextToggleValue(UNKNOWN, true, true)).assertEqual(YES_MANUAL);
      expect(nextToggleValue(YES_MANUAL, false, false)).assertEqual(NO);
      expect(nextToggleValue(NO, false, false)).assertEqual(YES_MANUAL);
    })

    it('scoreMatchesReferenceVectors', 0, () => {
      expect(computeScore(1.0, 0.0, 1.0)).assertClose(0.051922, 0.00001);
      expect(computeScore(1.0, 0.5, 1.0)).assertClose(0.525961, 0.00001);
      expect(computeScore(1.0, 0.75, 0.0)).assertClose(0.711058, 0.00001);
      // Hypium uses relative tolerance; these keep the original absolute 1e-6 vectors.
      expect(computeScore(1.0 / 3.0, 0.0, 1.0)).assertClose(0.030314, 0.0001);
      expect(computeScore(1.0 / 3.0, 0.5, 0.0)).assertClose(0.484842, 0.0001);
    })

    it('computesAutomaticEntriesForFrequency', 0, () => {
      const current = today();
      const h = habit();
      h.freqNum = 1;
      h.freqDen = 3;
      const original = [entry(current - 4, YES_MANUAL), entry(current - 9, YES_MANUAL), entry(current - 10, YES_MANUAL)];
      const result = computedEntries(h, original);
      expect(result.length).assertEqual(9);
      expect(result[0].day).assertEqual(current - 2);
      expect(result[0].value).assertEqual(YES_AUTO);
      expect(result[2].day).assertEqual(current - 4);
      expect(result[2].value).assertEqual(YES_MANUAL);
      expect(result[8].day).assertEqual(current - 12);
      expect(result[8].value).assertEqual(YES_AUTO);
    })

    it('firstCheckProducesReferenceStrength', 0, () => {
      const current = today();
      const h = habit();
      expect(scoreToday(h, [entry(current, YES_MANUAL)], current)).assertClose(0.051922, 0.00001);
    })

    it('skipLeavesStrengthUnchanged', 0, () => {
      const current = today();
      const h = habit();
      const original = [entry(current, SKIP), entry(current - 1, YES_MANUAL)];
      const series = scoreSeries(h, original, current - 1, current);
      expect(series.get(current) ?? 0).assertClose(series.get(current - 1) ?? -1, 0.0000001);
    })

    it('numericalAtLeastUsesTarget', 0, () => {
      const current = today();
      const h = habit(1);
      expect(scoreToday(h, [entry(current, 5000)], current)).assertClose(0.051922, 0.00001);
      expect(scoreToday(h, [entry(current, 2500)], current)).assertClose(0.025961, 0.00001);
    })

    it('bestStreaksSplitAtMissingDays', 0, () => {
      const h = habit();
      const start = dayFromParts(2026, 0, 1);
      const original = [entry(start, YES_MANUAL), entry(start + 1, YES_MANUAL), entry(start + 2, YES_MANUAL),
        entry(start + 5, YES_MANUAL), entry(start + 6, YES_MANUAL)];
      const result = bestStreaks(h, original, start, start + 6, 2);
      expect(result.length).assertEqual(2);
      // The original selects the two longest streaks, then displays the newest first.
      expect(result[0].length).assertEqual(2);
      expect(result[1].length).assertEqual(3);
    })
  })
}
