import 'package:home_widget/home_widget.dart';

/// Where the widgets' data is written and how they are told to redraw
/// (WI-050). [PackageHomeWidgetStore] on the phone; tests use a fake.
abstract interface class HomeWidgetStore {
  /// Writes [values] (each a `String`, `int` or `bool`) under their keys
  /// (`WidgetKeys`).
  Future<void> save(Map<String, Object> values);

  /// Asks every Offbeat widget on the home screen to redraw from the store.
  Future<void> redraw();
}

/// The Android widget providers (`AppWidgetProvider`s in
/// `android/app/src/main/kotlin/.../widgets/`): small (both modes), wide
/// and large (Studio).
abstract final class OffbeatWidgetProviders {
  static const _package = 'com.example.offbeat_music.widgets';
  static const small = '$_package.SmallWidgetProvider';
  static const wide = '$_package.WideWidgetProvider';
  static const large = '$_package.LargeWidgetProvider';
  static const all = [small, wide, large];
}

/// [HomeWidgetStore] over the home_widget package (0.10): its shared
/// preferences on Android, and an update broadcast to each provider.
final class PackageHomeWidgetStore implements HomeWidgetStore {
  const PackageHomeWidgetStore();

  @override
  Future<void> save(Map<String, Object> values) async {
    for (final MapEntry(:key, :value) in values.entries) {
      await HomeWidget.saveWidgetData<Object>(key, value);
    }
  }

  @override
  Future<void> redraw() async {
    for (final provider in OffbeatWidgetProviders.all) {
      await HomeWidget.updateWidget(qualifiedAndroidName: provider);
    }
  }
}
