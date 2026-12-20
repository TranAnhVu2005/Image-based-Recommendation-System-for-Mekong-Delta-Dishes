import 'package:flutter_test/flutter_test.dart';

import 'package:fe/features/recipe/presentation/widgets/cooking_step_timer_card.dart';

void main() {
  group('detectStepDurationSeconds', () {
    test('prefers explicit positive durationMinutes', () {
      expect(
        detectStepDurationSeconds(
          durationMinutes: 12,
          description: 'Kho nhỏ lửa khoảng 20 phút',
        ),
        720,
      );
    });

    test('extracts seconds from Vietnamese step description', () {
      expect(
        detectStepDurationSeconds(
          durationMinutes: null,
          description: 'Đảo nhanh tay trong 5 giây rồi tắt bếp.',
        ),
        5,
      );
      expect(
        detectStepDurationSeconds(
          durationMinutes: 0,
          description: 'Chần qua nước sôi khoảng 5s.',
        ),
        5,
      );
    });

    test('extracts minutes from Vietnamese step description', () {
      expect(
        detectStepDurationSeconds(
          durationMinutes: null,
          description: 'Đậy nắp kho liu riu 15 phút cho thấm gia vị.',
        ),
        900,
      );
      expect(
        detectStepDurationSeconds(
          durationMinutes: 0,
          description: 'Luộc tôm trong 5-7 phút rồi vớt ra.',
        ),
        300,
      );
    });

    test('returns null when step has no duration', () {
      expect(
        detectStepDurationSeconds(
          durationMinutes: null,
          description: 'Rửa sạch nguyên liệu rồi để ráo.',
        ),
        isNull,
      );
    });
  });

  group('formatCountdown', () {
    test('formats seconds to MM:SS cleanly', () {
      expect(formatCountdown(300), '05:00');
      expect(formatCountdown(65), '01:05');
      expect(formatCountdown(5), '00:05');
      expect(formatCountdown(0), '00:00');
      expect(formatCountdown(-5), '00:00');
    });
  });
}
