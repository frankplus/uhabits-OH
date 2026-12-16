// Screen "WidgetPicker": the habit a home-screen card shows. Pick one of the six cards Loop offers, then the
// habit it displays; boolean cards offer yes/no habits only and numerical cards measurable habits only, each
// saying so when it has none, as the original's three picker dialogs do. The choice is stored for that card
// through FormStore and every card of that kind repaints; the same screen is what the launcher opens when a
// card is added if it honours formConfigAbility. Keep the root id 'page_WidgetPicker'.
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppColors, Radius, Space } from '../theme/Theme';
import { AppBar, ChoiceRow, EmptyState, Icons, ListRow, SectionHeader } from '../kit/Kit';
import { Habit } from '../model/Habit';
import { HabitStore } from '../model/HabitStore';
import { FormStore } from '../model/FormStore';

const TAG = 'WidgetPicker';
const CARDS: string[] = ['checkmark', 'score', 'streaks', 'history', 'frequency', 'target'];
/** 0 either kind, 1 yes/no only, 2 measurable only. */
const KIND_ANY = 0;
const KIND_BOOLEAN = 1;
const KIND_NUMERICAL = 2;

@ComponentV2
export struct WidgetPickerPage {
  @Consumer('pathStack') pathStack: NavPathStack = new NavPathStack();
  @Local card: string = 'checkmark';
  @Local habits: Habit[] = [];
  @Local emptyMessage: ResourceStr = '';
  @Local emptyHint: ResourceStr = '';
  private store: HabitStore = HabitStore.getInstance();

  private kindOf(card: string): number {
    if (card === 'checkmark' || card === 'streaks') {
      return KIND_BOOLEAN;
    }
    if (card === 'target') {
      return KIND_NUMERICAL;
    }
    return KIND_ANY;
  }

  private cardLabel(card: string): Resource {
    switch (card) {
      case 'score': return $r('app.string.form_score_name');
      case 'streaks': return $r('app.string.form_streaks_name');
      case 'history': return $r('app.string.form_history_name');
      case 'frequency': return $r('app.string.form_frequency_name');
      case 'target': return $r('app.string.form_target_name');
      default: return $r('app.string.form_checkmark_name');
    }
  }

  private async reload(): Promise<void> {
    try {
      const all = await this.store.listHabits();
      const kind = this.kindOf(this.card);
      const active = all.filter((habit: Habit) => {
        if (habit.archived) {
          return false;
        }
        if (kind === KIND_BOOLEAN) {
          return habit.type === 0;
        }
        if (kind === KIND_NUMERICAL) {
          return habit.type === 1;
        }
        return true;
      });
      this.habits = active;
      if (active.length === 0) {
        this.emptyMessage = kind === KIND_BOOLEAN
          ? $r('app.string.no_boolean_habits')
          : (kind === KIND_NUMERICAL ? $r('app.string.no_numerical_habits') : $r('app.string.no_habits'));
        this.emptyHint = kind === KIND_BOOLEAN
          ? $r('app.string.widget_need_boolean')
          : (kind === KIND_NUMERICAL ? $r('app.string.widget_need_numerical') : $r('app.string.widget_need_any'));
      } else {
        this.emptyMessage = '';
        this.emptyHint = '';
      }
    } catch (err) {
      hilog.error(0x0001, TAG, 'load failed: %{public}s', JSON.stringify(err));
      this.habits = [];
      this.emptyMessage = $r('app.string.could_not_load');
    }
  }

  private async pick(habit: Habit): Promise<void> {
    try {
      await FormStore.getInstance().bind(this.card, habit.id);
      this.pathStack.pop();
    } catch (err) {
      hilog.error(0x0001, TAG, 'bind failed: %{public}s', JSON.stringify(err));
      this.emptyMessage = $r('app.string.could_not_save');
    }
  }

  private pickCard(card: string): void {
    this.card = card;
    this.reload();
  }

  @Builder
  cardChooser() {
    Column() {
      ForEach(CARDS, (card: string) => {
        ChoiceRow({
          title: this.cardLabel(card),
          selected: this.card === card,
          eid: `widget_card_${card}`,
          onTap: () => { this.pickCard(card); }
        })
      })
    }
    .width('100%')
    .backgroundColor(AppColors.surface)
    .borderRadius(Radius.l)
    .clip(true)
  }

  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.BottomEnd }) {
        Column() {
          AppBar({
            title: $r('app.string.widget_picker_title'),
            titleId: 'widget_picker_title',
            onBack: () => { this.pathStack.pop(); }
          })
          Scroll() {
            Column({ space: Space.l }) {
              SectionHeader({ title: $r('app.string.widget_picker_card') })
              this.cardChooser()
              SectionHeader({ title: $r('app.string.widget_picker_habit') })
              if (this.habits.length === 0) {
                EmptyState({
                  symbol: Icons.checklist,
                  title: this.emptyMessage,
                  message: this.emptyHint,
                  eid: 'widget_picker_empty'
                })
              } else {
                Column() {
                  ForEach(this.habits, (habit: Habit, index: number) => {
                    ListRow({
                      title: habit.name,
                      eid: `widget_habit_row_${index}`,
                      titleId: `widget_habit_${index}`,
                      onTap: () => { this.pick(habit); }
                    })
                  })
                }
                .width('100%')
                .backgroundColor(AppColors.surface)
                .borderRadius(Radius.l)
                .clip(true)
              }
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .padding(Space.l)
          }
          .width('100%')
          .layoutWeight(1)
          .align(Alignment.Top)
          .scrollBar(BarState.Auto)
          .id('widget_picker')
        }
        .width('100%')
        .height('100%')
      }
      .width('100%')
      .height('100%')
      .backgroundColor(AppColors.background)
    }
    .hideTitleBar(true)
    .id('page_WidgetPicker')
    .onReady((ctx: NavDestinationContext) => {
      const param = ctx.pathInfo.param as string;
      if (param !== undefined && param !== null && CARDS.includes(param)) {
        this.card = param;
      }
      this.reload();
    })
  }
}
