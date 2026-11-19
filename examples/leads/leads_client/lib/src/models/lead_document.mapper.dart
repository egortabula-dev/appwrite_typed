// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'lead_document.dart';

class LeadDocumentMapper extends ClassMapperBase<LeadDocument> {
  LeadDocumentMapper._();

  static LeadDocumentMapper? _instance;
  static LeadDocumentMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = LeadDocumentMapper._());
      MapperContainer.globals.useAll([
        OptionMapper(),
        DurationMapper(),
        UriMapper(),
      ]);
      LeadContactMapper.ensureInitialized();
      LeadSettingsMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'LeadDocument';

  static LeadId _$id(LeadDocument v) => v.id;
  static const Field<LeadDocument, LeadId> _f$id = Field(
    'id',
    _$id,
    key: r'$id',
  );
  static DateTime _$createdAt(LeadDocument v) => v.createdAt;
  static const Field<LeadDocument, DateTime> _f$createdAt = Field(
    'createdAt',
    _$createdAt,
    key: r'$createdAt',
  );
  static DateTime _$updatedAt(LeadDocument v) => v.updatedAt;
  static const Field<LeadDocument, DateTime> _f$updatedAt = Field(
    'updatedAt',
    _$updatedAt,
    key: r'$updatedAt',
  );
  static String _$name(LeadDocument v) => v.name;
  static const Field<LeadDocument, String> _f$name = Field('name', _$name);
  static List<String> _$labels(LeadDocument v) => v.labels;
  static const Field<LeadDocument, List<String>> _f$labels = Field(
    'labels',
    _$labels,
    hook: JsonTextHook(),
  );
  static Option<List<LeadContact>> _$messengers(LeadDocument v) => v.messengers;
  static const Field<LeadDocument, Option<List<LeadContact>>> _f$messengers =
      Field(
        'messengers',
        _$messengers,
        opt: true,
        def: const Option.none(),
        hook: JsonTextHook(),
      );
  static Option<LeadSettings> _$settings(LeadDocument v) => v.settings;
  static const Field<LeadDocument, Option<LeadSettings>> _f$settings = Field(
    'settings',
    _$settings,
    opt: true,
    def: const Option.none(),
    hook: JsonTextHook(),
  );
  static Option<Uri> _$website(LeadDocument v) => v.website;
  static const Field<LeadDocument, Option<Uri>> _f$website = Field(
    'website',
    _$website,
    opt: true,
    def: const Option.none(),
  );
  static Duration _$callLength(LeadDocument v) => v.callLength;
  static const Field<LeadDocument, Duration> _f$callLength = Field(
    'callLength',
    _$callLength,
    opt: true,
    def: Duration.zero,
    hook: DurationHook(DurationUnit.seconds),
  );

  @override
  final MappableFields<LeadDocument> fields = const {
    #id: _f$id,
    #createdAt: _f$createdAt,
    #updatedAt: _f$updatedAt,
    #name: _f$name,
    #labels: _f$labels,
    #messengers: _f$messengers,
    #settings: _f$settings,
    #website: _f$website,
    #callLength: _f$callLength,
  };

  @override
  final MappingHook hook = const OptionHook();
  static LeadDocument _instantiate(DecodingData data) {
    return LeadDocument(
      id: data.dec(_f$id),
      createdAt: data.dec(_f$createdAt),
      updatedAt: data.dec(_f$updatedAt),
      name: data.dec(_f$name),
      labels: data.dec(_f$labels),
      messengers: data.dec(_f$messengers),
      settings: data.dec(_f$settings),
      website: data.dec(_f$website),
      callLength: data.dec(_f$callLength),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static LeadDocument fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<LeadDocument>(map);
  }

  static LeadDocument fromJson(String json) {
    return ensureInitialized().decodeJson<LeadDocument>(json);
  }
}

mixin LeadDocumentMappable {
  String toJson() {
    return LeadDocumentMapper.ensureInitialized().encodeJson<LeadDocument>(
      this as LeadDocument,
    );
  }

  Map<String, dynamic> toMap() {
    return LeadDocumentMapper.ensureInitialized().encodeMap<LeadDocument>(
      this as LeadDocument,
    );
  }

  LeadDocumentCopyWith<LeadDocument, LeadDocument, LeadDocument> get copyWith =>
      _LeadDocumentCopyWithImpl<LeadDocument, LeadDocument>(
        this as LeadDocument,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return LeadDocumentMapper.ensureInitialized().stringifyValue(
      this as LeadDocument,
    );
  }

  @override
  bool operator ==(Object other) {
    return LeadDocumentMapper.ensureInitialized().equalsValue(
      this as LeadDocument,
      other,
    );
  }

  @override
  int get hashCode {
    return LeadDocumentMapper.ensureInitialized().hashValue(
      this as LeadDocument,
    );
  }
}

extension LeadDocumentValueCopy<$R, $Out>
    on ObjectCopyWith<$R, LeadDocument, $Out> {
  LeadDocumentCopyWith<$R, LeadDocument, $Out> get $asLeadDocument =>
      $base.as((v, t, t2) => _LeadDocumentCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class LeadDocumentCopyWith<$R, $In extends LeadDocument, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get labels;
  $R call({
    LeadId? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? name,
    List<String>? labels,
    Option<List<LeadContact>>? messengers,
    Option<LeadSettings>? settings,
    Option<Uri>? website,
    Duration? callLength,
  });
  LeadDocumentCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _LeadDocumentCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, LeadDocument, $Out>
    implements LeadDocumentCopyWith<$R, LeadDocument, $Out> {
  _LeadDocumentCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<LeadDocument> $mapper =
      LeadDocumentMapper.ensureInitialized();
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get labels =>
      ListCopyWith(
        $value.labels,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(labels: v),
      );
  @override
  $R call({
    LeadId? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? name,
    List<String>? labels,
    Option<List<LeadContact>>? messengers,
    Option<LeadSettings>? settings,
    Option<Uri>? website,
    Duration? callLength,
  }) => $apply(
    FieldCopyWithData({
      if (id != null) #id: id,
      if (createdAt != null) #createdAt: createdAt,
      if (updatedAt != null) #updatedAt: updatedAt,
      if (name != null) #name: name,
      if (labels != null) #labels: labels,
      if (messengers != null) #messengers: messengers,
      if (settings != null) #settings: settings,
      if (website != null) #website: website,
      if (callLength != null) #callLength: callLength,
    }),
  );
  @override
  LeadDocument $make(CopyWithData data) => LeadDocument(
    id: data.get(#id, or: $value.id),
    createdAt: data.get(#createdAt, or: $value.createdAt),
    updatedAt: data.get(#updatedAt, or: $value.updatedAt),
    name: data.get(#name, or: $value.name),
    labels: data.get(#labels, or: $value.labels),
    messengers: data.get(#messengers, or: $value.messengers),
    settings: data.get(#settings, or: $value.settings),
    website: data.get(#website, or: $value.website),
    callLength: data.get(#callLength, or: $value.callLength),
  );

  @override
  LeadDocumentCopyWith<$R2, LeadDocument, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _LeadDocumentCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

