import 'package:appwrite_typed_gen/src/deploy.dart';
import 'package:appwrite_typed_gen/src/deploy/functions.dart';
import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/spec.dart';

/// Fails when [server] cannot run one of [functions], or the sign-in
/// function with [withAuth]: it lacks the runtime, or the specification.
///
/// The server would refuse the specification by itself, and take a runtime
/// it has turned off only to fail the build.
Future<void> checkServerRuns(
  List<FunctionSpec> functions,
  FunctionServer server, {
  bool withAuth = false,
}) async {
  final problems = Problems();
  final runtimes = await server.runtimes();
  void checkRuntime(String id, String runtime) {
    if (runtimes.contains(runtime)) return;
    final language = '${runtime.split('-').first}-';
    final others = [
      for (final other in runtimes)
        if (other.startsWith(language)) other,
    ]..sort();
    problems.add(
      Problem(
        'Function `$id`: the server does not run `$runtime`. '
        '${others.isEmpty ? 'It has no runtime of this language' : 'It runs '
                  '${others.join(', ')}'}.',
        hint: id == authFunctionId || others.isEmpty
            ? 'Runtimes are turned on in `_APP_FUNCTIONS_RUNTIMES` of the '
                  'server.'
            : 'Set `deploy.runtime`, or turn the runtime on in '
                  '`_APP_FUNCTIONS_RUNTIMES` of the server.',
      ),
    );
  }

  if (withAuth) checkRuntime(authFunctionId, authFunctionRuntime);
  final known = <bool, Set<String>>{};
  for (final function in functions) {
    final deploy = function.deploy!;
    checkRuntime(function.id, deploy.runtime);
    for (final (isBuild, wanted) in [
      (true, deploy.buildSpecification),
      (false, deploy.runSpecification),
    ]) {
      if (wanted == null) continue;
      final offered = known[isBuild] ??= await server.specifications(
        forBuilds: isBuild,
      );
      if (offered.contains(wanted)) continue;
      problems.add(
        Problem(
          'Function `${function.id}`: the server has no specification '
          '`$wanted` for ${isBuild ? 'builds' : 'executions'}. It has '
          '${offered.join(', ')}.',
          hint: didYouMean(wanted, offered),
        ),
      );
    }
  }
  problems.throwIfAny();
}

/// The ids of the functions `awgen deploy` once put on [server], which
/// [spec] does not have.
///
/// Another spec may deploy to the same project, so this says what may be
/// gone, and never what is to be deleted.
Future<List<String>> undeclaredFunctions(
  ProjectSpec spec,
  FunctionServer server,
) async {
  final declared = _declaredIn(spec);
  return [
    for (final function in await server.functions())
      if (function case {
        r'$id': final String id,
      } when !declared.contains(id) && _isDeployedByAwgen(function))
        id,
  ];
}

/// The functions [ids] of [server], which a person asked to delete.
///
/// Fails when [spec] has one of them, when there is none on the server, or
/// when it was not deployed by `awgen`.
Future<List<Map<String, dynamic>>> functionsToDelete(
  List<String> ids,
  ProjectSpec spec,
  FunctionServer server,
) async {
  final declared = _declaredIn(spec);
  final found = {
    for (final function in await server.functions())
      '${function[r'$id']}': function,
  };
  final problems = Problems();
  final deleted = <Map<String, dynamic>>[];
  for (final id in ids.toSet()) {
    final function = found[id];
    if (declared.contains(id)) {
      problems.add(
        Problem(
          'Function `$id` is in the spec. Remove it there first: the next '
          'run would create it again.',
        ),
      );
    } else if (function == null) {
      problems.add(
        Problem(
          'There is no function `$id` on the server.',
          hint: didYouMean(id, found.keys),
        ),
      );
    } else if (!_isDeployedByAwgen(function)) {
      problems.add(
        Problem(
          'Function `$id` was not deployed by `awgen`, so it is not deleted '
          'here. The console can.',
        ),
      );
    } else {
      deleted.add(function);
    }
  }
  problems.throwIfAny();
  return deleted;
}

Set<String> _declaredIn(ProjectSpec spec) => {
  for (final package in spec.packages)
    for (final function in package.functions) function.id,
  for (final function in spec.functionPackages) function.id,
  if (functionProvidersOf(spec).isNotEmpty) authFunctionId,
};

bool _isDeployedByAwgen(Map<String, dynamic> function) =>
    (function['vars'] as List<dynamic>? ?? const []).any(
      (variable) => variable is Map && variable['key'] == versionVariable,
    );

/// A deployment of a function that can be made active.
typedef ReadyDeployment = ({String id, String createdAt, bool isActive});

/// The deployments of [functionId] the server has built, the newest first.
Future<List<ReadyDeployment>> readyDeployments(
  String functionId,
  FunctionServer server,
) async {
  final function = await server.function(functionId);
  if (function == null) {
    throw GenerationException(
      'There is no function `$functionId` on the server.',
    );
  }
  final active = function['deploymentId'];
  return [
    for (final deployment in await server.deployments(functionId))
      if (deployment['status'] == 'ready')
        (
          id: '${deployment[r'$id']}',
          createdAt: '${deployment[r'$createdAt']}',
          isActive: deployment[r'$id'] == active,
        ),
  ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
}

/// Which of [ready], the deployments of [functionId], a rollback makes
/// active: [wanted], or else the one built before the active one.
ReadyDeployment rollbackTarget(
  String functionId,
  List<ReadyDeployment> ready, {
  String? wanted,
}) {
  if (wanted != null) {
    final found = ready.where((it) => it.id == wanted).firstOrNull;
    if (found == null) {
      throw GenerationException(
        'Function `$functionId` has no built deployment `$wanted`. It has '
        '${ready.isEmpty ? 'none' : ready.map((it) => it.id).join(', ')}.',
      );
    }
    if (found.isActive) {
      throw GenerationException(
        'The deployment `$wanted` of `$functionId` is active already.',
      );
    }
    return found;
  }
  final active = ready.indexWhere((it) => it.isActive);
  if (active < 0) {
    throw GenerationException(
      'The active deployment of `$functionId` is not among the built ones, '
      'so there is no telling which one was before it. Name one with '
      '`--to`.',
    );
  }
  if (active + 1 >= ready.length) {
    throw GenerationException(
      'Function `$functionId` has no deployment built before the active one.',
    );
  }
  return ready[active + 1];
}
