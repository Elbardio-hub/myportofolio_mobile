import 'package:flutter_test/flutter_test.dart';
import 'package:myportofolio_mobile/models/education.dart';

import '../helpers/helpers.dart';

void main() {
  group('Education', () {
    test('fromJson reads snake_case fields from the DRF serializer', () {
      final education = Education.fromJson(educationJson(endedYear: 2028));

      expect(education.id, 'edu-1');
      expect(education.school, 'Universitas Indonesia');
      expect(education.degree, 'S1 Ilmu Komputer');
      expect(education.startedYear, 2024);
      expect(education.endedYear, 2028);
      expect(education.description, 'Fakultas Ilmu Komputer');
      expect(education.isOngoing, isFalse);
      expect(education.starCount, 2);
      expect(education.starredByNames, 'alice, bob');
    });

    test('fromJson falls back to defaults for missing optional fields', () {
      final education = Education.fromJson(const {
        'school': 'SMA Negeri 1',
        'degree': 'SMA',
        'started_year': 2021,
      });

      expect(education.id, isNull);
      expect(education.endedYear, isNull);
      expect(education.description, '');
      expect(education.isOngoing, isFalse);
      expect(education.isStarred, isFalse);
      expect(education.starCount, 0);
      expect(education.starredByNames, '');
    });

    test('toJson sends only writable fields in snake_case', () {
      final education = Education.fromJson(educationJson());

      expect(education.toJson(), {
        'school': 'Universitas Indonesia',
        'degree': 'S1 Ilmu Komputer',
        'started_year': 2024,
        'ended_year': null,
        'description': 'Fakultas Ilmu Komputer',
      });
    });

    test('period shows "Sekarang" while the education is ongoing', () {
      const ongoing = Education(school: 'UI', degree: 'S1', startedYear: 2024);
      const finished = Education(
        school: 'SMA',
        degree: 'SMA',
        startedYear: 2021,
        endedYear: 2024,
      );

      expect(ongoing.period, '2024 - Sekarang');
      expect(finished.period, '2021 - 2024');
    });
  });
}
