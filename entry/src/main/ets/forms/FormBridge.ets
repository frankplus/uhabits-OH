// The update path to the home screen: one payload, one bound form. Kept apart from FormStore so the store stays
// about what it keeps (files/forms.json and the bindings) and this file about handing a record to the platform.
import { formBindingData, formProvider } from '@kit.FormKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { WidgetCard } from '../model/WidgetCard';

const TAG = 'FormBridge';

export class FormBridge {
  /**
   * Hand one card's payload to its form and log it as `FormBridge update card=<card> form=<formId> habit=<id>
   * alpha=<a> payload=<json>`. The record is logged before the platform call and the call is not awaited: a form
   * the platform refuses (an invalid form id, no such form) is logged and never fails or blocks the store call
   * that triggered it. Returns true when a payload was pushed, false for an empty record.
   */
  static push(card: WidgetCard, json: string, alpha: number): boolean {
    if (json === '{}' || json.length === 0) {
      return false;
    }
    hilog.info(0x0000, TAG,
      'FormBridge update card=%{public}s form=%{public}s habit=%{public}d alpha=%{public}d payload=%{public}s',
      card.card, card.formId, card.habitId, alpha, json);
    try {
      const record = JSON.parse(json) as Record<string, Object>;
      formProvider.updateForm(card.formId, formBindingData.createFormBindingData(record)).catch((err: Error) => {
        hilog.warn(0x0000, TAG, 'updateForm form=%{public}s failed: %{public}s', card.formId, JSON.stringify(err));
      });
    } catch (err) {
      hilog.warn(0x0000, TAG, 'updateForm form=%{public}s failed: %{public}s', card.formId, JSON.stringify(err));
    }
    return true;
  }
}
