// The two chart cards of the habit-detail screen: the Score line chart and the History bar chart.
// Both always show a full window of buckets ending today, so a habit with no entries still has axes and labels.
import { AppColors, Radius, Size, Space, Type } from '../../theme/Theme';
import { Habit } from '../../model/Habit';
import { formatNumber, paletteColor } from '../../common/Palette';
import { ChartData, ChartPoint } from './ShowHabitData';
import { ShowHabitInterval } from './ShowHabitCards';

const CHART_HEIGHT: number = Size.row * 3;
const Y_AXIS_WIDTH: number = 40;

/** A chart card's title row: the original's coloured title and its interval picker. */
@ComponentV2
struct ShowHabitChartHeader {
  @Param title: ResourceStr = '';
  @Param color: ResourceColor = AppColors.textSecondary;
  @Param intervalText: ResourceStr = '';
  @Param eid: string = '';
  @Param valueId: string = '';
  @Event onPick: () => void = () => {
  };

  build() {
    Row() {
      Text(this.title)
        .fontSize(Type.subtitle)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.color)
        .layoutWeight(1)
        .maxLines(1)
        .constraintSize({ minHeight: 24 })
      ShowHabitInterval({
        value: this.intervalText,
        eid: this.eid,
        valueId: this.valueId,
        onTap: () => this.onPick()
      })
    }
    .width('100%')
    .padding({ left: Space.l, right: Space.s, top: Space.s, bottom: Space.s })
  }
}

/** The x axis of a chart: 4–5 well-spaced, complete date labels, first at the start and last at the end. */
@ComponentV2
struct ShowHabitXAxis {
  @Param points: ChartPoint[] = [];
  @Param leftInset: number = 0;

  private tickCount(): number {
    const count = this.points.length;
    if (count <= 1) {
      return count;
    }
    return count >= 5 ? 5 : count;
  }

  private ticks(): number[] {
    const count = this.points.length;
    const ticks = this.tickCount();
    const indices: number[] = [];
    for (let tick = 0; tick < ticks; tick++) {
      const index = ticks <= 1 ? 0 : Math.round((tick * (count - 1)) / (ticks - 1));
      if (indices.length === 0 || indices[indices.length - 1] !== index) {
        indices.push(index);
      }
    }
    return indices;
  }

  build() {
    Row() {
      if (this.leftInset > 0) {
        Blank().width(this.leftInset)
      }
      Row() {
        ForEach(this.ticks(), (index: number) => {
          Text(this.points[index].label)
            .fontSize(Type.caption)
            .fontColor(AppColors.textSecondary)
            .maxLines(1)
            .constraintSize({ minHeight: 16 })
        }, (index: number) => `${index}_${this.points[index].label}`)
      }
      .layoutWeight(1)
      .justifyContent(FlexAlign.SpaceBetween)
    }
    .width('100%')
    .padding({ left: Space.l, right: Space.l, top: Space.xs, bottom: Space.m })
  }
}

/**
 * The Score card: the habit's strength over the last twelve buckets of the chosen interval, drawn on a canvas
 * over the original's 100%..20% grid with a bottom and a left axis, so an empty habit still shows a chart frame.
 */
@ComponentV2
export struct ShowHabitScoreChartCard {
  @Param habit: Habit = new Habit();
  @Param data: ChartData = new ChartData();
  @Param intervalText: ResourceStr = '';
  @Event onPick: () => void = () => {
  };
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private context: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private ready: boolean = false;

  private steps(): number[] {
    return [0, 1, 2, 3, 4];
  }

  private pointX(index: number, width: number): number {
    const count = this.data.points.length;
    return count <= 1 ? width / 2 : 4 + (index * (width - 8)) / (count - 1);
  }

  private pointY(value: number, height: number): number {
    return 4 + (height - 8) * (1 - Math.max(0, Math.min(1, value)));
  }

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
    let gridColor = 0;
    let axisColor = 0;
    let lineColor = 0;
    try {
      gridColor = host.resourceManager.getColorSync($r('app.color.ShowHabit_chart_grid').id);
      axisColor = host.resourceManager.getColorSync($r('app.color.ShowHabit_chart_axis').id);
      lineColor = host.resourceManager.getColorSync(paletteColor(this.habit.color).id);
    } catch (err) {
      return;
    }
    this.context.clearRect(0, 0, width, height);
    this.context.lineWidth = 1;
    this.context.strokeStyle = gridColor;
    for (let index = 0; index < 5; index++) {
      const y = (height * index) / 5;
      this.context.beginPath();
      this.context.moveTo(0, y);
      this.context.lineTo(width, y);
      this.context.stroke();
    }
    this.context.strokeStyle = axisColor;
    this.context.beginPath();
    this.context.moveTo(0, height - 0.5);
    this.context.lineTo(width, height - 0.5);
    this.context.stroke();
    this.context.beginPath();
    this.context.moveTo(0.5, 0);
    this.context.lineTo(0.5, height);
    this.context.stroke();
    const points = this.data.points;
    if (points.length === 0) {
      return;
    }
    this.context.lineWidth = 2;
    this.context.lineCap = 'round';
    this.context.strokeStyle = lineColor;
    this.context.beginPath();
    points.forEach((point: ChartPoint, index: number) => {
      const x = this.pointX(index, width);
      const y = this.pointY(point.value, height);
      if (index === 0) {
        this.context.moveTo(x, y);
      } else {
        this.context.lineTo(x, y);
      }
    });
    this.context.stroke();
    this.context.fillStyle = lineColor;
    points.forEach((point: ChartPoint, index: number) => {
      const x = this.pointX(index, width);
      const y = this.pointY(point.value, height);
      this.context.beginPath();
      this.context.arc(x, y, 3, 0, Math.PI * 2);
      this.context.fill();
    });
  }

  @Monitor('data')
  onDataChanged(): void {
    if (this.ready) {
      this.draw();
    }
  }

  build() {
    Column() {
      ShowHabitChartHeader({
        title: $r('app.string.score'),
        color: paletteColor(this.habit.color),
        intervalText: this.intervalText,
        eid: 'spinner',
        valueId: 'spinner_value',
        onPick: () => this.onPick()
      })
      Row() {
        Stack({ alignContent: Alignment.TopStart }) {
          ForEach(this.steps(), (index: number) => {
            Text(`${100 - index * 20}%`)
              .fontSize(Type.caption)
              .fontColor(AppColors.textSecondary)
              .maxLines(1)
              .translate({ y: -8 })
              .position({ x: 0, y: (CHART_HEIGHT * index) / 5 })
          }, (index: number) => `${index}`)
        }
        .width(Y_AXIS_WIDTH)
        .height(CHART_HEIGHT)
        Canvas(this.context)
          .layoutWeight(1)
          .height(CHART_HEIGHT)
          .onReady(() => {
            this.ready = true;
            this.draw();
          })
          .id('score_chart')
      }
      .width('100%')
      .padding({ left: Space.l, right: Space.l })
      ShowHabitXAxis({ points: this.data.points, leftInset: Y_AXIS_WIDTH })
    }
    .width('100%')
    .backgroundColor(AppColors.surface)
    .borderRadius(Radius.m)
    .id('habit_strength_card')
  }
}

/** The History card: the grouped totals of the last twelve buckets as bars, with their values and day labels. */
@ComponentV2
export struct ShowHabitHistoryChartCard {
  @Param habit: Habit = new Habit();
  @Param data: ChartData = new ChartData();
  @Param intervalText: ResourceStr = '';
  @Event onPick: () => void = () => {
  };

  private steps(): number[] {
    return [0, 1, 2, 3, 4];
  }

  private barPercent(point: ChartPoint): string {
    const ratio = this.data.maxValue > 0 ? point.value / this.data.maxValue : 0;
    const percent = Math.max(point.value > 0 ? 3 : 0, Math.round(ratio * 100));
    return `${Math.min(100, percent)}%`;
  }

  build() {
    Column() {
      ShowHabitChartHeader({
        title: $r('app.string.history'),
        color: paletteColor(this.habit.color),
        intervalText: this.intervalText,
        eid: 'boolSpinner',
        valueId: 'boolSpinner_value',
        onPick: () => this.onPick()
      })
      Stack({ alignContent: Alignment.BottomStart }) {
        Column() {
          ForEach(this.steps(), (index: number) => {
            Divider()
              .color(index === 4 ? $r('app.color.ShowHabit_chart_axis') : $r('app.color.ShowHabit_chart_grid'))
              .width('100%')
          }, (index: number) => `${index}`)
        }
        .width('100%')
        .height(CHART_HEIGHT)
        .justifyContent(FlexAlign.SpaceBetween)
        Row() {
          ForEach(this.data.points, (point: ChartPoint) => {
            Column({ space: Space.xs }) {
              Text(formatNumber(point.value))
                .fontSize(Type.caption)
                .fontColor(AppColors.textSecondary)
                .maxLines(1)
                .constraintSize({ minHeight: 16 })
              Stack({ alignContent: Alignment.Bottom }) {
                Column()
                  .width('60%')
                  .height(this.barPercent(point))
                  .backgroundColor(paletteColor(this.habit.color))
                  .borderRadius({ topLeft: Radius.m, topRight: Radius.m })
              }
              .width('100%')
              .layoutWeight(1)
            }
            .layoutWeight(1)
            .height('100%')
            .justifyContent(FlexAlign.End)
          }, (point: ChartPoint) => `${point.label}_${point.value}`)
        }
        .width('100%')
        .height(CHART_HEIGHT)
        .alignItems(VerticalAlign.Bottom)
      }
      .width('100%')
      .height(CHART_HEIGHT)
      .padding({ left: Space.l, right: Space.l })
      .id('history_chart')
      ShowHabitXAxis({ points: this.data.points })
    }
    .width('100%')
    .backgroundColor(AppColors.surface)
    .borderRadius(Radius.m)
    .id('totals_card')
  }
}