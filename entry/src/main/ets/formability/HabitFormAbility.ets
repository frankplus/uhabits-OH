// The form extension ability: the launcher starts it when a home-screen card is added, updated, removed or
// tapped. It runs in the app's own process (no `process` key in module.json5) and lands on the same FormStore
// and AutomationStore the screens use, so a card and the app always agree on which habit they show.
import { Want } from '@kit.AbilityKit';
import { formBindingData, FormExtensionAbility, formInfo, formProvider } from '@kit.FormKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AutomationStore } from '../model/AutomationStore';
import { FormStore } from '../model/FormStore';

const TAG = 'HabitForm';

export default class HabitFormAbility extends FormExtensionAbility {
  /** A want parameter as text; a numeric one (the dimension) is stringified. */
  private param(want: Want, key: string): string {
    const value = want.parameters?.[key];
    if (typeof value === 'string') {
      return value;
    }
    if (typeof value === 'number') {
      return `${value}`;
    }
    return '';
  }

  /** The launcher's grid dimension as the profile's "W*H" text. */
  private dimensionOf(want: Want): string {
    const raw = want.parameters?.[formInfo.FormParam.DIMENSION_KEY];
    if (typeof raw === 'string') {
      return raw;
    }
    if (typeof raw !== 'number') {
      return '';
    }
    if (raw === formInfo.FormDimension.Dimension_1_2) {
      return '1*2';
    }
    if (raw === formInfo.FormDimension.Dimension_2_2) {
      return '2*2';
    }
    if (raw === formInfo.FormDimension.Dimension_2_4) {
      return '2*4';
    }
    if (raw === formInfo.FormDimension.Dimension_4_4) {
      return '4*4';
    }
    return '';
  }

  /**
   * The card is being added: bind the form to the habit its card kind needs and answer with the first record.
   * When the store is already open (the app has run) the record is built synchronously from its snapshot; when
   * the form process is the first thing the platform started, the binding is written and pushed once the stores
   * are open.
   */
  onAddForm(want: Want): formBindingData.FormBindingData {
    const formId = this.param(want, formInfo.FormParam.IDENTITY_KEY);
    const card = this.param(want, formInfo.FormParam.NAME_KEY);
    const dimension = this.dimensionOf(want);
    const store = FormStore.getInstance();
    let payload = '{}';
    if (store.isReady()) {
      store.bindForm(formId, card, dimension).catch((err: Error) => {
        hilog.error(0x0000, TAG, 'bindForm form=%{public}s failed: %{public}s', formId, JSON.stringify(err));
      });
      payload = store.lastBoundPayload();
    } else {
      this.open(formId, card, dimension);
    }
    hilog.info(0x0000, TAG, 'HabitForm add form=%{public}s card=%{public}s dimension=%{public}s',
      formId, card, dimension);
    return formBindingData.createFormBindingData(JSON.parse(payload) as Record<string, Object>);
  }

  /** Open the stores in this process, bind the form and push its payload; the launcher then paints the card. */
  private async open(formId: string, card: string, dimension: string): Promise<void> {
    try {
      const store = FormStore.getInstance();
      await store.init(this.context);
      const json = await store.bindForm(formId, card, dimension);
      if (json === '{}') {
        return;
      }
      await formProvider.updateForm(formId,
        formBindingData.createFormBindingData(JSON.parse(json) as Record<string, Object>));
    } catch (err) {
      hilog.error(0x0000, TAG, 'onAddForm form=%{public}s failed: %{public}s', formId, JSON.stringify(err));
    }
  }

  /** The card is being refreshed: push the binding's current payload. */
  onUpdateForm(formId: string, wantParams?: Record<string, Object>): void {
    this.refresh(formId);
  }

  private refresh(formId: string): void {
    FormStore.getInstance().payloadForForm(formId).then((json: string) => {
      if (json === '{}') {
        return;
      }
      formProvider.updateForm(formId,
        formBindingData.createFormBindingData(JSON.parse(json) as Record<string, Object>)).catch((err: Error) => {
        hilog.error(0x0000, TAG, 'updateForm form=%{public}s failed: %{public}s', formId, JSON.stringify(err));
      });
    }).catch((err: Error) => {
      hilog.error(0x0000, TAG, 'payloadForForm form=%{public}s failed: %{public}s', formId, JSON.stringify(err));
    });
  }

  /** The card is being removed: drop its binding. */
  onRemoveForm(formId: string): void {
    FormStore.getInstance().removeForm(formId).catch((err: Error) => {
      hilog.error(0x0000, TAG, 'removeForm form=%{public}s failed: %{public}s', formId, JSON.stringify(err));
    });
  }

  /** A tap on a card: the same loop_action an automation app sends, applied through AutomationStore. */
  onFormEvent(formId: string, message: string): void {
    try {
      AutomationStore.getInstance().applyWant(message).catch((err: Error) => {
        hilog.error(0x0000, TAG, 'applyWant form=%{public}s failed: %{public}s', formId, JSON.stringify(err));
      });
    } catch (err) {
      hilog.error(0x0000, TAG, 'onFormEvent form=%{public}s failed: %{public}s', formId, JSON.stringify(err));
    }
  }
}
