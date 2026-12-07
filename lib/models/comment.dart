import 'package:json_annotation/json_annotation.dart';

part 'comment.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class Comment {
  const Comment({
    required this.id,
    required this.user,
    required this.content,
    required this.createdAt,
  });

  factory Comment.fromJson(Map<String, dynamic> json) => _$CommentFromJson(json);

  @JsonKey(includeToJson: false)
  final int id;

  final String user;
  final String content;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => _$CommentToJson(this);
}
