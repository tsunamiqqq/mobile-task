class CommentModel {
  final int id;
  final String body;
  final int postId;
  final int likes;
  final int userId;
  final String username;
  final String fullName;

  const CommentModel({
    required this.id,
    required this.body,
    required this.postId,
    required this.likes,
    required this.userId,
    required this.username,
    required this.fullName,
  });

  String get displayName => fullName.trim().isNotEmpty ? fullName : username;

  factory CommentModel.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    int parsedUserId = 0;
    String parsedUsername = 'user';
    String parsedFullName = '';

    if (user is Map<String, dynamic>) {
      parsedUserId = (user['id'] as num?)?.toInt() ?? 0;
      parsedUsername = (user['username'] as String?) ?? 'user';
      parsedFullName = (user['fullName'] as String?) ?? '';
    }

    return CommentModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      body: (json['body'] as String?) ?? '',
      postId: (json['postId'] as num?)?.toInt() ?? 0,
      likes: (json['likes'] as num?)?.toInt() ?? 0,
      userId: parsedUserId,
      username: parsedUsername,
      fullName: parsedFullName,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'body': body,
      'postId': postId,
      'likes': likes,
      'user': {
        'id': userId,
        'username': username,
        'fullName': fullName,
      },
    };
  }
}