import 'package:flutter_test/flutter_test.dart';
import 'package:mini_social_network/features/auth/data/user_model.dart';
import 'package:mini_social_network/features/posts/data/comment_model.dart';
import 'package:mini_social_network/features/posts/data/post_model.dart';

void main() {
  group('PostModel serialization', () {
    test('parses DummyJSON post payload and serializes back', () {
      final json = {
        'id': 42,
        'title': 'His mother had always taught him',
        'body': 'His mother had always taught him not to ever think of himself as better than others.',
        'tags': ['history', 'american', 'crime'],
        'reactions': {
          'likes': 192,
          'dislikes': 25,
        },
        'views': 305,
        'userId': 121,
      };

      final post = PostModel.fromJson(json);

      expect(post.id, 42);
      expect(post.title, 'His mother had always taught him');
      expect(post.tags, ['history', 'american', 'crime']);
      expect(post.likes, 192);
      expect(post.dislikes, 25);
      expect(post.views, 305);
      expect(post.userId, 121);

      final roundTrip = PostModel.fromJson(post.toJson());
      expect(roundTrip.id, post.id);
      expect(roundTrip.likes, post.likes);
      expect(roundTrip.dislikes, post.dislikes);
      expect(roundTrip.tags, post.tags);
    });

    test('copyWith updates reaction counts without mutating other fields', () {
      const original = PostModel(
        id: 1,
        title: 'Title',
        body: 'Body text',
        tags: ['flutter'],
        likes: 10,
        dislikes: 2,
        views: 50,
        userId: 5,
      );

      final updated = original.copyWith(likes: 11);

      expect(updated.likes, 11);
      expect(updated.dislikes, 2);
      expect(updated.title, 'Title');
      expect(updated.userId, 5);
    });
  });

  group('CommentModel serialization', () {
    test('parses nested user object and preserves fields on toJson', () {
      final json = {
        'id': 7,
        'body': 'This is some awesome thinking!',
        'postId': 42,
        'likes': 3,
        'user': {
          'id': 105,
          'username': 'emmac',
          'fullName': 'Emma Wilson',
        },
      };

      final comment = CommentModel.fromJson(json);

      expect(comment.id, 7);
      expect(comment.body, 'This is some awesome thinking!');
      expect(comment.postId, 42);
      expect(comment.likes, 3);
      expect(comment.userId, 105);
      expect(comment.username, 'emmac');
      expect(comment.displayName, 'Emma Wilson');

      final serialized = comment.toJson();
      final decoded = CommentModel.fromJson(serialized);
      expect(decoded.displayName, 'Emma Wilson');
      expect(decoded.postId, 42);
    });
  });

  group('UserModel serialization', () {
    test('builds fullName and initials accurately', () {
      final user = UserModel.fromJson(const {
        'id': 1,
        'username': 'maks',
        'email': 'maks@gmail.com',
        'firstName': 'Максим',
        'lastName': 'Кононенко',
        'gender': 'male',
        'image': '',
      });

      expect(user.fullName, 'Максим Кононенко');
      expect(user.initials, 'МК');

      final restored = UserModel.fromJson(user.toJson());
      expect(restored.username, 'maks');
      expect(restored.email, 'maks@gmail.com');
    });
  });
}