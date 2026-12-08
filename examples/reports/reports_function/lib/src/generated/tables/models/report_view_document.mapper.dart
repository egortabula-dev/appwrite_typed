// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'report_view_document.dart';

class ReportViewDocumentMapper extends ClassMapperBase<ReportViewDocument> {
  ReportViewDocumentMapper._();

  static ReportViewDocumentMapper? _instance;
  static ReportViewDocumentMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ReportViewDocumentMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'ReportViewDocument';

  static ReportViewId _$id(ReportViewDocument v) => v.id;
  static const Field<ReportViewDocument, ReportViewId> _f$id = Field(
    'id',
    _$id,
    key: r'$id',
  );
  static DateTime _$createdAt(ReportViewDocument v) => v.createdAt;
  static const Field<ReportViewDocument, DateTime> _f$createdAt = Field(
    'createdAt',
    _$createdAt,
    key: r'$createdAt',
  );
  static DateTime _$updatedAt(ReportViewDocument v) => v.updatedAt;
  static const Field<ReportViewDocument, DateTime> _f$updatedAt = Field(
    'updatedAt',
    _$updatedAt,
    key: r'$updatedAt',
  );
  static String _$reportId(ReportViewDocument v) => v.reportId;
  static const Field<ReportViewDocument, String> _f$reportId = Field(
    'reportId',
    _$reportId,
    key: r'report_id',
  );

  @override
  final MappableFields<ReportViewDocument> fields = const {
    #id: _f$id,
    #createdAt: _f$createdAt,
    #updatedAt: _f$updatedAt,
    #reportId: _f$reportId,
  };

  static ReportViewDocument _instantiate(DecodingData data) {
    return ReportViewDocument(
      id: data.dec(_f$id),
      createdAt: data.dec(_f$createdAt),
      updatedAt: data.dec(_f$updatedAt),
      reportId: data.dec(_f$reportId),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static ReportViewDocument fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<ReportViewDocument>(map);
  }

  static ReportViewDocument fromJson(String json) {
    return ensureInitialized().decodeJson<ReportViewDocument>(json);
  }
}

mixin ReportViewDocumentMappable {
  String toJson() {
    return ReportViewDocumentMapper.ensureInitialized()
        .encodeJson<ReportViewDocument>(this as ReportViewDocument);
  }

  Map<String, dynamic> toMap() {
    return ReportViewDocumentMapper.ensureInitialized()
        .encodeMap<ReportViewDocument>(this as ReportViewDocument);
  }

  ReportViewDocumentCopyWith<
    ReportViewDocument,
    ReportViewDocument,
    ReportViewDocument
  >
  get copyWith =>
      _ReportViewDocumentCopyWithImpl<ReportViewDocument, ReportViewDocument>(
        this as ReportViewDocument,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return ReportViewDocumentMapper.ensureInitialized().stringifyValue(
      this as ReportViewDocument,
    );
  }

  @override
  bool operator ==(Object other) {
    return ReportViewDocumentMapper.ensureInitialized().equalsValue(
      this as ReportViewDocument,
      other,
    );
  }

  @override
  int get hashCode {
    return ReportViewDocumentMapper.ensureInitialized().hashValue(
      this as ReportViewDocument,
    );
  }
}

extension ReportViewDocumentValueCopy<$R, $Out>
    on ObjectCopyWith<$R, ReportViewDocument, $Out> {
  ReportViewDocumentCopyWith<$R, ReportViewDocument, $Out>
  get $asReportViewDocument => $base.as(
    (v, t, t2) => _ReportViewDocumentCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class ReportViewDocumentCopyWith<
  $R,
  $In extends ReportViewDocument,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    ReportViewId? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? reportId,
  });
  ReportViewDocumentCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _ReportViewDocumentCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, ReportViewDocument, $Out>
    implements ReportViewDocumentCopyWith<$R, ReportViewDocument, $Out> {
  _ReportViewDocumentCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<ReportViewDocument> $mapper =
      ReportViewDocumentMapper.ensureInitialized();
  @override
  $R call({
    ReportViewId? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? reportId,
  }) => $apply(
    FieldCopyWithData({
      if (id != null) #id: id,
      if (createdAt != null) #createdAt: createdAt,
      if (updatedAt != null) #updatedAt: updatedAt,
      if (reportId != null) #reportId: reportId,
    }),
  );
  @override
  ReportViewDocument $make(CopyWithData data) => ReportViewDocument(
    id: data.get(#id, or: $value.id),
    createdAt: data.get(#createdAt, or: $value.createdAt),
    updatedAt: data.get(#updatedAt, or: $value.updatedAt),
    reportId: data.get(#reportId, or: $value.reportId),
  );

  @override
  ReportViewDocumentCopyWith<$R2, ReportViewDocument, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _ReportViewDocumentCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

