// The overlays the habit-detail screen opens: the app-bar overflow menu with its Delete action, and the
// confirmation that precedes the deletion. Kept out of the page so the page stays readable; the page owns the
// state and the action.
import { Space } from '../../theme/Theme';
import { BottomSheet, ConfirmDialog, ListRow } from '../../kit/Kit';

@ComponentV2
export struct ShowHabitOverlays {
  @Param menuShown: boolean = false;
  @Param deleteShown: boolean = false;
  @Param developer: boolean = false;
  @Event onCloseMenu: () => void = () => {};
  @Event onExport: () => void = () => {};
  @Event onRandomize: () => void = () => {};
  @Event onOpenDelete: () => void = () => {};
  @Event onConfirmDelete: () => void = () => {};
  @Event onCancelDelete: () => void = () => {};

  @Builder
  menuContent() {
    Column({ space: Space.s }) {
      ListRow({
        title: $r('app.string.export'),
        eid: 'export_habit',
        onTap: () => {
          this.onExport();
        }
      })
      if (this.developer) {
        ListRow({
          title: $r('app.string.randomize'),
          eid: 'menu_randomize',
          onTap: () => {
            this.onRandomize();
          }
        })
      }
      ListRow({
        title: $r('app.string.delete'),
        eid: 'menu_delete_habit',
        onTap: () => {
          this.onOpenDelete();
        }
      })
    }
    .width('100%')
  }

  build() {
    Column() {
      BottomSheet({
        shown: this.menuShown,
        eid: 'habit_detail_menu_sheet',
        onClose: () => this.onCloseMenu(),
        content: () => {
          this.menuContent();
        }
      })
      ConfirmDialog({
        shown: this.deleteShown,
        title: $r('app.string.delete_habit_title'),
        message: $r('app.string.delete_habit_message'),
        confirmLabel: $r('app.string.delete'),
        destructive: true,
        onConfirm: () => this.onConfirmDelete(),
        onCancel: () => this.onCancelDelete()
      })
    }
    .width(0)
    .height(0)
  }
}
