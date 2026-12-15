// The upper cards of the habit-detail screen: the subtitle strip, the notes, the overview and the target.
import { AppColors, Radius, Size, Space, Type } from '../../theme/Theme';
import { Icons } from '../../kit/Kit';
import { Habit } from '../../model/Habit';
import { formatNumber, frequencyText, paletteColor } from '../../common/Palette';
import { OverviewData, TargetRow } from './ShowHabitData';

/** A card's title, in the habit's colour the way the original draws every card header. */
@ComponentV2
export struct ShowHabitCardHeader {
  @Param title: ResourceStr = '';
  @Param color: ResourceColor = AppColors.textSecondary;

  build() {
    Text(this.title)
      .fontSize(Type.subtitle)
      .fontWeight(FontWeight.Medium)
      .fontColor(this.color)
      .width('100%')
      .maxLines(1)
      .constraintSize({ minHeight: 24 })
      .padding({ left: Space.l, right: Space.l, top: Space.l, bottom: Space.s })
  }
}

/** One figure of the overview: a value over its label. */
@ComponentV2
export struct ShowHabitFigure {
  @Param value: ResourceStr = '';
  @Param label: ResourceStr = '';
  @Param valueId: string = '';
  @Param color: ResourceColor = AppColors.textPrimary;

  build() {
    Column({ space: Space.xs }) {
      Text(this.value)
        .id(this.valueId)
        .fontSize(Type.subtitle)
        .fontColor(this.color)
        .width('100%')
        .textAlign(TextAlign.Center)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .constraintSize({ minHeight: 24 })
      Text(this.label)
        .fontSize(Type.secondary)
        .fontColor(AppColors.textSecondary)
        .maxLines(1)
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Center)
  }
}

/** The current interval of a chart, and the control that opens the original's picker. */
@ComponentV2
export struct ShowHabitInterval {
  @Param value: ResourceStr = '';
  @Param eid: string = '';
  @Param valueId: string = '';
  @Event onTap: () => void = () => {
  };

  build() {
    Button({ type: ButtonType.Normal }) {
      Row({ space: Space.xs }) {
        Text(this.value)
          .id(this.valueId)
          .fontSize(Type.body)
          .fontColor(AppColors.textSecondary)
          .maxLines(1)
          .constraintSize({ minHeight: 24 })
        SymbolGlyph(Icons.chevronDown)
          .fontSize(Size.icon - 8)
          .fontColor([AppColors.iconSecondary])
      }
    }
    .id(this.eid)
    .height(Size.tap)
    .padding({ left: Space.s, right: Space.s })
    .backgroundColor(Color.Transparent)
    .onClick(() => {
      this.onTap();
    })
  }
}

/** The ring in the overview: a grey track and the habit's coloured arc, drawn natively. */
@ComponentV2
export struct ShowHabitScoreRing {
  @Param value: number = 0;
  @Param colorIndex: number = 0;
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private context: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private ready: boolean = false;

  private draw(): void {
    const host = this.getUIContext().getHostContext();
    if (host === undefined) {
      return;
    }
    const width = this.context.width;
    const height = this.context.height;
    if (width <= 0 || height <= 0) {
      return;
    }
    const centerX = width / 2;
    const centerY = height / 2;
    const radius = Math.min(width, height) / 2 - 4;
    let trackColor = 0;
    let arcColor = 0;
    try {
      trackColor = host.resourceManager.getColorSync($r('app.color.ShowHabit_ring_track').id);
      arcColor = host.resourceManager.getColorSync(paletteColor(this.colorIndex).id);
    } catch (err) {
      return;
    }
    this.context.clearRect(0, 0, width, height);
    this.context.lineWidth = 4;
    this.context.lineCap = 'round';
    this.context.strokeStyle = trackColor;
    this.context.beginPath();
    this.context.arc(centerX, centerY, radius, 0, Math.PI * 2);
    this.context.stroke();
    const fraction = Math.max(0, Math.min(1, this.value / 100));
    if (fraction > 0) {
      this.context.strokeStyle = arcColor;
      this.context.beginPath();
      this.context.arc(centerX, centerY, radius, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * fraction);
      this.context.stroke();
    }
  }

  @Monitor('value', 'colorIndex')
  onChanged(): void {
    if (this.ready) {
      this.draw();
    }
  }

  build() {
    Canvas(this.context)
      .width(Size.tap)
      .height(Size.tap)
      .onReady(() => {
        this.ready = true;
        this.draw();
      })
  }
}

/** What sits under the bar: the habit's question, its target, how often it is due and its reminder. */
@ComponentV2
export struct ShowHabitSubtitle {
  @Param habit: Habit = new Habit();

  private reminderText(): ResourceStr {
    if (this.habit.reminderHour < 0 || this.habit.reminderMinute < 0) {
      return $r('app.string.reminder_off');
    }
    const hour = this.habit.reminderHour < 10 ? `0${this.habit.reminderHour}` : `${this.habit.reminderHour}`;
    const minute = this.habit.reminderMinute < 10 ? `0${this.habit.reminderMinute}` : `${this.habit.reminderMinute}`;
    return `${hour}:${minute}`;
  }

  private targetText(): string {
    return `${formatNumber(this.habit.targetValue)} ${this.habit.unit}`;
  }

  build() {
    Column({ space: Space.xs }) {
      if (this.habit.question.length > 0) {
        Text(this.habit.question)
          .fontSize(Type.body)
          .fontColor(paletteColor(this.habit.color))
          .width('100%')
          .textAlign(TextAlign.Center)
          .constraintSize({ minHeight: 24 })
      }
      Row({ space: Space.s }) {
        if (this.habit.type === 1) {
          SymbolGlyph(Icons.flag)
            .fontSize(Size.icon - 4)
            .fontColor([AppColors.iconSecondary])
          Text(this.targetText())
            .id('target_value')
            .fontSize(Type.secondary)
            .fontColor(AppColors.textSecondary)
            .maxLines(1)
            .constraintSize({ minHeight: 24 })
        }
        SymbolGlyph(Icons.calendar)
          .fontSize(Size.icon - 4)
          .fontColor([AppColors.iconSecondary])
        Text(frequencyText(this.habit.freqNum, this.habit.freqDen))
          .id('frequency_value')
          .fontSize(Type.secondary)
          .fontColor(AppColors.textSecondary)
          .maxLines(1)
          .constraintSize({ minHeight: 24 })
        SymbolGlyph(Icons.alarm)
          .fontSize(Size.icon - 4)
          .fontColor([AppColors.iconSecondary])
        Text(this.reminderText())
          .id('reminder_value')
          .fontSize(Type.secondary)
          .fontColor(AppColors.textSecondary)
          .maxLines(1)
          .constraintSize({ minHeight: 24 })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ left: Space.l, right: Space.l, top: Space.m, bottom: Space.m })
    .backgroundColor(AppColors.field)
  }
}

/** The habit's notes, or a hint when it has none (the hint carries no id of its own). */
@ComponentV2
export struct ShowHabitNotesCard {
  @Param description: string = '';

  build() {
    Column() {
      if (this.description.length > 0) {
        Text(this.description)
          .id('notes_value')
          .fontSize(Type.body)
          .fontColor(AppColors.textPrimary)
          .width('100%')
          .constraintSize({ minHeight: 24 })
          .padding({ left: Space.l, right: Space.l, top: Space.l, bottom: Space.l })
      } else {
        Text($r('app.string.showhabit_no_notes'))
          .fontSize(Type.body)
          .fontColor(AppColors.textSecondary)
          .width('100%')
          .constraintSize({ minHeight: 24 })
          .padding({ left: Space.l, right: Space.l, top: Space.l, bottom: Space.l })
      }
    }
    .width('100%')
    .backgroundColor(AppColors.surface)
    .borderRadius(Radius.m)
    .id('notes_card')
  }
}

/** Today's strength in the ring, then Score, Month, Year and Total in one row, as the original lays them out. */
@ComponentV2
export struct ShowHabitOverviewCard {
  @Param habit: Habit = new Habit();
  @Param data: OverviewData = new OverviewData();

  build() {
    Column() {
      ShowHabitCardHeader({ title: $r('app.string.overview'), color: paletteColor(this.habit.color) })
      Row() {
        ShowHabitScoreRing({ value: this.data.ringValue, colorIndex: this.habit.color })
        ShowHabitFigure({
          value: this.data.scoreText,
          label: $r('app.string.score'),
          valueId: 'score_today',
          color: paletteColor(this.habit.color)
        })
        ShowHabitFigure({
          value: this.data.monthText,
          label: $r('app.string.month'),
          color: paletteColor(this.habit.color)
        })
        ShowHabitFigure({
          value: this.data.yearText,
          label: $r('app.string.year'),
          color: paletteColor(this.habit.color)
        })
        ShowHabitFigure({
          value: this.data.totalText,
          label: $r('app.string.total'),
          color: paletteColor(this.habit.color)
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      .padding({ left: Space.l, right: Space.l, bottom: Space.l })
    }
    .width('100%')
    .backgroundColor(AppColors.surface)
    .borderRadius(Radius.m)
    .id('overview_card')
  }
}

/** A measurable habit's progress towards its target, as the original's bars: label, track, value. */
@ComponentV2
export struct ShowHabitTargetCard {
  @Param habit: Habit = new Habit();
  @Param rows: TargetRow[] = [];

  build() {
    Column() {
      ShowHabitCardHeader({ title: $r('app.string.target'), color: paletteColor(this.habit.color) })
      Text(this.habit.targetType === 1 ? $r('app.string.target_type_at_most') : $r('app.string.target_type_at_least'))
        .id('target_type_value')
        .fontSize(Type.secondary)
        .fontColor(AppColors.textSecondary)
        .padding({ left: Space.l, right: Space.l, bottom: Space.xs })
      ForEach(this.rows, (row: TargetRow) => {
        Row({ space: Space.s }) {
          Text(row.label)
            .fontSize(Type.secondary)
            .fontColor(AppColors.textSecondary)
            .width(64)
            .textAlign(TextAlign.End)
            .maxLines(1)
            .constraintSize({ minHeight: 20 })
          Stack({ alignContent: Alignment.Start }) {
            Row()
              .width('100%')
              .height(20)
              .backgroundColor(AppColors.field)
              .borderRadius(Radius.m)
            Row()
              .width(`${Math.round(row.ratio * 100)}%`)
              .height(20)
              .backgroundColor(paletteColor(this.habit.color))
              .borderRadius(Radius.m)
          }
          .layoutWeight(1)
          .height(20)
          Text(row.value)
            .fontSize(Type.caption)
            .fontColor(AppColors.textSecondary)
            .width(72)
            .textAlign(TextAlign.End)
            .maxLines(1)
            .constraintSize({ minHeight: 20 })
        }
        .width('100%')
        .padding({ left: Space.l, right: Space.l, top: Space.xs, bottom: Space.xs })
      }, (row: TargetRow) => `${row.label}_${row.value}`)
    }
    .width('100%')
    .backgroundColor(AppColors.surface)
    .borderRadius(Radius.m)
    .padding({ bottom: Space.s })
    .id('target_card')
  }
}