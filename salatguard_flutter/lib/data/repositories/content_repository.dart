import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ContentItem {
  final String id;
  final String title;
  final String subtitle;
  final String url;
  final String thumbnailUrl;
  final bool isPremium;

  ContentItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.url,
    required this.thumbnailUrl,
    required this.isPremium,
  });

  factory ContentItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ContentItem(
      id: doc.id,
      title: data['title'] ?? '',
      subtitle: data['subtitle'] ?? '',
      url: data['url'] ?? '',
      thumbnailUrl: data['thumbnailUrl'] ?? '',
      isPremium: data['isPremium'] ?? false,
    );
  }
}

class ContentRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<List<ContentItem>> getEbooksStream() {
    return _firestore.collection('ebooks').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => ContentItem.fromFirestore(doc)).toList();
    });
  }

  Stream<List<ContentItem>> getLiveStreamsStream() {
    return _firestore.collection('livestreams').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => ContentItem.fromFirestore(doc)).toList();
    });
  }
}

final contentRepositoryProvider = Provider<ContentRepository>((ref) => ContentRepository());
