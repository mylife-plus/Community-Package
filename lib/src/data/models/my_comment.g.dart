// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'my_comment.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_MyComment _$MyCommentFromJson(Map<String, dynamic> json) => _MyComment(
  id: (json['id'] as num).toInt(),
  parentId: (json['parentId'] as num?)?.toInt(),
  text: json['text'] as String,
  edited: json['edited'] as bool? ?? false,
  createdAt: DateTime.parse(json['createdAt'] as String),
  feedback: FeedbackItem.fromJson(json['feedback'] as Map<String, dynamic>),
);

Map<String, dynamic> _$MyCommentToJson(_MyComment instance) =>
    <String, dynamic>{
      'id': instance.id,
      'parentId': instance.parentId,
      'text': instance.text,
      'edited': instance.edited,
      'createdAt': instance.createdAt.toIso8601String(),
      'feedback': instance.feedback.toJson(),
    };

_MyCommentPage _$MyCommentPageFromJson(Map<String, dynamic> json) =>
    _MyCommentPage(
      items:
          (json['items'] as List<dynamic>)
              .map((e) => MyComment.fromJson(e as Map<String, dynamic>))
              .toList(),
      nextCursor: json['nextCursor'] as String?,
    );

Map<String, dynamic> _$MyCommentPageToJson(_MyCommentPage instance) =>
    <String, dynamic>{
      'items': instance.items.map((e) => e.toJson()).toList(),
      'nextCursor': instance.nextCursor,
    };
