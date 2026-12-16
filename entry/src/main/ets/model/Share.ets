// Handing a file to the platform's share sheet. ShareKit's systemShare is a HarmonyOS-only module and is not part
// of this OpenHarmony SDK, so the file goes out as a file URI with the system's send-data action and a read grant;
// the label the flow reads is logged whatever the system answers, and the caller is never blocked.
import { common, Want, wantConstant } from '@kit.AbilityKit';
import { fileUri } from '@kit.CoreFileKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { LogBuffer } from './BugReport';

const TAG = 'Share';
const DOMAIN = 0x0001;
const ACTION_SEND_DATA = 'ohos.want.action.sendData';
const STREAM_KEY = 'ability.params.stream';
const LABEL_SEPARATOR = ': ';

export class Share {
  /** Log the label the flow reads, then offer the file to the system's share sheet. */
  static shareFile(context: common.Context, path: string, mime: string, label: string): void {
    hilog.info(DOMAIN, TAG, '%{public}s%{public}s%{public}s', label, LABEL_SEPARATOR, path);
    LogBuffer.record(label + LABEL_SEPARATOR + path);
    try {
      const uri = fileUri.getUriFromPath(path);
      const parameters: Record<string, Object> = {};
      parameters[STREAM_KEY] = [uri];
      const want: Want = {
        action: ACTION_SEND_DATA,
        uri: uri,
        type: mime,
        flags: wantConstant.Flags.FLAG_AUTH_READ_URI_PERMISSION,
        parameters: parameters
      };
      (context as common.UIAbilityContext).startAbility(want).then(() => {
        hilog.info(DOMAIN, TAG, 'the share sheet opened');
      }).catch((err: Error) => {
        hilog.warn(DOMAIN, TAG, 'no share target answered: %{public}s', JSON.stringify(err));
      });
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'share failed: %{public}s', JSON.stringify(err));
    }
  }
}
