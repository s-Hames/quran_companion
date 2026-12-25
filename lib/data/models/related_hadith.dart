import 'dart:convert';

class RelatedHadith {
  final String title;
  final String narrator;
  final String hadithText;
  final String collection;
  final String reference;
  final String relevance;
  final String referenceUrl;

  const RelatedHadith({
    required this.title,
    required this.narrator,
    required this.hadithText,
    required this.collection,
    required this.reference,
    required this.relevance,
    required this.referenceUrl,
  });

  factory RelatedHadith.fromJson(Map<String, dynamic> json) {
    final collection = (json['collection'] as String? ?? 'Hadith Collection').trim();
    final reference = (json['reference'] as String? ?? '').trim();
    final rawUrl = (json['reference_url'] as String? ?? '').trim();
    final searchTarget = reference.isNotEmpty ? reference : '$collection ${(json['title'] as String? ?? '').trim()}';
    final fallbackUrl = Uri.https('sunnah.com', '/search', {'q': searchTarget.trim()}).toString();

    return RelatedHadith(
      title: (json['title'] as String? ?? 'Related Hadith').trim(),
      narrator: (json['narrator'] as String? ?? '').trim(),
      hadithText: (json['hadith_text'] as String? ?? '').trim(),
      collection: collection,
      reference: reference.isNotEmpty ? reference : collection,
      relevance: (json['relevance'] as String? ?? '').trim(),
      referenceUrl: rawUrl.startsWith('https://sunnah.com/') ? rawUrl : fallbackUrl,
    );
  }

  static List<RelatedHadith> listFromRawString(String rawText) {
    String cleaned = rawText.trim();
    if (cleaned.startsWith('```json')) {
      cleaned = cleaned.substring(7);
    } else if (cleaned.startsWith('```')) {
      cleaned = cleaned.substring(3);
    }
    if (cleaned.endsWith('```')) {
      cleaned = cleaned.substring(0, cleaned.length - 3);
    }
    cleaned = cleaned.trim();

    final decoded = jsonDecode(cleaned);
    final List<dynamic> items;
    if (decoded is List<dynamic>) {
      items = decoded;
    } else if (decoded is Map<String, dynamic>) {
      items = (decoded['hadiths'] as List<dynamic>?) ?? const [];
    } else {
      items = const [];
    }

    return items
        .whereType<Map<String, dynamic>>()
        .map(RelatedHadith.fromJson)
        .where((h) => h.hadithText.isNotEmpty)
        .toList();
  }
}
