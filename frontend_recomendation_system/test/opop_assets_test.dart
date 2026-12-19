import 'package:flutter_test/flutter_test.dart';

import 'package:fe/core/config/app_assets.dart';

void main() {
  group('AppAssets.opopForCookingStep', () {
    test('maps steps 1..5 to exact numbered Opop illustrations', () {
      expect(
        AppAssets.opopForCookingStep(stepNumber: 1, totalSteps: 5),
        AppAssets.opopStep1,
      );
      expect(
        AppAssets.opopForCookingStep(stepNumber: 2, totalSteps: 2),
        AppAssets.opopStep2,
      );
      expect(
        AppAssets.opopForCookingStep(stepNumber: 3, totalSteps: 5),
        AppAssets.opopStep3,
      );
      expect(
        AppAssets.opopForCookingStep(stepNumber: 4, totalSteps: 5),
        AppAssets.opopStep4,
      );
      expect(
        AppAssets.opopForCookingStep(stepNumber: 5, totalSteps: 5),
        AppAssets.opopStep5,
      );
    });

    test('handles recipes with more than 5 steps flexibly', () {
      expect(
        AppAssets.opopForCookingStep(stepNumber: 6, totalSteps: 7),
        AppAssets.opopThinking,
      );
      expect(
        AppAssets.opopForCookingStep(stepNumber: 7, totalSteps: 7),
        AppAssets.opopCelebrate,
      );
    });
  });
}
