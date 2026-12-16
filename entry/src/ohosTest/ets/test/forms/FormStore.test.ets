import { abilityDelegatorRegistry } from '@kit.TestKit';
import { common } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { afterEach, beforeAll, describe, expect, it } from '@ohos/hypium';
import { Habit } from '../../../../main/ets/model/Habit';
import { HabitStore } from '../../../../main/ets/model/HabitStore';
import { Settings } from '../../../../main/ets/model/Settings';
import { SettingsStore } from '../../../../main/ets/model/SettingsStore';
import { FormStore } from '../../../../main/ets/model/FormStore';
import { WidgetCard } from '../../../../main/ets/model/WidgetCard';
import { CheckmarkRecord } from '../../../../main/ets/forms/FormPayload';
import { today } from '../../../../main/ets/common/DateUtils';
import { YES_MANUAL } from '../../../../main/ets/common/HabitMath';

const TAG = 'FormStoreTest';
const delegator = abilityDelegatorRegistry.getAbilityDelegator();

function bindingOf(cards: WidgetCard[], formId: string): WidgetCard {
  const found = cards.find((card: WidgetCard) => card.formId === formId);
  return found === undefined ? new WidgetCard() : found;
}

let context: common.Context;
const created: number[] = [];

async function seed(type: number, name: string, target: number): Promise<number> {
  const habit = new Habit();
  habit.name = name;
  habit.type = type;
  habit.targetValue = target;
  habit.unit = type === 1 ? 'km' : '';
  const id = await HabitStore.getInstance().saveHabit(habit);
  created.push(id);
  return id;
}

async function removeFormsFile(): Promise<void> {
  const path = `${context.filesDir}/forms.json`;
  try {
    if (fileIo.accessSync(path)) {
      fileIo.unlinkSync(path);
    }
  } catch (err) {
    hilog.warn(0x0001, TAG, 'removing forms.json failed: %{public}s', JSON.stringify(err));
  }
}

export default function formStoreTest() {
  beforeAll(async () => {
    const ability = await delegator.getCurrentTopAbility();
    context = ability.context;
    await HabitStore.getInstance().init(context);
    await SettingsStore.getInstance().init(context);
    await SettingsStore.getInstance().save(new Settings());
  })

  describe('FormStoreTest', () => {
    afterEach(async () => {
      await HabitStore.getInstance().deleteHabits(created.slice());
      created.length = 0;
      await removeFormsFile();
    })

    it('bindWritesAndListReadsAcrossARecreatedStore', 0, async () => {
      const yesNo = await seed(0, 'Store checkmark', 0);
      const store = new FormStore();
      await store.init(context);
      await store.bind('checkmark', yesNo);

      const cards = await store.list();
      const bound = bindingOf(cards, 'default:checkmark');
      expect(bound.card).assertEqual('checkmark');
      expect(bound.habitId).assertEqual(yesNo);
      expect(bound.dimension).assertEqual('2*2');

      const recreated = new FormStore();
      await recreated.init(context);
      const again = bindingOf(await recreated.list(), 'default:checkmark');
      expect(again.habitId).assertEqual(yesNo);
      expect(again.card).assertEqual('checkmark');
    })

    it('unbindDropsEveryBindingOfTheCard', 0, async () => {
      const yesNo = await seed(0, 'Unbind checkmark', 0);
      const store = new FormStore();
      await store.init(context);
      await store.bind('checkmark', yesNo);
      await store.bindForm('form-unbind', 'checkmark', '2*2');
      expect((await store.list()).length).assertLarger(0);

      await store.unbind('checkmark');
      const cards = await store.list();
      expect(cards.find((card: WidgetCard) => card.card === 'checkmark') === undefined).assertTrue();
    })

    it('bindRejectsAnUnknownHabit', 0, async () => {
      const store = new FormStore();
      await store.init(context);
      let rejected = false;
      try {
        await store.bind('checkmark', 987654);
      } catch (err) {
        rejected = true;
      }
      expect(rejected).assertTrue();
    })

    it('defaultHabitUsesTheStoredBindingThenTheFirstOfKind', 0, async () => {
      const yesNo = await seed(0, 'Default checkmark', 0);
      await seed(1, 'Default target', 5);
      const store = new FormStore();
      await store.init(context);

      const firstBoolean = await store.defaultHabit('checkmark');
      expect(firstBoolean > 0).assertTrue();
      const booleanHabit = await HabitStore.getInstance().getHabit(firstBoolean);
      expect(booleanHabit.type).assertEqual(0);

      const firstNumerical = await store.defaultHabit('target');
      expect(firstNumerical > 0).assertTrue();
      const numericalHabit = await HabitStore.getInstance().getHabit(firstNumerical);
      expect(numericalHabit.type).assertEqual(1);

      await store.bind('checkmark', yesNo);
      expect(await store.defaultHabit('checkmark')).assertEqual(yesNo);
      expect(await store.defaultHabit('nope')).assertEqual(0);
    })

    it('payloadForBuildsTheRecordAndReturnsEmptyForUnknown', 0, async () => {
      const yesNo = await seed(0, 'Payload habit', 0);
      await HabitStore.getInstance().setEntry(yesNo, today(), YES_MANUAL, '');
      const store = new FormStore();
      await store.init(context);

      const json = await store.payloadFor('checkmark', yesNo);
      expect(json === '{}').assertFalse();
      const record = JSON.parse(json) as CheckmarkRecord;
      expect(record.habitId).assertEqual(yesNo);
      expect(record.value).assertEqual(YES_MANUAL);
      expect(await store.payloadFor('nope', yesNo)).assertEqual('{}');
      expect(await store.payloadFor('checkmark', 987654)).assertEqual('{}');
    })

    it('bindFormRemoveFormAndPayloadForForm', 0, async () => {
      const yesNo = await seed(0, 'Form habit', 0);
      const store = new FormStore();
      await store.init(context);
      await store.bind('checkmark', yesNo);

      const json = await store.bindForm('form-1', 'checkmark', '2*2');
      expect(json === '{}').assertFalse();
      const bound = bindingOf(await store.list(), 'form-1');
      expect(bound.card).assertEqual('checkmark');
      expect(bound.habitId).assertEqual(yesNo);
      expect(bound.dimension).assertEqual('2*2');

      const fromForm = await store.payloadForForm('form-1');
      expect(fromForm === '{}').assertFalse();
      expect((JSON.parse(fromForm) as CheckmarkRecord).habitId).assertEqual(yesNo);

      await store.removeForm('form-1');
      const cards = await store.list();
      expect(cards.find((card: WidgetCard) => card.formId === 'form-1') === undefined).assertTrue();
      expect(await store.payloadForForm('form-1')).assertEqual('{}');
    })

    it('updateAllPushesEveryBinding', 0, async () => {
      const yesNo = await seed(0, 'Update habit', 0);
      const store = new FormStore();
      await store.init(context);
      await store.bind('checkmark', yesNo);
      const count = await store.updateAll();
      expect(count).assertLarger(0);
    })
  })
}
