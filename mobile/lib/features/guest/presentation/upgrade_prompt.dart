import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/guest_limits.dart';

/// Asks the app to show the upgrade prompt for a feature. The host at the root of the app listens and
/// opens the sheet, so any part of the app can ask, including the guest's local repositories.
class UpgradePrompt extends Notifier<({GuestFeature feature, int serial})?> {
  int _serial = 0;

  @override
  ({GuestFeature feature, int serial})? build() => null;

  void show(GuestFeature feature) => state = (feature: feature, serial: ++_serial);
}

final upgradePromptProvider = NotifierProvider<UpgradePrompt, ({GuestFeature feature, int serial})?>(UpgradePrompt.new);
