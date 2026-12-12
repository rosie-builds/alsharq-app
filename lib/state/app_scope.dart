import 'package:flutter/widgets.dart';

import '../data/repository.dart';
import 'app_state.dart';

/// Provides the repository and the live [AppState] to the widget tree.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({
    super.key,
    required this.repository,
    required AppState state,
    required super.child,
  }) : super(notifier: state);

  final Repository repository;

  static AppState of(BuildContext context) {
    final AppScope? scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope was not found above this widget');
    return scope!.notifier!;
  }

  /// Non-registering read — safe from initState.
  static AppScope _read(BuildContext context) {
    final AppScope? scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope was not found above this widget');
    return scope!;
  }

  static Repository repoOf(BuildContext context) => _read(context).repository;

  /// Non-registering read of the state — safe from initState.
  static AppState read(BuildContext context) => _read(context).notifier!;
}
