/// Generic result of an admin action. Views use this to decide which
/// Toast to show — ViewModels never touch the UI.
class ActionOutcome {
  const ActionOutcome({this.success = false, this.error});

  final bool success;
  final String? error;

  bool get ok => success && error == null;
}