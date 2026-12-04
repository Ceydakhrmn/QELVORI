import '../../../core/network/api_exception.dart';

/// What a guest can do without an account: a 7-day trial with notes and folders on the device only.
abstract final class GuestLimits {
  static const days = 7;
  static const notes = 15;
  static const folders = 3;
  static const aiPerDay = 3;
}

/// Something a guest hit a limit on, or cannot use without an account.
enum GuestFeature {
  notes('You have reached the guest limit of ${GuestLimits.notes} notes.'),
  folders('You have reached the guest limit of ${GuestLimits.folders} folders.'),
  ai('You have used your ${GuestLimits.aiPerDay} AI requests for today.'),
  myKnowledge('Asking about your own notes needs an account.'),
  cloudBackup('Cloud sync and backup need an account.'),
  incubator('Letting ideas incubate needs an account: Vori works on them on the server.'),
  expired(
    'Your ${GuestLimits.days}-day guest period has ended. Your notes are safe and you can still read them; '
    'create a free account to keep writing.',
  );

  const GuestFeature(this.reason);

  /// One sentence on why the upgrade prompt opened.
  final String reason;
}

/// Thrown when a guest reaches a limit or a feature that needs an account. The upgrade prompt shows it;
/// as an [ApiException] it also reads well wherever errors are shown as text.
class GuestLimitException extends ApiException {
  GuestLimitException(this.feature) : super(feature.reason);

  final GuestFeature feature;
}
