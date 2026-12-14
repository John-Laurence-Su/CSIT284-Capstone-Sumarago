import 'package:flutter/widgets.dart';

import 'package:capstone_sumarago/services/session_service.dart';

/// Makes [SessionService] available to the whole widget tree.
class SessionScope extends InheritedNotifier<SessionService> {
  const SessionScope({
    super.key,
    required SessionService session,
    required super.child,
  }) : super(notifier: session);

  static SessionService of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SessionScope>();
    assert(scope != null, 'SessionScope not found in widget tree');
    return scope!.notifier!;
  }
}
