import 'package:planner_api_client/planner_api_client.dart';
import 'package:planner_repository/src/guard.dart';
import 'package:planner_repository/src/models/member.dart';

/// Who is signed in. Every method throws a `PlannerFailure`.
class SessionRepository {
  const SessionRepository({required this._sessionApiClient});

  final SessionApiClient _sessionApiClient;

  Future<Member> signInWithYandex(String yandexToken) => guard(
    () async =>
        _toMember(await _sessionApiClient.signInWithYandex(yandexToken)),
  );

  /// The signed-in member, or `null` when nobody is signed in.
  Future<Member?> getCurrentMember() => guard(() async {
    final dto = await _sessionApiClient.getCurrentMember();
    return dto == null ? null : _toMember(dto);
  });

  Future<void> signOut() => guard(_sessionApiClient.signOut);

  Member _toMember(MemberDto dto) =>
      Member(id: dto.id, name: dto.name, email: dto.email);
}
