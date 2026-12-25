import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_companion/data/models/related_hadith.dart';
import 'package:quran_companion/services/gemini_service.dart';
import 'package:quran_companion/services/settings_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('GeminiService Configuration and Fallback Tests', () {
    late SettingsService settingsService;
    late GeminiService geminiService;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      settingsService = SettingsService(prefs);
      geminiService = GeminiService(settingsService, enableDemoDelay: false);
    });

    test('correctly identifies when API key is missing or placeholder', () {
      expect(geminiService.isConfigured, isFalse);

      settingsService.setCustomApiKey('your_gemini_api_key_here');
      expect(geminiService.isConfigured, isFalse);

      settingsService.setCustomApiKey('AIzaSyValidDummyKey123');
      expect(geminiService.isConfigured, isTrue);
    });

    test('returns demonstration passage identification when API key is not configured', () async {
      // API key is not configured
      expect(geminiService.isConfigured, isFalse);

      final dummyBytes = Uint8List.fromList([1, 2, 3, 4, 5]);
      final result = await geminiService.identifyPassageFromImage(dummyBytes);

      expect(result.identified, isTrue);
      expect(result.surahName, equals('Al-Kahf'));
      expect(result.surahNumber, equals(18));
      expect(result.startVerse, equals(1));
      expect(result.endVerse, equals(10));
      expect(result.needsUserConfirmation, isTrue);
      expect(result.uncertainties.first, contains('Demonstration mode'));
    });

    test('returns demonstration explanation when API key is not configured', () async {
      expect(geminiService.isConfigured, isFalse);

      final explanation = await geminiService.generateExplanation(
        surahNumber: 18,
        surahName: 'Al-Kahf',
        startVerse: 1,
        endVerse: 10,
      );

      expect(explanation.surahNumber, equals(18));
      expect(explanation.surahName, equals('Al-Kahf'));
      expect(explanation.startVerse, equals(1));
      expect(explanation.endVerse, equals(10));
      expect(explanation.simpleExplanation.isNotEmpty, isTrue);
      expect(explanation.historicalContext.classification, equals('Makki'));
      expect(explanation.relatedStories.isNotEmpty, isTrue);
      expect(explanation.lessons.isNotEmpty, isTrue);
      expect(explanation.scholarlyInterpretations.isNotEmpty, isTrue);
      expect(explanation.spiritualReflections.isNotEmpty, isTrue);
    });

    test('returns contextual answers in Q&A demo mode', () async {
      final explanation = await geminiService.generateExplanation(
        surahNumber: 18,
        surahName: 'Al-Kahf',
        startVerse: 1,
        endVerse: 10,
      );

      final simpleAnswer = await geminiService.askQuestionAboutPassage(
        explanation: explanation,
        userQuestion: 'Explain this in simpler words please',
      );
      expect(simpleAnswer.toLowerCase(), contains('simple'));

      final lessonAnswer = await geminiService.askQuestionAboutPassage(
        explanation: explanation,
        userQuestion: 'What practical lesson can I apply today?',
      );
      expect(lessonAnswer.toLowerCase(), contains('lesson'));
    });

    test('persists and retrieves selected Gemini model', () async {
      expect(geminiService.selectedModel, equals(SettingsService.defaultGeminiModel));

      await settingsService.setGeminiModel('gemini-2.5-pro');
      expect(geminiService.selectedModel, equals('gemini-2.5-pro'));
      expect(settingsService.getSavedGeminiModel(), equals('gemini-2.5-pro'));
    });

    test('parseModelsFromJson filters to generateContent Gemini models without hardcoding', () {
      final sampleResponse = {
        'models': [
          {
            'name': 'models/gemini-2.5-flash',
            'displayName': 'Gemini 2.5 Flash',
            'description': 'Fast multimodal model',
            'supportedGenerationMethods': ['generateContent', 'countTokens'],
          },
          {
            'name': 'models/gemini-2.5-pro',
            'displayName': 'Gemini 2.5 Pro',
            'description': 'Reasoning model',
            'supportedGenerationMethods': ['generateContent'],
          },
          {
            'name': 'models/text-embedding-004',
            'displayName': 'Text Embedding 004',
            'supportedGenerationMethods': ['embedContent'],
          },
          {
            'name': 'models/gemini-2.5-flash-preview-tts',
            'displayName': 'Gemini TTS',
            'supportedGenerationMethods': ['generateContent'],
          },
          {
            'name': 'models/imagen-3.0-generate-002',
            'displayName': 'Imagen 3',
            'supportedGenerationMethods': ['predict'],
          },
        ],
      };

      final parsed = GeminiService.parseModelsFromJson(sampleResponse);
      expect(parsed.length, equals(2));
      expect(parsed.map((m) => m.id), containsAll(['gemini-2.5-flash', 'gemini-2.5-pro']));
      expect(parsed.first.displayName, equals('Gemini 2.5 Flash'));
    });

    test('classifyModelError detects high demand, rate limits, and unavailable models', () {
      final highDemand = GeminiService.classifyModelError(
        Exception('503 This model is currently experiencing high demand. Spikes in demand are usually temporary.'),
      );
      expect(highDemand.status, equals(ModelAvailability.highDemand));
      expect(highDemand.label, equals('High Demand'));

      final rateLimited = GeminiService.classifyModelError(
        Exception('429 RESOURCE_EXHAUSTED: quota exceeded'),
      );
      expect(rateLimited.status, equals(ModelAvailability.rateLimited));
      expect(rateLimited.label, equals('Rate Limited'));

      final unavailable = GeminiService.classifyModelError(
        Exception('404 models/foo is not found'),
      );
      expect(unavailable.status, equals(ModelAvailability.unavailable));
      expect(unavailable.label, equals('Unavailable'));
    });

    test('RelatedHadith.listFromRawString parses JSON and builds Sunnah.com links', () {
      const rawJson = '''
```json
{
  "hadiths": [
    {
      "title": "Virtue of Surah Al-Fatihah",
      "narrator": "Narrated by Abu Sa'id al-Mu'alla (RA)",
      "hadith_text": "I will teach you a Surah which is the greatest Surah in the Quran.",
      "collection": "Sahih al-Bukhari",
      "reference": "Sahih al-Bukhari 5006",
      "relevance": "Directly highlights the status of Al-Fatihah.",
      "reference_url": "https://sunnah.com/search?q=Sahih+al-Bukhari+5006"
    }
  ]
}
```
''';
      final hadiths = RelatedHadith.listFromRawString(rawJson);
      expect(hadiths.length, equals(1));
      expect(hadiths.first.title, equals('Virtue of Surah Al-Fatihah'));
      expect(hadiths.first.reference, equals('Sahih al-Bukhari 5006'));
      expect(hadiths.first.referenceUrl, startsWith('https://sunnah.com/'));
    });

    test('fetchRelatedHadiths returns demo hadiths when API key is not configured', () async {
      final hadiths = await geminiService.fetchRelatedHadiths(
        surahNumber: 1,
        surahName: 'Al-Fatihah',
        startVerse: 1,
        endVerse: 7,
      );
      expect(hadiths.isNotEmpty, isTrue);
      expect(hadiths.first.referenceUrl, startsWith('https://sunnah.com/'));
    });
  });
}
