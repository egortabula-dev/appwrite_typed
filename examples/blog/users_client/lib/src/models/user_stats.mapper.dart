// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'user_stats.dart';

class UserStatsMapper extends ClassMapperBase<UserStats> {
  UserStatsMapper._();

  static UserStatsMapper? _instance;
  static UserStatsMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UserStatsMapper._());
      MapperContainer.globals.useAll([OptionMapper()]);
    }
    return _instance!;
  }

  @override
  final String id = 'UserStats';

  static int _$count(UserStats v) => v.count;
  static const Field<UserStats, int> _f$count = Field('count', _$count);
  static int _$genders(UserStats v) => v.genders;
  static const Field<UserStats, int> _f$genders = Field('genders', _$genders);
  static Option<double> _$averageAge(UserStats v) => v.averageAge;
  static const Field<UserStats, Option<double>> _f$averageAge = Field(
    'averageAge',
    _$averageAge,
    opt: true,
    def: const Option.none(),
  );
  static Option<int> _$youngest(UserStats v) => v.youngest;
  static const Field<UserStats, Option<int>> _f$youngest = Field(
    'youngest',
    _$youngest,
    opt: true,
    def: const Option.none(),
  );
  static Option<int> _$oldest(UserStats v) => v.oldest;
  static const Field<UserStats, Option<int>> _f$oldest = Field(
    'oldest',
    _$oldest,
    opt: true,
    def: const Option.none(),
  );
  static Option<double> _$totalHeight(UserStats v) => v.totalHeight;
  static const Field<UserStats, Option<double>> _f$totalHeight = Field(
    'totalHeight',
    _$totalHeight,
    opt: true,
    def: const Option.none(),
  );
  static Option<DateTime> _$firstCreatedAt(UserStats v) => v.firstCreatedAt;
  static const Field<UserStats, Option<DateTime>> _f$firstCreatedAt = Field(
    'firstCreatedAt',
    _$firstCreatedAt,
    opt: true,
    def: const Option.none(),
  );
  static Option<double> _$ageSpread(UserStats v) => v.ageSpread;
  static const Field<UserStats, Option<double>> _f$ageSpread = Field(
    'ageSpread',
    _$ageSpread,
    opt: true,
    def: const Option.none(),
  );

  @override
  final MappableFields<UserStats> fields = const {
    #count: _f$count,
    #genders: _f$genders,
    #averageAge: _f$averageAge,
    #youngest: _f$youngest,
    #oldest: _f$oldest,
    #totalHeight: _f$totalHeight,
    #firstCreatedAt: _f$firstCreatedAt,
    #ageSpread: _f$ageSpread,
  };

  @override
  final MappingHook hook = const OptionHook();
  static UserStats _instantiate(DecodingData data) {
    return UserStats(
      count: data.dec(_f$count),
      genders: data.dec(_f$genders),
      averageAge: data.dec(_f$averageAge),
      youngest: data.dec(_f$youngest),
      oldest: data.dec(_f$oldest),
      totalHeight: data.dec(_f$totalHeight),
      firstCreatedAt: data.dec(_f$firstCreatedAt),
      ageSpread: data.dec(_f$ageSpread),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static UserStats fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<UserStats>(map);
  }

  static UserStats fromJson(String json) {
    return ensureInitialized().decodeJson<UserStats>(json);
  }
}

mixin UserStatsMappable {
  String toJson() {
    return UserStatsMapper.ensureInitialized().encodeJson<UserStats>(
      this as UserStats,
    );
  }

  Map<String, dynamic> toMap() {
    return UserStatsMapper.ensureInitialized().encodeMap<UserStats>(
      this as UserStats,
    );
  }

  UserStatsCopyWith<UserStats, UserStats, UserStats> get copyWith =>
      _UserStatsCopyWithImpl<UserStats, UserStats>(
        this as UserStats,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return UserStatsMapper.ensureInitialized().stringifyValue(
      this as UserStats,
    );
  }

  @override
  bool operator ==(Object other) {
    return UserStatsMapper.ensureInitialized().equalsValue(
      this as UserStats,
      other,
    );
  }

  @override
  int get hashCode {
    return UserStatsMapper.ensureInitialized().hashValue(this as UserStats);
  }
}

extension UserStatsValueCopy<$R, $Out> on ObjectCopyWith<$R, UserStats, $Out> {
  UserStatsCopyWith<$R, UserStats, $Out> get $asUserStats =>
      $base.as((v, t, t2) => _UserStatsCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class UserStatsCopyWith<$R, $In extends UserStats, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    int? count,
    int? genders,
    Option<double>? averageAge,
    Option<int>? youngest,
    Option<int>? oldest,
    Option<double>? totalHeight,
    Option<DateTime>? firstCreatedAt,
    Option<double>? ageSpread,
  });
  UserStatsCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _UserStatsCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, UserStats, $Out>
    implements UserStatsCopyWith<$R, UserStats, $Out> {
  _UserStatsCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<UserStats> $mapper =
      UserStatsMapper.ensureInitialized();
  @override
  $R call({
    int? count,
    int? genders,
    Option<double>? averageAge,
    Option<int>? youngest,
    Option<int>? oldest,
    Option<double>? totalHeight,
    Option<DateTime>? firstCreatedAt,
    Option<double>? ageSpread,
  }) => $apply(
    FieldCopyWithData({
      if (count != null) #count: count,
      if (genders != null) #genders: genders,
      if (averageAge != null) #averageAge: averageAge,
      if (youngest != null) #youngest: youngest,
      if (oldest != null) #oldest: oldest,
      if (totalHeight != null) #totalHeight: totalHeight,
      if (firstCreatedAt != null) #firstCreatedAt: firstCreatedAt,
      if (ageSpread != null) #ageSpread: ageSpread,
    }),
  );
  @override
  UserStats $make(CopyWithData data) => UserStats(
    count: data.get(#count, or: $value.count),
    genders: data.get(#genders, or: $value.genders),
    averageAge: data.get(#averageAge, or: $value.averageAge),
    youngest: data.get(#youngest, or: $value.youngest),
    oldest: data.get(#oldest, or: $value.oldest),
    totalHeight: data.get(#totalHeight, or: $value.totalHeight),
    firstCreatedAt: data.get(#firstCreatedAt, or: $value.firstCreatedAt),
    ageSpread: data.get(#ageSpread, or: $value.ageSpread),
  );

  @override
  UserStatsCopyWith<$R2, UserStats, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _UserStatsCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

