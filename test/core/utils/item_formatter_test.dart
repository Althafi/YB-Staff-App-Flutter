import 'package:flutter_test/flutter_test.dart';
import 'package:yb_staff_app/core/utils/item_formatter.dart';

void main() {
  group('ItemFormatter.formatItemTitle', () {
    test('prefixes size-only item names with category to disambiguate Matras vs Topper', () {
      expect(
        ItemFormatter.formatItemTitle(
          name: 'King (1.8x2m)',
          category: 'Matras',
        ),
        'Matras - King (1.8x2m)',
      );
      expect(
        ItemFormatter.formatItemTitle(
          name: 'King (1.8x2m)',
          category: 'Kasur Pelapis / Topper',
        ),
        'Kasur Pelapis / Topper - King (1.8x2m)',
      );
      expect(
        ItemFormatter.formatItemTitle(
          name: 'All Size',
          category: 'Matras Protektor / Bed Cover / Blanket',
        ),
        'Matras Protektor / Bed Cover / Blanket - All Size',
      );
      expect(
        ItemFormatter.formatItemTitle(
          name: 'Single',
          category: 'Matras',
        ),
        'Matras - Single',
      );
    });

    test('keeps self-descriptive item names unchanged without adding category', () {
      expect(
        ItemFormatter.formatItemTitle(
          name: 'Divan + Headboard King (1.8x2m)',
          category: 'Headboard / Divan',
        ),
        'Divan + Headboard King (1.8x2m)',
      );
      expect(
        ItemFormatter.formatItemTitle(
          name: 'Sofa / Sofabed Panjang 101-150cm',
          category: 'Kursi dan Sofa',
        ),
        'Sofa / Sofabed Panjang 101-150cm',
      );
      expect(
        ItemFormatter.formatItemTitle(
          name: 'Single Stool Max 50cm tanpa sandaran',
          category: 'Kursi dan Sofa',
        ),
        'Single Stool Max 50cm tanpa sandaran',
      );
    });

    test('does not double-prefix when name already includes category or category is empty', () {
      expect(
        ItemFormatter.formatItemTitle(
          name: 'Matras - King (1.8x2m)',
          category: 'Matras',
        ),
        'Matras - King (1.8x2m)',
      );
      expect(
        ItemFormatter.formatItemTitle(
          name: 'King (1.8x2m)',
          category: null,
        ),
        'King (1.8x2m)',
      );
    });
  });
}
