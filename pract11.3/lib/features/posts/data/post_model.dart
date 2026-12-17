class PostModel {
  final int id;
  final String title;
  final String body;
  final List<String> tags;
  final int likes;
  final int dislikes;
  final int views;
  final int userId;
  final bool isLocal;

  const PostModel({
    required this.id,
    required this.title,
    required this.body,
    required this.tags,
    required this.likes,
    required this.dislikes,
    required this.views,
    required this.userId,
    this.isLocal = false,
  });

  factory PostModel.fromJson(Map<String, dynamic> json) {
    final reactions = json['reactions'];
    int parsedLikes = 0;
    int parsedDislikes = 0;

    if (reactions is Map<String, dynamic>) {
      parsedLikes = (reactions['likes'] as num?)?.toInt() ?? 0;
      parsedDislikes = (reactions['dislikes'] as num?)?.toInt() ?? 0;
    } else if (reactions is num) {
      parsedLikes = reactions.toInt();
    } else {
      parsedLikes = (json['likes'] as num?)?.toInt() ?? 0;
      parsedDislikes = (json['dislikes'] as num?)?.toInt() ?? 0;
    }

    final rawTags = json['tags'];
    final parsedTags = rawTags is List
        ? rawTags.map((tag) => tag.toString()).where((t) => t.isNotEmpty).toList()
        : <String>[];

    return PostModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: (json['title'] as String?) ?? '',
      body: (json['body'] as String?) ?? '',
      tags: parsedTags,
      likes: parsedLikes,
      dislikes: parsedDislikes,
      views: (json['views'] as num?)?.toInt() ?? 0,
      userId: (json['userId'] as num?)?.toInt() ?? 0,
      isLocal: (json['isLocal'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'body': body,
      'tags': tags,
      'reactions': {
        'likes': likes,
        'dislikes': dislikes,
      },
      'views': views,
      'userId': userId,
      'isLocal': isLocal,
    };
  }

  PostModel copyWith({
    int? id,
    String? title,
    String? body,
    List<String>? tags,
    int? likes,
    int? dislikes,
    int? views,
    int? userId,
    bool? isLocal,
  }) {
    return PostModel(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      tags: tags ?? this.tags,
      likes: likes ?? this.likes,
      dislikes: dislikes ?? this.dislikes,
      views: views ?? this.views,
      userId: userId ?? this.userId,
      isLocal: isLocal ?? this.isLocal,
    );
  }
}