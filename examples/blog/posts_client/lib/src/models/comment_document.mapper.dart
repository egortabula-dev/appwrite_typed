// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'comment_document.dart';

class CommentDocumentMapper extends ClassMapperBase<CommentDocument> {
  CommentDocumentMapper._();

  static CommentDocumentMapper? _instance;
  static CommentDocumentMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CommentDocumentMapper._());
      MapperContainer.globals.useAll([OptionMapper()]);
      CommentUserDocumentMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'CommentDocument';

  static CommentId _$id(CommentDocument v) => v.id;
  static const Field<CommentDocument, CommentId> _f$id = Field(
    'id',
    _$id,
    key: r'$id',
  );
  static DateTime _$createdAt(CommentDocument v) => v.createdAt;
  static const Field<CommentDocument, DateTime> _f$createdAt = Field(
    'createdAt',
    _$createdAt,
    key: r'$createdAt',
  );
  static DateTime _$updatedAt(CommentDocument v) => v.updatedAt;
  static const Field<CommentDocument, DateTime> _f$updatedAt = Field(
    'updatedAt',
    _$updatedAt,
    key: r'$updatedAt',
  );
  static String _$text(CommentDocument v) => v.text;
  static const Field<CommentDocument, String> _f$text = Field('text', _$text);
  static Option<int> _$rating(CommentDocument v) => v.rating;
  static const Field<CommentDocument, Option<int>> _f$rating = Field(
    'rating',
    _$rating,
    opt: true,
    def: const Option.none(),
  );
  static Option<PostId> _$post(CommentDocument v) => v.post;
  static const Field<CommentDocument, Option<PostId>> _f$post = Field(
    'post',
    _$post,
    opt: true,
    def: const Option.none(),
    hook: RelatedIdHook(),
  );
  static Option<CommentUserDocument> _$user(CommentDocument v) => v.user;
  static const Field<CommentDocument, Option<CommentUserDocument>> _f$user =
      Field('user', _$user, opt: true, def: const Option.none());

  @override
  final MappableFields<CommentDocument> fields = const {
    #id: _f$id,
    #createdAt: _f$createdAt,
    #updatedAt: _f$updatedAt,
    #text: _f$text,
    #rating: _f$rating,
    #post: _f$post,
    #user: _f$user,
  };

  @override
  final MappingHook hook = const OptionHook();
  static CommentDocument _instantiate(DecodingData data) {
    return CommentDocument(
      id: data.dec(_f$id),
      createdAt: data.dec(_f$createdAt),
      updatedAt: data.dec(_f$updatedAt),
      text: data.dec(_f$text),
      rating: data.dec(_f$rating),
      post: data.dec(_f$post),
      user: data.dec(_f$user),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static CommentDocument fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<CommentDocument>(map);
  }

  static CommentDocument fromJson(String json) {
    return ensureInitialized().decodeJson<CommentDocument>(json);
  }
}

mixin CommentDocumentMappable {
  String toJson() {
    return CommentDocumentMapper.ensureInitialized()
        .encodeJson<CommentDocument>(this as CommentDocument);
  }

  Map<String, dynamic> toMap() {
    return CommentDocumentMapper.ensureInitialized().encodeMap<CommentDocument>(
      this as CommentDocument,
    );
  }

  CommentDocumentCopyWith<CommentDocument, CommentDocument, CommentDocument>
  get copyWith =>
      _CommentDocumentCopyWithImpl<CommentDocument, CommentDocument>(
        this as CommentDocument,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return CommentDocumentMapper.ensureInitialized().stringifyValue(
      this as CommentDocument,
    );
  }

  @override
  bool operator ==(Object other) {
    return CommentDocumentMapper.ensureInitialized().equalsValue(
      this as CommentDocument,
      other,
    );
  }

  @override
  int get hashCode {
    return CommentDocumentMapper.ensureInitialized().hashValue(
      this as CommentDocument,
    );
  }
}

extension CommentDocumentValueCopy<$R, $Out>
    on ObjectCopyWith<$R, CommentDocument, $Out> {
  CommentDocumentCopyWith<$R, CommentDocument, $Out> get $asCommentDocument =>
      $base.as((v, t, t2) => _CommentDocumentCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class CommentDocumentCopyWith<$R, $In extends CommentDocument, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    CommentId? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? text,
    Option<int>? rating,
    Option<PostId>? post,
    Option<CommentUserDocument>? user,
  });
  CommentDocumentCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _CommentDocumentCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, CommentDocument, $Out>
    implements CommentDocumentCopyWith<$R, CommentDocument, $Out> {
  _CommentDocumentCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<CommentDocument> $mapper =
      CommentDocumentMapper.ensureInitialized();
  @override
  $R call({
    CommentId? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? text,
    Option<int>? rating,
    Option<PostId>? post,
    Option<CommentUserDocument>? user,
  }) => $apply(
    FieldCopyWithData({
      if (id != null) #id: id,
      if (createdAt != null) #createdAt: createdAt,
      if (updatedAt != null) #updatedAt: updatedAt,
      if (text != null) #text: text,
      if (rating != null) #rating: rating,
      if (post != null) #post: post,
      if (user != null) #user: user,
    }),
  );
  @override
  CommentDocument $make(CopyWithData data) => CommentDocument(
    id: data.get(#id, or: $value.id),
    createdAt: data.get(#createdAt, or: $value.createdAt),
    updatedAt: data.get(#updatedAt, or: $value.updatedAt),
    text: data.get(#text, or: $value.text),
    rating: data.get(#rating, or: $value.rating),
    post: data.get(#post, or: $value.post),
    user: data.get(#user, or: $value.user),
  );

  @override
  CommentDocumentCopyWith<$R2, CommentDocument, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _CommentDocumentCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

