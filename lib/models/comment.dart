import 'package:json_annotation/json_annotation.dart';

part 'comment.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class Comment {
  const Comment({
    required this.id,
    required this.username,
    required this.content,
    required this.createdAt,
    this.isStaff = false,
    this.isEdited = false,
  });

  factory Comment.fromJson(Map<String, dynamic> json) =>
      _$CommentFromJson(json);

  @JsonKey(includeToJson: false)
  final int id;

  final String username;
  final String content;
  final DateTime createdAt;

  @JsonKey(defaultValue: false, includeToJson: false)
  final bool isStaff;

  @JsonKey(defaultValue: false, includeToJson: false)
  final bool isEdited;

  Map<String, dynamic> toJson() => _$CommentToJson(this);
}
