import 'package:flutter_test/flutter_test.dart';
import 'package:tatlu_quran/core/quran/mushaf_page_assets.dart';

void main() {
  group('MushafPageAssets', () {
    test('parses page image and ayah hotspot coordinates', () {
      final assets = MushafPageAssets.parse('''
      {
        "edition": "Madinah Hafs",
        "pages": [
          {
            "page": 1,
            "image": "assets/mushaf/pages/page_001.webp",
            "hotspots": [
              {
                "surah": 1,
                "ayah": 1,
                "left": 0.1,
                "top": 0.2,
                "width": 0.8,
                "height": 0.05
              }
            ]
          }
        ]
      }
      ''');

      expect(assets.edition, 'Madinah Hafs');
      expect(assets.isComplete, isFalse);
      expect(assets.page(1)?.hotspots.single.surah, 1);
      expect(assets.page(1)?.hotspots.single.ayah, 1);
    });

    test('rejects image filename that does not match its page number', () {
      expect(
        () => MushafPageAssets.parse('''
        {
          "edition": "Madinah Hafs",
          "pages": [
            {
              "page": 1,
              "image": "assets/mushaf/pages/page_002.webp",
              "hotspots": []
            }
          ]
        }
        '''),
        throwsFormatException,
      );
    });

    test('rejects duplicate page numbers', () {
      expect(
        () => MushafPageAssets.parse('''
        {
          "edition": "Madinah Hafs",
          "pages": [
            {"page": 1, "image": "assets/mushaf/pages/page_001.webp", "hotspots": []},
            {"page": 1, "image": "assets/mushaf/pages/page_001.webp", "hotspots": []}
          ]
        }
        '''),
        throwsFormatException,
      );
    });

    test('rejects page numbers outside the 604-page Mushaf', () {
      expect(
        () => MushafPageAssets.parse('''
        {
          "edition": "Madinah Hafs",
          "pages": [
            {"page": 605, "image": "assets/mushaf/pages/page_605.webp", "hotspots": []}
          ]
        }
        '''),
        throwsFormatException,
      );
    });

    test('rejects invalid hotspot coordinates', () {
      expect(
        () => MushafPageAssets.parse('''
        {
          "edition": "Madinah Hafs",
          "pages": [
            {
              "page": 1,
              "image": "assets/mushaf/pages/page_001.webp",
              "hotspots": [
                {"surah": 1, "ayah": 1, "left": 0.9, "top": 0.2, "width": 0.5, "height": 0.05}
              ]
            }
          ]
        }
        '''),
        throwsFormatException,
      );
    });
  });
}
