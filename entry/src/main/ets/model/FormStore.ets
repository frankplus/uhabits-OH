// The data layer's contract, from the AppSpec: The home-screen card layer: which habit each card shows, the payload
// that crosses to the card, and the updates pushed to every bound form. Bindings live in files/forms.json, next to
// the app's other data.
// A screen calls FormStore.getInstance().<method>(...). The entry ability awaits init() before the first page shows.
// A method whose storage fails logs the error and rejects (throws); it never resolves as if it had worked, because
// the screens show the spec's error states from the rejection.
import { common } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Entry } from './Entry';
import { Habit } from './Habit';
import { HabitStore } from './HabitStore';
import { Settings } from './Settings';
import { SettingsStore } from './SettingsStore';
import { StoreEvents } from './StoreEvents';
import { WidgetCard, WidgetCardData } from './WidgetCard';
import { todayWithDelay } from '../common/DateUtils';
import { FormBridge } from '../forms/FormBridge';
import { buildPayload, cardKind, defaultDimension, isKnownCard } from '../forms/FormPayload';

const TAG = 'FormStore';
const FILE_NAME = 'forms.json';
const DEFAULT_PREFIX = 'default:';

/** The shape of files/forms.json, so the bindings read back with the same plain field names. */
interface FormsFile {
  cards: WidgetCard[];
}

export class FormStore {
  private static instance: FormStore | null = null;
  private context: common.Context | null = null;
  private cards: WidgetCard[] = [];
  private habits: Habit[] = [];
  private entriesByHabit: Map<number, Entry[]> = new Map<number, Entry[]>();
  private settings: Settings = new Settings();
  private lastPayload: string = '{}';
  private updatePending: boolean = false;
  private loaded: boolean = false;

  static getInstance(): FormStore {
    if (FormStore.instance === null) {
      FormStore.instance = new FormStore();
    }
    return FormStore.instance;
  }

  /** Opens what the store keeps (files/forms.json) and loads it. Awaited once by the entry ability; a second call does nothing. */
  async init(context: common.Context): Promise<void> {
    if (this.loaded) {
      return;
    }
    this.context = context;
    try {
      this.readCards();
      await this.refreshSnapshot();
      // The data layer pings once per mutation; the cards repaint on the next turn, one pass for several changes.
      StoreEvents.subscribe(() => {
        this.scheduleUpdate();
      });
      this.loaded = true;
    } catch (err) {
      hilog.error(0x0001, TAG, 'init failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  /** One updateAll pass for the mutations that arrived together; a pass already waiting absorbs the rest. */
  private scheduleUpdate(): void {
    if (this.updatePending) {
      return;
    }
    this.updatePending = true;
    Promise.resolve().then(() => {
      this.updatePending = false;
      return this.updateAll();
    }).catch((err: Error) => {
      hilog.error(0x0001, TAG, 'scheduled update failed: %{public}s', JSON.stringify(err));
    });
  }

  /** Whether init has opened the store in this process (the form ability's onAddForm asks before its sync bind). */
  isReady(): boolean {
    return this.loaded;
  }

  private filePath(): string {
    if (this.context === null) {
      throw new Error('FormStore.init must complete before use');
    }
    return `${this.context.filesDir}/${FILE_NAME}`;
  }

  /** Read the bindings from files/forms.json; a missing or unreadable file leaves an empty list. */
  private readCards(): void {
    this.cards = [];
    if (this.context === null) {
      return;
    }
    try {
      const path = this.filePath();
      if (!fileIo.accessSync(path)) {
        return;
      }
      const raw = fileIo.readTextSync(path);
      if (raw.length === 0) {
        return;
      }
      const parsed = JSON.parse(raw) as FormsFile;
      const items = parsed.cards;
      if (!Array.isArray(items)) {
        return;
      }
      const out: WidgetCard[] = [];
      for (let index = 0; index < items.length; index++) {
        out.push(WidgetCard.fromJSON(items[index] as WidgetCardData));
      }
      this.cards = out;
    } catch (err) {
      hilog.warn(0x0001, TAG, 'read forms failed: %{public}s', JSON.stringify(err));
      this.cards = [];
    }
  }

  private writeCards(): void {
    const path = this.filePath();
    const file: FormsFile = { cards: this.cards };
    try {
      const handle = fileIo.openSync(path,
        fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
      fileIo.writeSync(handle.fd, JSON.stringify(file));
      fileIo.closeSync(handle);
    } catch (err) {
      hilog.error(0x0001, TAG, 'write forms failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }

  private upsert(binding: WidgetCard): void {
    const index = this.cards.findIndex((card: WidgetCard) => card.formId === binding.formId);
    if (index >= 0) {
      this.cards[index] = binding;
    } else {
      this.cards.push(binding);
    }
  }

  /** The habits, their entries and the settings a form's first paint is built from, kept in memory for the synchronous onAddForm. */
  private async refreshSnapshot(): Promise<void> {
    const habits = await HabitStore.getInstance().listHabits();
    const entries = new Map<number, Entry[]>();
    for (let index = 0; index < habits.length; index++) {
      entries.set(habits[index].id, await HabitStore.getInstance().listEntries(habits[index].id));
    }
    this.habits = habits;
    this.entriesByHabit = entries;
    this.settings = await SettingsStore.getInstance().get();
  }

  private async currentSettings(): Promise<Settings> {
    try {
      return await SettingsStore.getInstance().get();
    } catch (err) {
      hilog.warn(0x0001, TAG, 'settings read failed, using defaults: %{public}s', JSON.stringify(err));
      return new Settings();
    }
  }

  /** The habit a card's `default:<card>` binding names, when it still exists, otherwise the first active habit of the card's kind. */
  private defaultHabitOf(card: string, habits: Habit[]): number {
    if (!isKnownCard(card)) {
      return 0;
    }
    const binding = this.cards.find((item: WidgetCard) => item.formId === `${DEFAULT_PREFIX}${card}`);
    if (binding !== undefined) {
      const stored = habits.find((habit: Habit) => habit.id === binding.habitId);
      if (stored !== undefined) {
        return stored.id;
      }
    }
    const kind = cardKind(card);
    for (let index = 0; index < habits.length; index++) {
      const habit = habits[index];
      if (habit.archived) {
        continue;
      }
      if (kind === 0 && habit.type !== 0) {
        continue;
      }
      if (kind === 1 && habit.type !== 1) {
        continue;
      }
      return habit.id;
    }
    return 0;
  }

  /** Read files/forms.json and return every binding in insertion order; a missing or unreadable file is an empty list, never a rejection. */
  async list(): Promise<WidgetCard[]> {
    this.readCards();
    return this.cards.slice();
  }

  /** Insert or replace the binding for the synthetic formId default:<card> with the card's default dimension, rewrite files/forms.json, log `FormStore bind card=<card> form=default:<card> habit=<id>`, and push the new payload to every bound form of that card. Reject only when the habit does not exist. */
  async bind(card: string, habitId: number): Promise<void> {
    try {
      await HabitStore.getInstance().getHabit(habitId);
    } catch (err) {
      hilog.error(0x0001, TAG, 'bind card=%{public}s habit=%{public}d failed: %{public}s', card, habitId, JSON.stringify(err));
      throw err as Error;
    }
    try {
      this.readCards();
      const binding = new WidgetCard();
      binding.formId = `${DEFAULT_PREFIX}${card}`;
      binding.card = card;
      binding.habitId = habitId;
      binding.dimension = defaultDimension(card);
      this.upsert(binding);
      this.writeCards();
      hilog.info(0x0000, TAG, 'FormStore bind card=%{public}s form=%{public}s habit=%{public}d',
        card, binding.formId, habitId);
      await this.pushCard(card);
    } catch (err) {
      hilog.error(0x0001, TAG, 'bind card=%{public}s failed: %{public}s', card, JSON.stringify(err));
      throw err as Error;
    }
  }

  /** Push the payload of every bound form of one card. */
  private async pushCard(card: string): Promise<void> {
    const settings = await this.currentSettings();
    const bindings = this.cards.slice();
    for (let index = 0; index < bindings.length; index++) {
      const binding = bindings[index];
      if (binding.card !== card) {
        continue;
      }
      const json = await this.payloadFor(card, binding.habitId);
      FormBridge.push(binding, json, settings.widgetOpacity);
    }
  }

  /** Drop the binding for default:<card> and for every formId of that card, rewrite files/forms.json and log `FormStore unbind form=<formId>` for each one dropped. */
  async unbind(card: string): Promise<void> {
    try {
      this.readCards();
      const dropped = this.cards.filter((item: WidgetCard) => item.card === card);
      this.cards = this.cards.filter((item: WidgetCard) => item.card !== card);
      this.writeCards();
      for (let index = 0; index < dropped.length; index++) {
        hilog.info(0x0000, TAG, 'FormStore unbind form=%{public}s', dropped[index].formId);
      }
    } catch (err) {
      hilog.error(0x0001, TAG, 'unbind card=%{public}s failed: %{public}s', card, JSON.stringify(err));
      throw err as Error;
    }
  }

  /** The habit id a new form of that card binds to: the stored default:<card> binding when its habit still exists, otherwise the first active habit of the kind the card needs, otherwise 0. Never rejects. */
  async defaultHabit(card: string): Promise<number> {
    try {
      const habits = await HabitStore.getInstance().listHabits();
      this.readCards();
      return this.defaultHabitOf(card, habits);
    } catch (err) {
      hilog.warn(0x0001, TAG, 'defaultHabit card=%{public}s failed: %{public}s', card, JSON.stringify(err));
      return 0;
    }
  }

  /** Build the card's flat record from the habit, its computed entries and Settings and return it as JSON text; an unknown card or habit is '{}'. */
  async payloadFor(card: string, habitId: number): Promise<string> {
    if (!isKnownCard(card) || habitId <= 0) {
      return '{}';
    }
    try {
      const habit = await HabitStore.getInstance().getHabit(habitId);
      const entries = await HabitStore.getInstance().listEntries(habitId);
      const settings = await SettingsStore.getInstance().get();
      const day = todayWithDelay(settings.midnightDelayHours);
      return buildPayload(card, habit, entries, settings, day);
    } catch (err) {
      hilog.warn(0x0001, TAG, 'payloadFor card=%{public}s habit=%{public}d failed: %{public}s',
        card, habitId, JSON.stringify(err));
      return '{}';
    }
  }

  /** For every binding: build its payload, push it to the form and log it; also log the opacity once. Resolves with how many forms were updated. */
  async updateAll(): Promise<number> {
    this.readCards();
    const settings = await this.currentSettings();
    let count = 0;
    const bindings = this.cards.slice();
    for (let index = 0; index < bindings.length; index++) {
      const binding = bindings[index];
      const json = await this.payloadFor(binding.card, binding.habitId);
      if (FormBridge.push(binding, json, settings.widgetOpacity)) {
        count++;
      }
    }
    hilog.info(0x0000, TAG, 'FormBridge opacity=%{public}d cards=%{public}d', settings.widgetOpacity, count);
    return count;
  }

  /**
   * Bind a real home-screen form: resolve its habit through defaultHabit, insert or replace the binding, rewrite
   * files/forms.json, log `FormStore bind card=<card> form=<formId> habit=<id>` and resolve with the payload JSON.
   * The synchronous body lets the form ability's onAddForm return the first record without awaiting.
   */
  async bindForm(formId: string, card: string, dimension: string): Promise<string> {
    const payload = this.bindFormSync(formId, card, dimension);
    this.lastPayload = payload;
    return payload;
  }

  private bindFormSync(formId: string, card: string, dimension: string): string {
    if (!isKnownCard(card) || formId.length === 0) {
      hilog.warn(0x0001, TAG, 'bindForm ignored card=%{public}s form=%{public}s', card, formId);
      return '{}';
    }
    this.readCards();
    const habitId = this.defaultHabitOf(card, this.habits);
    const binding = new WidgetCard();
    binding.formId = formId;
    binding.card = card;
    binding.habitId = habitId;
    binding.dimension = dimension.length > 0 ? dimension : defaultDimension(card);
    this.upsert(binding);
    this.writeCards();
    hilog.info(0x0000, TAG, 'FormStore bind card=%{public}s form=%{public}s habit=%{public}d',
      card, formId, habitId);
    return this.buildPayloadSync(card, habitId);
  }

  /** The payload the last bindForm call built, read synchronously by the form ability's onAddForm. */
  lastBoundPayload(): string {
    return this.lastPayload;
  }

  private buildPayloadSync(card: string, habitId: number): string {
    if (!isKnownCard(card) || habitId <= 0) {
      return '{}';
    }
    const habit = this.habits.find((item: Habit) => item.id === habitId);
    if (habit === undefined) {
      return '{}';
    }
    const entries = this.entriesByHabit.get(habitId) ?? [];
    const day = todayWithDelay(this.settings.midnightDelayHours);
    return buildPayload(card, habit, entries, this.settings, day);
  }

  /** Drop a real form's binding, rewrite files/forms.json and log `FormStore unbind form=<formId>`. */
  async removeForm(formId: string): Promise<void> {
    try {
      this.readCards();
      this.cards = this.cards.filter((item: WidgetCard) => item.formId !== formId);
      this.writeCards();
      hilog.info(0x0000, TAG, 'FormStore unbind form=%{public}s', formId);
    } catch (err) {
      hilog.error(0x0001, TAG, 'removeForm form=%{public}s failed: %{public}s', formId, JSON.stringify(err));
      throw err as Error;
    }
  }

  /** The payload of the binding's card and habit, or '{}' when no such form is bound. */
  async payloadForForm(formId: string): Promise<string> {
    this.readCards();
    const binding = this.cards.find((item: WidgetCard) => item.formId === formId);
    if (binding === undefined) {
      return '{}';
    }
    return await this.payloadFor(binding.card, binding.habitId);
  }
}
