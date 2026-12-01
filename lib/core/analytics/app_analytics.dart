import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class AppAnalytics {
  const AppAnalytics(this.firebaseAnalytics);

  final FirebaseAnalytics firebaseAnalytics;

  Future<void> logCategorySelected(String? categoryId) {
    final id = categoryId == null ? 'all' : _normalizeCategoryId(categoryId);
    return _log('category_selected', {
      'category_id': id,
      'tag': 'category:$id',
    });
  }

  Future<void> logSearch(String query) {
    final trimmedQuery = query.trim();
    if (trimmedQuery.isEmpty) return Future<void>.value();

    return _log('search_submitted', {
      'query_length': trimmedQuery.length,
      'tag': 'search',
    });
  }

  Future<void> logFavoriteToggled({
    required String idiomId,
    required String categoryId,
    required bool isFavorite,
  }) {
    return _log('favorite_toggled', {
      'idiom_id': idiomId,
      'category_id': _normalizeCategoryId(categoryId),
      'is_favorite': isFavorite,
      'tag': isFavorite ? 'favorite_added' : 'favorite_removed',
    });
  }

  Future<void> logNotification({required String action, String? tag}) {
    final normalizedTag = tag?.trim();
    return _log('notification_$action', {
      'tag': normalizedTag == null || normalizedTag.isEmpty
          ? 'firebase_push'
          : normalizedTag,
    });
  }

  Future<void> _log(String name, Map<String, Object> parameters) async {
    try {
      await firebaseAnalytics.logEvent(name: name, parameters: parameters);
    } on FirebaseException catch (error) {
      debugPrint('Analytics event "$name" failed: ${error.message}');
    } on PlatformException catch (error) {
      debugPrint('Analytics event "$name" failed: ${error.message}');
    }
  }

  String _normalizeCategoryId(String value) {
    return value.trim().toLowerCase().replaceAll(RegExp(r'[\s-]+'), '_');
  }
}
