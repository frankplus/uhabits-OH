// One listener (the home-screen card bridge) that the data layer pings once per mutation, so the bound forms
// repaint after a habit, an entry or a preference changed. The form layer subscribes; the stores notify.
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'StoreEvents';

export class StoreEvents {
  private static listener: (() => void) | null = null;

  /** Register the single listener (the form bridge). A later subscribe replaces the earlier one. */
  static subscribe(listener: () => void): void {
    StoreEvents.listener = listener;
  }

  /** Tell the listener that stored data changed. Called at the end of every mutation; a listener that fails is logged, never rethrown. */
  static notify(): void {
    const listener = StoreEvents.listener;
    if (listener === null) {
      return;
    }
    try {
      listener();
    } catch (err) {
      hilog.error(0x0001, TAG, 'notify failed: %{public}s', JSON.stringify(err));
    }
  }
}
