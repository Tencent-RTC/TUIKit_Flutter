/// A video conference UI component library built on `atomic_x_core`.
///
/// Provides the `RoomKitManager` API and reusable pre-room views
/// (`LocalPreView`, `ScheduleView`).
library;

export 'src/api/room_kit.dart';
export 'src/pre_room/views/preparation/local_preview.dart' show LocalPreView;
export 'src/pre_room/views/schedule_view/schedule_view.dart' show ScheduleView;
