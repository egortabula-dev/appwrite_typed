// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'team_prefs.dart';

class TeamPrefsMapper extends ClassMapperBase<TeamPrefs> {
  TeamPrefsMapper._();

  static TeamPrefsMapper? _instance;
  static TeamPrefsMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = TeamPrefsMapper._());
      MapperContainer.globals.useAll([
        OptionMapper(),
        EnumValueMapper(),
        ServerEnumMapper<TeamPlan>(TeamPlan.values),
      ]);
    }
    return _instance!;
  }

  @override
  final String id = 'TeamPrefs';

  static EnumValue<TeamPlan> _$plan(TeamPrefs v) => v.plan;
  static const Field<TeamPrefs, EnumValue<TeamPlan>> _f$plan = Field(
    'plan',
    _$plan,
    opt: true,
    def: const KnownValue(TeamPlan.free),
  );
  static Option<String> _$color(TeamPrefs v) => v.color;
  static const Field<TeamPrefs, Option<String>> _f$color = Field(
    'color',
    _$color,
    opt: true,
    def: const Option.none(),
  );

  @override
  final MappableFields<TeamPrefs> fields = const {
    #plan: _f$plan,
    #color: _f$color,
  };

  @override
  final MappingHook hook = const OptionHook();
  static TeamPrefs _instantiate(DecodingData data) {
    return TeamPrefs(plan: data.dec(_f$plan), color: data.dec(_f$color));
  }

  @override
  final Function instantiate = _instantiate;

  static TeamPrefs fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<TeamPrefs>(map);
  }

  static TeamPrefs fromJson(String json) {
    return ensureInitialized().decodeJson<TeamPrefs>(json);
  }
}

mixin TeamPrefsMappable {
  String toJson() {
    return TeamPrefsMapper.ensureInitialized().encodeJson<TeamPrefs>(
      this as TeamPrefs,
    );
  }

  Map<String, dynamic> toMap() {
    return TeamPrefsMapper.ensureInitialized().encodeMap<TeamPrefs>(
      this as TeamPrefs,
    );
  }

  TeamPrefsCopyWith<TeamPrefs, TeamPrefs, TeamPrefs> get copyWith =>
      _TeamPrefsCopyWithImpl<TeamPrefs, TeamPrefs>(
        this as TeamPrefs,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return TeamPrefsMapper.ensureInitialized().stringifyValue(
      this as TeamPrefs,
    );
  }

  @override
  bool operator ==(Object other) {
    return TeamPrefsMapper.ensureInitialized().equalsValue(
      this as TeamPrefs,
      other,
    );
  }

  @override
  int get hashCode {
    return TeamPrefsMapper.ensureInitialized().hashValue(this as TeamPrefs);
  }
}

extension TeamPrefsValueCopy<$R, $Out> on ObjectCopyWith<$R, TeamPrefs, $Out> {
  TeamPrefsCopyWith<$R, TeamPrefs, $Out> get $asTeamPrefs =>
      $base.as((v, t, t2) => _TeamPrefsCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class TeamPrefsCopyWith<$R, $In extends TeamPrefs, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({EnumValue<TeamPlan>? plan, Option<String>? color});
  TeamPrefsCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _TeamPrefsCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, TeamPrefs, $Out>
    implements TeamPrefsCopyWith<$R, TeamPrefs, $Out> {
  _TeamPrefsCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<TeamPrefs> $mapper =
      TeamPrefsMapper.ensureInitialized();
  @override
  $R call({EnumValue<TeamPlan>? plan, Option<String>? color}) => $apply(
    FieldCopyWithData({
      if (plan != null) #plan: plan,
      if (color != null) #color: color,
    }),
  );
  @override
  TeamPrefs $make(CopyWithData data) => TeamPrefs(
    plan: data.get(#plan, or: $value.plan),
    color: data.get(#color, or: $value.color),
  );

  @override
  TeamPrefsCopyWith<$R2, TeamPrefs, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _TeamPrefsCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

