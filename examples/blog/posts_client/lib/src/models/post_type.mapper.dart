// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'post_type.dart';

class PostTypeMapper extends EnumMapper<PostType> {
  PostTypeMapper._();

  static PostTypeMapper? _instance;
  static PostTypeMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = PostTypeMapper._());
    }
    return _instance!;
  }

  static PostType fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  PostType decode(dynamic value) {
    switch (value) {
      case 'text':
        return PostType.text;
      case 'image':
        return PostType.image;
      case 'video':
        return PostType.video;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(PostType self) {
    switch (self) {
      case PostType.text:
        return 'text';
      case PostType.image:
        return 'image';
      case PostType.video:
        return 'video';
    }
  }
}

extension PostTypeMapperExtension on PostType {
  dynamic toValue() {
    PostTypeMapper.ensureInitialized();
    return MapperContainer.globals.toValue<PostType>(this);
  }
}

