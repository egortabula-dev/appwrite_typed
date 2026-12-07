import 'package:auth_repository/auth_repository.dart';
import 'package:cabinet_app/app/bloc/app_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.select<AppBloc, User?>((bloc) => bloc.state.user);
    if (user == null) return const SizedBox.shrink();
    return Scaffold(
      appBar: AppBar(
        title: Text(user.name.isEmpty ? user.email : user.name),
        actions: [
          if (user.isPremium) const Chip(label: Text('Premium')),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () =>
                context.read<AppBloc>().add(const AppSignOutRequested()),
          ),
        ],
      ),
      body: Center(
        child: SegmentedButton<AppTheme>(
          segments: const [
            ButtonSegment(value: AppTheme.light, label: Text('Light')),
            ButtonSegment(value: AppTheme.dark, label: Text('Dark')),
            ButtonSegment(value: AppTheme.system, label: Text('System')),
          ],
          selected: {user.theme},
          onSelectionChanged: (selection) =>
              context.read<AppBloc>().add(AppThemeChanged(selection.single)),
        ),
      ),
    );
  }
}

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: FilledButton(
          onPressed: () =>
              context.read<AuthRepository>().completeOnboarding().ignore(),
          child: const Text('Get started'),
        ),
      ),
    );
  }
}
