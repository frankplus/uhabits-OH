import { beforeAll, describe, expect, it } from '@ohos/hypium';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { common } from '@kit.AbilityKit';
import { Habit } from '../../../../main/ets/model/Habit';
import { Entry } from '../../../../main/ets/model/Entry';
import { Settings } from '../../../../main/ets/model/Settings';
import {
  buildPayload,
  CARD_NAMES,
  cardKind,
  defaultDimension,
  isKnownCard,
  paletteArgb,
  CheckmarkRecord,
  FrequencyRecord,
  HistoryRecord,
  ScoreRecord,
  StreaksRecord,
  TargetRecord
} from '../../../../main/ets/forms/FormPayload';
import { dayFromParts, weekdayOf } from '../../../../main/ets/common/DateUtils';
import { YES_MANUAL } from '../../../../main/ets/common/HabitMath';

const delegator = abilityDelegatorRegistry.getAbilityDelegator();

/** A fixed civil day, so every formatted date is the same on every run. */
const DAY: number = dayFromParts(2024, 0, 15);

const CHECKMARK_KEYS = 'alpha,color,dayLabel,habitId,isNumerical,name,scoreText,value,valueText';
const SCORE_KEYS = 'alpha,bucketLabel,color,habitId,name,points,scoreText';
const STREAKS_KEYS = 'alpha,bestLen,bestRange,color,curLen,curRange,habitId,name';
const HISTORY_KEYS = 'alpha,color,firstWeekday,habitId,name,notesDays,todayIndex,weeks';
const FREQUENCY_KEYS = 'alpha,bars,color,habitId,labels,name';
const TARGET_KEYS = 'alpha,color,habitId,labels,name,target,targets,unit,values';

function yesNoHabit(): Habit {
  const habit = new Habit();
  habit.id = 1;
  habit.name = 'Exercise';
  habit.type = 0;
  habit.color = 7;
  habit.freqNum = 1;
  habit.freqDen = 1;
  return habit;
}

function measurableHabit(): Habit {
  const habit = new Habit();
  habit.id = 2;
  habit.name = 'Run';
  habit.type = 1;
  habit.color = 11;
  habit.freqNum = 1;
  habit.freqDen = 1;
  habit.targetValue = 5;
  habit.targetType = 0;
  habit.unit = 'km';
  return habit;
}

function entry(habitId: number, day: number, value: number, notes: string): Entry {
  const item = new Entry();
  item.habitId = habitId;
  item.day = day;
  item.value = value;
  item.notes = notes;
  return item;
}

function settingsOf(alpha: number): Settings {
  const settings = new Settings();
  settings.widgetOpacity = alpha;
  settings.firstWeekday = 0;
  settings.scoreInterval = 1;
  return settings;
}

function keysOf(json: string): string {
  const parsed = JSON.parse(json) as Record<string, Object>;
  return Object.keys(parsed).sort().join(',');
}

export default function formPayloadTest() {
  beforeAll(async () => {
    await delegator.getCurrentTopAbility();
  })

  describe('FormPayloadTest', () => {
    it('checkmarkCardBuildsTodayValueAndScore', 0, () => {
      const habit = yesNoHabit();
      const entries: Entry[] = [
        entry(1, DAY - 2, YES_MANUAL, ''),
        entry(1, DAY - 1, YES_MANUAL, 'Twenty pages'),
        entry(1, DAY, YES_MANUAL, '')
      ];
      const json = buildPayload('checkmark', habit, entries, settingsOf(255), DAY);
      expect(keysOf(json)).assertEqual(CHECKMARK_KEYS);
      const record = JSON.parse(json) as CheckmarkRecord;
      expect(record.habitId).assertEqual(1);
      expect(record.name).assertEqual('Exercise');
      expect(record.color).assertEqual(paletteArgb(7));
      expect(record.value).assertEqual(YES_MANUAL);
      expect(record.isNumerical).assertFalse();
      expect(record.valueText).assertEqual('✓');
      expect(record.scoreText.endsWith('%')).assertTrue();
      expect(record.dayLabel).assertEqual('Monday 15');
      expect(record.alpha).assertEqual(255);
    })

    it('checkmarkCardShowsAMeasurableValue', 0, () => {
      const habit = measurableHabit();
      const entries: Entry[] = [entry(2, DAY, 5000, 'Park run')];
      const json = buildPayload('checkmark', habit, entries, settingsOf(255), DAY);
      expect(keysOf(json)).assertEqual(CHECKMARK_KEYS);
      const record = JSON.parse(json) as CheckmarkRecord;
      expect(record.isNumerical).assertTrue();
      expect(record.value).assertEqual(YES_MANUAL);
      expect(record.valueText).assertEqual('5');
      expect(record.scoreText.endsWith('%')).assertTrue();
    })

    it('scoreCardBuildsThirtyBuckets', 0, () => {
      const habit = yesNoHabit();
      const entries: Entry[] = [
        entry(1, DAY - 1, YES_MANUAL, ''),
        entry(1, DAY, YES_MANUAL, '')
      ];
      const json = buildPayload('score', habit, entries, settingsOf(255), DAY);
      expect(keysOf(json)).assertEqual(SCORE_KEYS);
      const record = JSON.parse(json) as ScoreRecord;
      expect(record.points.length).assertEqual(30);
      expect(record.bucketLabel).assertEqual('Week');
      expect(record.scoreText.endsWith('%')).assertTrue();
      for (let index = 0; index < record.points.length; index++) {
        expect(record.points[index] >= 0 && record.points[index] <= 100).assertTrue();
      }
    })

    it('streaksCardBuildsBestAndCurrent', 0, () => {
      const habit = yesNoHabit();
      const entries: Entry[] = [
        entry(1, DAY - 3, YES_MANUAL, ''),
        entry(1, DAY - 2, YES_MANUAL, ''),
        entry(1, DAY - 1, YES_MANUAL, ''),
        entry(1, DAY, YES_MANUAL, '')
      ];
      const json = buildPayload('streaks', habit, entries, settingsOf(255), DAY);
      expect(keysOf(json)).assertEqual(STREAKS_KEYS);
      const record = JSON.parse(json) as StreaksRecord;
      expect(record.bestLen).assertEqual(4);
      expect(record.curLen).assertEqual(4);
      expect(record.bestRange.length > 0).assertTrue();
      expect(record.curRange.length > 0).assertTrue();
    })

    it('historyCardBuildsWeeksAndNotes', 0, () => {
      const habit = yesNoHabit();
      const entries: Entry[] = [
        entry(1, DAY - 1, YES_MANUAL, 'A note'),
        entry(1, DAY, YES_MANUAL, '')
      ];
      const json = buildPayload('history', habit, entries, settingsOf(255), DAY);
      expect(keysOf(json)).assertEqual(HISTORY_KEYS);
      const record = JSON.parse(json) as HistoryRecord;
      expect(record.weeks.length).assertEqual(8);
      for (let week = 0; week < record.weeks.length; week++) {
        expect(record.weeks[week].length).assertEqual(7);
      }
      expect(record.firstWeekday).assertEqual(0);
      expect(record.todayIndex).assertEqual(weekdayOf(DAY));
      expect(record.weeks[7][record.todayIndex]).assertEqual(YES_MANUAL);
      expect(record.notesDays.length).assertEqual(1);
      // The note is on the day before today. When today is the first day of its week that day ends the previous
      // column; otherwise it sits one row above today in the last column.
      const noteRow = (weekdayOf(DAY - 1) - record.firstWeekday + 7) % 7;
      const noteWeek = record.todayIndex === 0 ? record.weeks.length - 2 : record.weeks.length - 1;
      expect(record.notesDays[0]).assertEqual(noteWeek * 7 + noteRow);
    })

    it('frequencyCardBuildsSevenBars', 0, () => {
      const habit = yesNoHabit();
      const entries: Entry[] = [entry(1, DAY, YES_MANUAL, '')];
      const json = buildPayload('frequency', habit, entries, settingsOf(255), DAY);
      expect(keysOf(json)).assertEqual(FREQUENCY_KEYS);
      const record = JSON.parse(json) as FrequencyRecord;
      expect(record.bars.length).assertEqual(7);
      expect(record.labels.length).assertEqual(7);
      expect(record.labels[0]).assertEqual('Mon');
      for (let index = 0; index < record.bars.length; index++) {
        expect(record.bars[index] >= 0 && record.bars[index] <= 100).assertTrue();
      }
    })

    it('targetCardBuildsValuesAndTargets', 0, () => {
      const habit = measurableHabit();
      const entries: Entry[] = [entry(2, DAY, 5000, '')];
      const json = buildPayload('target', habit, entries, settingsOf(255), DAY);
      expect(keysOf(json)).assertEqual(TARGET_KEYS);
      const record = JSON.parse(json) as TargetRecord;
      expect(record.target).assertEqual(5);
      expect(record.unit).assertEqual('km');
      expect(record.values.length).assertEqual(5);
      expect(record.targets.length).assertEqual(5);
      expect(record.labels.length).assertEqual(5);
      expect(record.values[0]).assertClose(5, 0.000001);
      expect(record.values[1]).assertClose(5, 0.000001);
      expect(record.targets[0]).assertClose(5, 0.000001);
    })

    it('alphaFollowsTheWidgetOpacitySetting', 0, () => {
      const habit = yesNoHabit();
      const entries: Entry[] = [entry(1, DAY, YES_MANUAL, '')];
      for (let index = 0; index < CARD_NAMES.length; index++) {
        const json = buildPayload(CARD_NAMES[index], habit, entries, settingsOf(153), DAY);
        expect(json).assertContain('"alpha":153');
      }
    })

    it('payloadIsPlainJsonAndDeterministic', 0, () => {
      const habit = measurableHabit();
      const entries: Entry[] = [
        entry(2, DAY - 1, 3000, 'A note'),
        entry(2, DAY, 5000, '')
      ];
      for (let index = 0; index < CARD_NAMES.length; index++) {
        const card = CARD_NAMES[index];
        const first = buildPayload(card, habit, entries, settingsOf(255), DAY);
        const second = buildPayload(card, habit, entries, settingsOf(255), DAY);
        expect(first).assertEqual(second);
        expect(first.indexOf('$r')).assertEqual(-1);
        expect(first.indexOf('[object Object]')).assertEqual(-1);
        expect(JSON.stringify(JSON.parse(first))).assertEqual(first);
      }
    })

    it('unknownCardIsEmptyAndTheSixAreKnown', 0, () => {
      const habit = yesNoHabit();
      expect(buildPayload('nope', habit, [], settingsOf(255), DAY)).assertEqual('{}');
      expect(CARD_NAMES.length).assertEqual(6);
      for (let index = 0; index < CARD_NAMES.length; index++) {
        expect(isKnownCard(CARD_NAMES[index])).assertTrue();
        expect(defaultDimension(CARD_NAMES[index]).length > 0).assertTrue();
      }
      expect(cardKind('checkmark')).assertEqual(0);
      expect(cardKind('streaks')).assertEqual(0);
      expect(cardKind('target')).assertEqual(1);
      expect(cardKind('score')).assertEqual(-1);
      expect(isKnownCard('nope')).assertFalse();
    })
  })
}
