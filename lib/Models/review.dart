import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class Review {
  final String userId;
  final double rating;
  final String comment;
  final DateTime createdAt;
  final bool isAnonymous;

  Review({
    required this.userId,
    required this.rating,
    required this.comment,
    required this.createdAt,
    this.isAnonymous = true,
  });

  factory Review.fromMap(Map<String, dynamic> data) {
    return Review(
      userId: (data['userId'] is String) ? data['userId'] : '',
      comment: (data['comment'] is String) ? data['comment'] : '',
      isAnonymous: (data['isAnonymous'] is bool) ? data['isAnonymous'] : true,
      rating: (data['rating'] is num)
          ? (data['rating'] as num).toDouble()
          : 0.0,
      createdAt: _parseDate(data['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'comment': comment,
      'isAnonymous': isAnonymous,
      'rating': rating,
      'createdAt': createdAt,
    };
  }
}

class ReviewWithUser {
  final Review review;
  final String userName;
  final String userImage;

  ReviewWithUser({
    required this.review,
    required this.userName,
    required this.userImage,
  });

  factory ReviewWithUser.fromMap(Map<String, dynamic> data) {
    return ReviewWithUser(
      review: Review.fromMap(data['review'] as Map<String, dynamic>),
      userName: data['userName'] ?? '',
      userImage: data['userImage'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'review': review.toMap(),
      'userName': userName,
      'userImage': userImage,
    };
  }
}

Future<List<ReviewWithUser>> getReviewWithUserInfo(List<Review> reviews) async {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  final filteredReviews = reviews
      .where((r) => r.comment.trim().isNotEmpty)
      .toList();

  final futures = filteredReviews.map((review) async {
    if (!review.isAnonymous) {
      try {
        final userDoc = await firestore
            .collection("users")
            .doc(review.userId)
            .get();
        final userData = userDoc.data();
        if (userData != null) {
          final userImage =
              (userData['settings'] != null &&
                  userData['settings']['profileUrl'] != null)
              ? userData['settings']['profileUrl']
              : '';

          return ReviewWithUser(
            review: review,
            userName: userData['name'] ?? 'Utilisateur',
            userImage: userImage,
          );
        }
      } catch (e) {
        debugPrint(
          "Erreur lors de la récupération de l'utilisateur ${review.userId}: $e",
        );
      }
    }

    return ReviewWithUser(
      review: review,
      userName: 'Utilisateur',
      userImage: '',
    );
  });

  final allReviews = await Future.wait(futures);

  allReviews.sort((a, b) => b.review.createdAt.compareTo(a.review.createdAt));

  return allReviews;
}

DateTime _parseDate(dynamic value) {
  if (value == null) return DateTime.now();

  if (value is Timestamp) return value.toDate();

  if (value is String) {
    try {
      return DateTime.parse(value);
    } catch (_) {
      return DateTime.now();
    }
  }

  return DateTime.now();
}
