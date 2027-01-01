/// Whether `apply` makes a change.
enum Hold {
  /// It does.
  none,

  /// Only with `--allow-delete`: data or an index is lost.
  loses,

  /// Never: it takes a decision or a migration by hand.
  never,
}

/// One difference between a server and the spec, as the step that makes the
/// server what the spec says.
abstract class ServerStep {
  /// Creates a [ServerStep].
  const ServerStep({
    this.hold = Hold.none,
    this.reason,
    this.breaksClient = false,
  });

  /// Whether `apply` makes the change.
  final Hold hold;

  /// Why [hold] is what it is, or what to know of the change.
  final String? reason;

  /// Whether a client in use may not survive the change.
  final bool breaksClient;

  /// What the change is of, such as `posts.title`.
  String get place;

  /// What changes on the server.
  String get change;

  /// What differs, said of the server.
  String get drift;

  /// `+` for what appears, `-` for what goes, `~` for what changes.
  String get sign;

  /// The change on one line: `+ posts.title: varchar(255)`.
  @override
  String toString() =>
      '$sign $place: $change${reason == null ? '' : ' ($reason)'}';
}
