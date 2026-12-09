// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'comment.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Comment _$CommentFromJson(Map<String, dynamic> json) => Comment(
  id: (json['id'] as num).toInt(),
  username: json['username'] as String,
  content: json['content'] as String,
  createdAt: DateTime.parse(json['created_at'] as String),
  isStaff: json['is_staff'] as bool? ?? false,
  isEdited: json['is_edited'] as bool? ?? false,
);

Map<String, dynamic> _$CommentToJson(Comment instance) => <String, dynamic>{
  'username': instance.username,
  'content': instance.content,
  'created_at': instance.createdAt.toIso8601String(),
};
