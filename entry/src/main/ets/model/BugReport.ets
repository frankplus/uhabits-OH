// The original's bug reporter, ported from uhabits-android AndroidBugReporter.kt: the same begin/end markers and
// the same labels (App Version Name, App Version Code, OS Version, OS API Level, Device, Model (Product),
// Manufacturer, Other tags, Screen Width, Screen Height, External storage state). A normal app cannot read logcat
// on OpenHarmony, so the logcat section is the app's own recent log buffer and the report says so.
import { common } from '@kit.AbilityKit';
import { bundleManager } from '@kit.AbilityKit';
import { deviceInfo } from '@kit.BasicServicesKit';
import { display } from '@kit.ArkUI';
import { fileIo } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Links } from '../common/Links';

const TAG = 'BugReport';
const DOMAIN = 0x0001;
const LOGS_DIR = 'Logs';
const LOG_PREFIX = 'Log ';
const TXT_SUFFIX = '.txt';
const REPORT_BEGIN = '---------- BUG REPORT BEGINS ----------\n';
const REPORT_END = '---------- BUG REPORT ENDS ------------\n';
const NO_LINES = 'no app log lines recorded';
const NOTE = 'Note: a normal app cannot read logcat on OpenHarmony; the lines below are the app own recent log buffer.\n';
const LABEL_VERSION_NAME = 'App Version Name: ';
const LABEL_VERSION_CODE = 'App Version Code: ';
const LABEL_OS_VERSION = 'OS Version: ';
const LABEL_OS_API = 'OS API Level: ';
const LABEL_DEVICE = 'Device: ';
const LABEL_MODEL = 'Model (Product): ';
const LABEL_MANUFACTURER = 'Manufacturer: ';
const LABEL_TAGS = 'Other tags: ';
const LABEL_SCREEN_WIDTH = 'Screen Width: ';
const LABEL_SCREEN_HEIGHT = 'Screen Height: ';
const LABEL_STORAGE = 'External storage state: ';
const OPEN_PAREN = ' (';
const CLOSE_PAREN = ')';
const NEWLINE = '\n';
const STORAGE_MOUNTED = 'mounted';
const STORAGE_UNMOUNTED = 'unmounted';
const MAX_LINES = 250;

/** The app's own recent log lines, the only log a normal app can read back on OpenHarmony. */
export class LogBuffer {
  private static lines: string[] = [];

  static record(message: string): void {
    LogBuffer.lines.push(message);
    while (LogBuffer.lines.length > MAX_LINES) {
      LogBuffer.lines.shift();
    }
  }

  static recent(): string[] {
    return LogBuffer.lines.slice();
  }

  static clear(): void {
    LogBuffer.lines = [];
  }
}

export class BugReport {
  /** Build the report, write it under files/Logs/, log its header and path, and open the mail to the developer. */
  static async generate(context: common.Context): Promise<string> {
    const info = bundleManager.getBundleInfoForSelfSync(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT);
    const versionName = info.versionName;
    let report = REPORT_BEGIN;
    report += NOTE;
    const lines = LogBuffer.recent();
    if (lines.length === 0) {
      report += NO_LINES + NEWLINE;
    } else {
      for (let i = 0; i < lines.length; i++) {
        report += lines[i] + NEWLINE;
      }
    }
    report += BugReport.deviceSection(context, info);
    report += REPORT_END;

    const dir = `${context.filesDir}/${LOGS_DIR}`;
    const path = `${dir}/${LOG_PREFIX}${BugReport.stamp()}${TXT_SUFFIX}`;
    try {
      if (!fileIo.accessSync(dir)) {
        fileIo.mkdirSync(dir, true);
      }
      const encoded = new util.TextEncoder().encodeInto(report);
      const exact = new Uint8Array(encoded.length);
      exact.set(encoded);
      const file = fileIo.openSync(path,
        fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
      try {
        fileIo.writeSync(file.fd, exact.buffer);
      } finally {
        fileIo.closeSync(file);
      }
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'writing the report failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }

    hilog.info(DOMAIN, TAG, 'Bug report: ---------- BUG REPORT BEGINS ----------');
    hilog.info(DOMAIN, TAG, 'App Version Name: %{public}s', versionName);
    hilog.info(DOMAIN, TAG, 'Bug report written: %{public}s', path);
    Links.open(context as common.UIAbilityContext, Links.BUG_REPORT);
    return report;
  }

  private static deviceSection(context: common.Context, info: bundleManager.BundleInfo): string {
    const screen = display.getDefaultDisplaySync();
    let out = LABEL_VERSION_NAME + info.versionName + NEWLINE;
    out += LABEL_VERSION_CODE + `${info.versionCode}` + NEWLINE;
    out += LABEL_OS_VERSION + deviceInfo.osFullName + NEWLINE;
    out += LABEL_OS_API + `${deviceInfo.sdkApiVersion}` + NEWLINE;
    out += LABEL_DEVICE + deviceInfo.brand + NEWLINE;
    out += LABEL_MODEL + deviceInfo.marketName + OPEN_PAREN + deviceInfo.productModel + CLOSE_PAREN + NEWLINE;
    out += LABEL_MANUFACTURER + deviceInfo.manufacture + NEWLINE;
    out += LABEL_TAGS + deviceInfo.displayVersion + NEWLINE;
    out += LABEL_SCREEN_WIDTH + `${screen.width}` + NEWLINE;
    out += LABEL_SCREEN_HEIGHT + `${screen.height}` + NEWLINE;
    out += LABEL_STORAGE + (fileIo.accessSync(context.filesDir) ? STORAGE_MOUNTED : STORAGE_UNMOUNTED) + NEWLINE;
    out += NEWLINE;
    return out;
  }

  /** yyyy-MM-dd HHmmss, as the original's bug report file name. */
  private static stamp(): string {
    const now = new Date();
    const year = `${now.getFullYear()}`;
    let month = `${now.getMonth() + 1}`;
    if (month.length < 2) {
      month = '0' + month;
    }
    let day = `${now.getDate()}`;
    if (day.length < 2) {
      day = '0' + day;
    }
    let hour = `${now.getHours()}`;
    if (hour.length < 2) {
      hour = '0' + hour;
    }
    let minute = `${now.getMinutes()}`;
    if (minute.length < 2) {
      minute = '0' + minute;
    }
    let second = `${now.getSeconds()}`;
    if (second.length < 2) {
      second = '0' + second;
    }
    return year + '-' + month + '-' + day + ' ' + hour + minute + second;
  }
}
