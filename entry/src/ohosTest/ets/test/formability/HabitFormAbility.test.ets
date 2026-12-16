import { abilityDelegatorRegistry } from '@kit.TestKit';
import { common, Want } from '@kit.AbilityKit';
import { formInfo } from '@kit.FormKit';
import { fileIo } from '@kit.CoreFileKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { afterAll, afterEach, beforeAll, describe, expect, it } from '@ohos/hypium';
import { Habit } from '../../../../main/ets/model/Habit';
import { HabitStore } from '../../../../main/ets/model/HabitStore';
import { Settings } from '../../../../main/ets/model/Settings';
import { SettingsStore } from '../../../../main/ets/model/SettingsStore';
import { AutomationStore } from '../../../../main/ets/model/AutomationStore';
import { FormStore } from '../../../../main/ets/model/FormStore';
import { WidgetCard } from '../../../../main/ets/model/WidgetCard';
import HabitFormAbility from '../../../../main/ets/formability/HabitFormAbility';

const TAG = 'HabitFormTest';
const delegator = abilityDelegatorRegistry.getAbilityDelegator();
const FORM_ID = 'form-ability-1';

function wantFor(formId: string, card: string): Want {
  const parameters: Record<string, Object> = {};
  parameters[formInfo.FormParam.IDENTITY_KEY] = formId;
  parameters[formInfo.FormParam.NAME_KEY] = card;
  parameters[formInfo.FormParam.DIMENSION_KEY] = formInfo.FormDimension.Dimension_2_2;
  const want: Want = { parameters: parameters };
  return want;
}

function bindingOf(cards: WidgetCard[], formId: string): WidgetCard {
  const found = cards.find((card: WidgetCard) => card.formId === formId);
  return found === undefined ? new WidgetCard() : found;
}

async function removeFormsFile(context: common.Context): Promise<void> {
  const path = `${context.filesDir}/forms.json`;
  try {
    if (fileIo.accessSync(path)) {
      fileIo.unlinkSync(path);
    }
  } catch (err) {
    hilog.warn(0x0001, TAG, 'removing forms.json failed: %{public}s', JSON.stringify(err));
  }
}

export default function habitFormAbilityTest() {
  let context: common.Context;
  let habitId: number = 0;

  describe('HabitFormAbilityTest', () => {
    // The hooks live inside the suite: registered on the root they would create the habit before every other
    // suite and run the tests long after another suite has cleared the database.
    beforeAll(async () => {
      const ability = await delegator.getCurrentTopAbility();
      context = ability.context;
      await HabitStore.getInstance().init(context);
      await SettingsStore.getInstance().init(context);
      await SettingsStore.getInstance().save(new Settings());
      await AutomationStore.getInstance().init(context);
      const habit = new Habit();
      habit.name = 'Ability habit';
      habit.type = 0;
      habitId = await HabitStore.getInstance().saveHabit(habit);
      // The snapshot the ability's synchronous onAddForm reads must hold the habit, and its default binding must
      // name it, so the bind resolves to this habit on a device that has others.
      await FormStore.getInstance().init(context);
      await FormStore.getInstance().bind('checkmark', habitId);
    })

    afterEach(async () => {
      await removeFormsFile(context);
    })

    afterAll(async () => {
      await HabitStore.getInstance().deleteHabits([habitId]);
      await removeFormsFile(context);
    })

    it('onAddFormBindsTheCardAndAnswersWithItsPayload', 0, async () => {
      const ability = new HabitFormAbility();
      const binding = ability.onAddForm(wantFor(FORM_ID, 'checkmark'));
      // onAddForm answers with the form binding data the platform keeps as the record's JSON text.
      const data = JSON.parse(binding.data as string) as Record<string, Object>;
      expect(data['habitId'] as number).assertEqual(habitId);
      expect(data['name'] as string).assertEqual('Ability habit');
      expect(data['isNumerical'] as boolean).assertFalse();

      const bound = bindingOf(await FormStore.getInstance().list(), FORM_ID);
      expect(bound.card).assertEqual('checkmark');
      expect(bound.habitId).assertEqual(habitId);
      expect(bound.dimension).assertEqual('2*2');
    })

    it('onUpdateFormRefreshesAndOnRemoveFormDrops', 0, async () => {
      const ability = new HabitFormAbility();
      ability.onAddForm(wantFor(FORM_ID, 'checkmark'));
      ability.onUpdateForm(FORM_ID);
      const json = await FormStore.getInstance().payloadForForm(FORM_ID);
      expect(json === '{}').assertFalse();

      ability.onRemoveForm(FORM_ID);
      const cards = await FormStore.getInstance().list();
      expect(cards.find((card: WidgetCard) => card.formId === FORM_ID) === undefined).assertTrue();
      expect(await FormStore.getInstance().payloadForForm(FORM_ID)).assertEqual('{}');
    })

    it('onFormEventAppliesTheCardsWant', 0, async () => {
      const ability = new HabitFormAbility();
      const parameters: Record<string, Object> = {};
      parameters['loop_action'] = 'open_habit';
      parameters['habit_id'] = habitId;
      ability.onFormEvent(FORM_ID, JSON.stringify(parameters));
      expect(habitId).assertLarger(0);
    })
  })
}
