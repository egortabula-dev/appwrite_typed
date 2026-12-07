import 'package:equatable/equatable.dart';

enum AppTheme { light, dark, system }

class User extends Equatable {
  const User({
    required this.id,
    required this.email,
    required this.name,
    this.isPremium = false,
    this.theme = AppTheme.system,
    this.onboarded = false,
  });

  final String id;
  final String email;
  final String name;

  /// Whether the account has the `premium` label.
  final bool isPremium;
  final AppTheme theme;
  final bool onboarded;

  @override
  List<Object?> get props => [id, email, name, isPremium, theme, onboarded];
}
