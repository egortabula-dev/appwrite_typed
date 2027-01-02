// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'report_tags.dart';

class ReportTagsMapper extends ClassMapperBase<ReportTags> {
  ReportTagsMapper._();

  static ReportTagsMapper? _instance;
  static ReportTagsMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ReportTagsMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'ReportTags';

  static List<String> _$tags(ReportTags v) => v.tags;
  static const Field<ReportTags, List<String>> _f$tags = Field('tags', _$tags);
  static Map<String, dynamic> _$unknownKeys(ReportTags v) => v.unknownKeys;
  static const Field<ReportTags, Map<String, dynamic>> _f$unknownKeys = Field(
    'unknownKeys',
    _$unknownKeys,
    opt: true,
    def: const {},
  );

  @override
  final MappableFields<ReportTags> fields = const {
    #tags: _f$tags,
    #unknownKeys: _f$unknownKeys,
  };

  @override
  final MappingHook hook = const UnmappedPropertiesHook('unknownKeys');
  static ReportTags _instantiate(DecodingData data) {
    return ReportTags(
      tags: data.dec(_f$tags),
      unknownKeys: data.dec(_f$unknownKeys),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static ReportTags fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<ReportTags>(map);
  }

  static ReportTags fromJson(String json) {
    return ensureInitialized().decodeJson<ReportTags>(json);
  }
}

mixin ReportTagsMappable {
  String toJson() {
    return ReportTagsMapper.ensureInitialized().encodeJson<ReportTags>(
      this as ReportTags,
    );
  }

  Map<String, dynamic> toMap() {
    return ReportTagsMapper.ensureInitialized().encodeMap<ReportTags>(
      this as ReportTags,
    );
  }

  ReportTagsCopyWith<ReportTags, ReportTags, ReportTags> get copyWith =>
      _ReportTagsCopyWithImpl<ReportTags, ReportTags>(
        this as ReportTags,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return ReportTagsMapper.ensureInitialized().stringifyValue(
      this as ReportTags,
    );
  }

  @override
  bool operator ==(Object other) {
    return ReportTagsMapper.ensureInitialized().equalsValue(
      this as ReportTags,
      other,
    );
  }

  @override
  int get hashCode {
    return ReportTagsMapper.ensureInitialized().hashValue(this as ReportTags);
  }
}

extension ReportTagsValueCopy<$R, $Out>
    on ObjectCopyWith<$R, ReportTags, $Out> {
  ReportTagsCopyWith<$R, ReportTags, $Out> get $asReportTags =>
      $base.as((v, t, t2) => _ReportTagsCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class ReportTagsCopyWith<$R, $In extends ReportTags, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get tags;
  MapCopyWith<$R, String, dynamic, ObjectCopyWith<$R, dynamic, dynamic>?>
  get unknownKeys;
  $R call({List<String>? tags, Map<String, dynamic>? unknownKeys});
  ReportTagsCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _ReportTagsCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, ReportTags, $Out>
    implements ReportTagsCopyWith<$R, ReportTags, $Out> {
  _ReportTagsCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<ReportTags> $mapper =
      ReportTagsMapper.ensureInitialized();
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get tags =>
      ListCopyWith(
        $value.tags,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(tags: v),
      );
  @override
  MapCopyWith<$R, String, dynamic, ObjectCopyWith<$R, dynamic, dynamic>?>
  get unknownKeys => MapCopyWith(
    $value.unknownKeys,
    (v, t) => ObjectCopyWith(v, $identity, t),
    (v) => call(unknownKeys: v),
  );
  @override
  $R call({List<String>? tags, Map<String, dynamic>? unknownKeys}) => $apply(
    FieldCopyWithData({
      if (tags != null) #tags: tags,
      if (unknownKeys != null) #unknownKeys: unknownKeys,
    }),
  );
  @override
  ReportTags $make(CopyWithData data) => ReportTags(
    tags: data.get(#tags, or: $value.tags),
    unknownKeys: data.get(#unknownKeys, or: $value.unknownKeys),
  );

  @override
  ReportTagsCopyWith<$R2, ReportTags, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _ReportTagsCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

