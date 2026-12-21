import 'package:flutter/widgets.dart';

/// Internal contract implemented by both beauty tiers.
///
/// [BeautyPanelController] only talks to this interface, so callers never need
/// to know whether the base or the advanced plugin panel is in use.
abstract class BeautyBackend {
  /// Restores parameters for the current account and applies them.
  Future<bool> activate();

  /// Locks the backend against further edits.
  void deactivate();

  /// Builds the panel body shown inside the bottom sheet.
  Widget buildPanel(BuildContext context);

  /// Flushes any pending parameter snapshot.
  void persist();

  void dispose();
}
