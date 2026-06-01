import 'package:flutter/foundation.dart';

/// Global notifier — increment to trigger a refresh on all listening screens.
final refreshNotifier = ValueNotifier<int>(0);

void triggerRefresh() {
  refreshNotifier.value++;
}
