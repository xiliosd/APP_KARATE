import 'package:flutter/widgets.dart';

import '../application/settings_controller.dart';
import '../data/settings/app_settings.dart';

/// Makes the [SettingsController] available to the widget tree; widgets that
/// read it rebuild when the settings change.
class SettingsScope extends InheritedNotifier<SettingsController> {
  const SettingsScope({
    super.key,
    required SettingsController controller,
    required super.child,
  }) : super(notifier: controller);

  static SettingsController controllerOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SettingsScope>();
    assert(scope != null, 'No SettingsScope above this context');
    return scope!.notifier!;
  }

  static AppSettings of(BuildContext context) => controllerOf(context).settings;
}
