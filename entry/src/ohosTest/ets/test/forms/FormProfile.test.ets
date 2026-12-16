import { abilityDelegatorRegistry } from '@kit.TestKit';
import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { beforeAll, describe, expect, it } from '@ohos/hypium';

const delegator = abilityDelegatorRegistry.getAbilityDelegator();
/** The test module's own name; its context is the one that holds the rawfile. */
const TEST_MODULE = 'entry_test';

/**
 * The keys the API 23 form schema allows in a form entry, read from the SDK's own
 * toolchains/modulecheck/forms.json (`propertyNames.enum`).
 */
const SCHEMA_KEYS: string[] = [
  'name', 'displayName', 'description', 'src', 'uiSyntax', 'isDynamic', 'transparencyEnabled', 'window',
  'colorMode', 'formConfigAbility', 'formVisibleNotify', 'isDefault', 'updateEnabled', 'scheduledUpdateTime',
  'multiScheduledUpdateTime', 'updateDuration', 'defaultDimension', 'supportDimensions', 'dataProxyEnabled',
  'metadata', 'conditionUpdate', 'fontScaleFollowSystem', 'supportShapes', 'previewImages', 'renderingMode',
  'enableBlurBackground', 'funInteractionParams', 'sceneAnimationParams', 'resizable', 'groupId',
  'supportDeviceTypes', 'supportDevicePerformanceClasses', 'standby'
];

/** The six cards the profile must offer, in the order the picker shows them. */
const CARD_NAMES: string[] = ['checkmark', 'score', 'streaks', 'history', 'frequency', 'target'];

/** The card sources, in the same order: the file names are not the card names. */
const CARD_SRC: string[] = [
  './ets/widgets/cards/CheckmarkCard.ets',
  './ets/widgets/cards/ScoreCard.ets',
  './ets/widgets/cards/StreakCard.ets',
  './ets/widgets/cards/HistoryCard.ets',
  './ets/widgets/cards/FrequencyCard.ets',
  './ets/widgets/cards/TargetCard.ets'
];

const CONFIG_ABILITY = 'ability://com.oniro.factory.uhabits.EntryAbility';

interface FormEntry {
  name: string;
  displayName: string;
  description: string;
  src: string;
  uiSyntax: string;
  isDynamic: boolean;
  colorMode: string;
  transparencyEnabled: boolean;
  formConfigAbility: string;
  formVisibleNotify: boolean;
  isDefault: boolean;
  updateEnabled: boolean;
  scheduledUpdateTime: string;
  defaultDimension: string;
  supportDimensions: string[];
  renderingMode: string;
}

interface FormProfile {
  forms: FormEntry[];
}

/**
 * The profile is compiled into the HAP's resources and no runtime API reads it back, so the test parses a copy of
 * `resources/base/profile/habit_forms.json` shipped as a rawfile (`entry/src/ohosTest/resources/rawfile/`); the two
 * files must stay identical.
 */
async function profileText(context: common.Context): Promise<string> {
  const bytes = await context.resourceManager.getRawFileContent('habit_forms.json');
  return util.TextDecoder.create('utf-8').decodeToString(bytes);
}

/** The text of a `$string:<name>` reference, looked up by name so the test HAP's resource ids do not matter. */
function resourceText(context: common.Context, reference: string): string {
  const name = reference.startsWith('$string:') ? reference.substring('$string:'.length) : reference;
  return context.resourceManager.getStringByNameSync(name);
}

export default function formProfileTest() {
  let context: common.Context;

  beforeAll(async () => {
    // The top ability's resource manager cannot see the test HAP's rawfile; the test module's own context can.
    context = delegator.getAppContext().createModuleContext(TEST_MODULE);
  })

  describe('FormProfileTest', () => {
    it('profileHasTheSixCardsInOrder', 0, async () => {
      const profile = JSON.parse(await profileText(context)) as FormProfile;
      expect(profile.forms.length).assertEqual(6);
      for (let index = 0; index < CARD_NAMES.length; index++) {
        expect(profile.forms[index].name).assertEqual(CARD_NAMES[index]);
      }
    })

    it('exactlyOneCardIsTheDefault', 0, async () => {
      const profile = JSON.parse(await profileText(context)) as FormProfile;
      let defaults = 0;
      for (let index = 0; index < profile.forms.length; index++) {
        if (profile.forms[index].isDefault) {
          defaults++;
        }
      }
      expect(defaults).assertEqual(1);
      expect(profile.forms[0].name).assertEqual('checkmark');
      expect(profile.forms[0].isDefault).assertTrue();
    })

    it('eachCardSupportsItsDefaultDimension', 0, async () => {
      const profile = JSON.parse(await profileText(context)) as FormProfile;
      for (let index = 0; index < profile.forms.length; index++) {
        const entry = profile.forms[index];
        expect(entry.supportDimensions.indexOf(entry.defaultDimension) >= 0).assertTrue();
        expect(entry.supportDimensions.length > 0).assertTrue();
      }
    })

    it('everyKeyIsInTheFormSchema', 0, async () => {
      const profile = JSON.parse(await profileText(context)) as FormProfile;
      for (let index = 0; index < profile.forms.length; index++) {
        const keys = Object.keys(profile.forms[index]);
        for (let key = 0; key < keys.length; key++) {
          expect(SCHEMA_KEYS.indexOf(keys[key]) >= 0).assertTrue();
        }
      }
    })

    it('everyCardIsAnArktsFullColorDynamicForm', 0, async () => {
      const profile = JSON.parse(await profileText(context)) as FormProfile;
      for (let index = 0; index < profile.forms.length; index++) {
        const entry = profile.forms[index];
        expect(entry.uiSyntax).assertEqual('arkts');
        expect(entry.colorMode).assertEqual('auto');
        expect(entry.isDynamic).assertTrue();
        expect(entry.transparencyEnabled).assertFalse();
        expect(entry.renderingMode).assertEqual('fullColor');
        expect(entry.updateEnabled).assertTrue();
        expect(entry.scheduledUpdateTime).assertEqual('00:05');
        expect(entry.formVisibleNotify).assertTrue();
        expect(entry.formConfigAbility).assertEqual(CONFIG_ABILITY);
        expect(entry.src).assertEqual(CARD_SRC[index]);
      }
    })

    it('everyNameAndDescriptionResolvesToAString', 0, async () => {
      const profile = JSON.parse(await profileText(context)) as FormProfile;
      for (let index = 0; index < profile.forms.length; index++) {
        const entry = profile.forms[index];
        expect(entry.displayName.startsWith('$string:form_')).assertTrue();
        expect(entry.description.startsWith('$string:form_')).assertTrue();
        expect(resourceText(context, entry.displayName).length > 0).assertTrue();
        expect(resourceText(context, entry.description).length > 0).assertTrue();
      }
      expect(resourceText(context, '$string:form_checkmark_name')).assertEqual('Checkmark');
      expect(resourceText(context, '$string:form_target_name')).assertEqual('Target');
    })
  })
}
