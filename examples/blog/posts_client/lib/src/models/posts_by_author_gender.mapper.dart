// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'posts_by_author_gender.dart';

class PostsByAuthorGenderMapper extends ClassMapperBase<PostsByAuthorGender> {
  PostsByAuthorGenderMapper._();

  static PostsByAuthorGenderMapper? _instance;
  static PostsByAuthorGenderMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = PostsByAuthorGenderMapper._());
      MapperContainer.globals.useAll([
        OptionMapper(),
        EnumValueMapper(),
        ServerEnumMapper<AuthorGender>(AuthorGender.values),
      ]);
    }
    return _instance!;
  }

  @override
  final String id = 'PostsByAuthorGender';

  static EnumValue<AuthorGender> _$authorGender(PostsByAuthorGender v) =>
      v.authorGender;
  static const Field<PostsByAuthorGender, EnumValue<AuthorGender>>
  _f$authorGender = Field(
    'authorGender',
    _$authorGender,
    key: r'author.gender',
  );
  static int _$count(PostsByAuthorGender v) => v.count;
  static const Field<PostsByAuthorGender, int> _f$count = Field(
    'count',
    _$count,
  );
  static Option<double> _$averageAuthorAge(PostsByAuthorGender v) =>
      v.averageAuthorAge;
  static const Field<PostsByAuthorGender, Option<double>> _f$averageAuthorAge =
      Field(
        'averageAuthorAge',
        _$averageAuthorAge,
        opt: true,
        def: const Option.none(),
      );

  @override
  final MappableFields<PostsByAuthorGender> fields = const {
    #authorGender: _f$authorGender,
    #count: _f$count,
    #averageAuthorAge: _f$averageAuthorAge,
  };

  @override
  final MappingHook hook = const OptionHook();
  static PostsByAuthorGender _instantiate(DecodingData data) {
    return PostsByAuthorGender(
      authorGender: data.dec(_f$authorGender),
      count: data.dec(_f$count),
      averageAuthorAge: data.dec(_f$averageAuthorAge),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static PostsByAuthorGender fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<PostsByAuthorGender>(map);
  }

  static PostsByAuthorGender fromJson(String json) {
    return ensureInitialized().decodeJson<PostsByAuthorGender>(json);
  }
}

mixin PostsByAuthorGenderMappable {
  String toJson() {
    return PostsByAuthorGenderMapper.ensureInitialized()
        .encodeJson<PostsByAuthorGender>(this as PostsByAuthorGender);
  }

  Map<String, dynamic> toMap() {
    return PostsByAuthorGenderMapper.ensureInitialized()
        .encodeMap<PostsByAuthorGender>(this as PostsByAuthorGender);
  }

  PostsByAuthorGenderCopyWith<
    PostsByAuthorGender,
    PostsByAuthorGender,
    PostsByAuthorGender
  >
  get copyWith =>
      _PostsByAuthorGenderCopyWithImpl<
        PostsByAuthorGender,
        PostsByAuthorGender
      >(this as PostsByAuthorGender, $identity, $identity);
  @override
  String toString() {
    return PostsByAuthorGenderMapper.ensureInitialized().stringifyValue(
      this as PostsByAuthorGender,
    );
  }

  @override
  bool operator ==(Object other) {
    return PostsByAuthorGenderMapper.ensureInitialized().equalsValue(
      this as PostsByAuthorGender,
      other,
    );
  }

  @override
  int get hashCode {
    return PostsByAuthorGenderMapper.ensureInitialized().hashValue(
      this as PostsByAuthorGender,
    );
  }
}

extension PostsByAuthorGenderValueCopy<$R, $Out>
    on ObjectCopyWith<$R, PostsByAuthorGender, $Out> {
  PostsByAuthorGenderCopyWith<$R, PostsByAuthorGender, $Out>
  get $asPostsByAuthorGender => $base.as(
    (v, t, t2) => _PostsByAuthorGenderCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class PostsByAuthorGenderCopyWith<
  $R,
  $In extends PostsByAuthorGender,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    EnumValue<AuthorGender>? authorGender,
    int? count,
    Option<double>? averageAuthorAge,
  });
  PostsByAuthorGenderCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _PostsByAuthorGenderCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, PostsByAuthorGender, $Out>
    implements PostsByAuthorGenderCopyWith<$R, PostsByAuthorGender, $Out> {
  _PostsByAuthorGenderCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<PostsByAuthorGender> $mapper =
      PostsByAuthorGenderMapper.ensureInitialized();
  @override
  $R call({
    EnumValue<AuthorGender>? authorGender,
    int? count,
    Option<double>? averageAuthorAge,
  }) => $apply(
    FieldCopyWithData({
      if (authorGender != null) #authorGender: authorGender,
      if (count != null) #count: count,
      if (averageAuthorAge != null) #averageAuthorAge: averageAuthorAge,
    }),
  );
  @override
  PostsByAuthorGender $make(CopyWithData data) => PostsByAuthorGender(
    authorGender: data.get(#authorGender, or: $value.authorGender),
    count: data.get(#count, or: $value.count),
    averageAuthorAge: data.get(#averageAuthorAge, or: $value.averageAuthorAge),
  );

  @override
  PostsByAuthorGenderCopyWith<$R2, PostsByAuthorGender, $Out2>
  $chain<$R2, $Out2>(Then<$Out2, $R2> t) =>
      _PostsByAuthorGenderCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

