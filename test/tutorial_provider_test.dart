import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sdes_companion/providers/tutorial_provider.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('TutorialProvider progresses, skips, resumes, and persists completion', () async {
    final tp = TutorialProvider();
    await tp.init();

    expect(tp.isTourActive, isFalse);
    expect(tp.welcomeCompleted, isFalse);

    tp.startFlow('welcome', startIndex: 0);
    expect(tp.isTourActive, isTrue);
    expect(tp.stepIndex, 0);

    tp.nextStep();
    expect(tp.stepIndex, 1);

    // Skip mid-way saves paused tour and prevents forced welcome replay.
    tp.skipTour();
    expect(tp.isTourActive, isFalse);
    expect(tp.welcomeCompleted, isTrue);
    expect(tp.pausedFlowId, 'welcome');
    expect(tp.pausedStepIndex, 1);

    // Reloading from SharedPreferences preserves pause state.
    final tpReloaded = TutorialProvider();
    await tpReloaded.init();
    expect(tpReloaded.welcomeCompleted, isTrue);
    expect(tpReloaded.pausedFlowId, 'welcome');
    expect(tpReloaded.pausedStepIndex, 1);

    tpReloaded.resumePausedTour();
    expect(tpReloaded.isTourActive, isTrue);
    expect(tpReloaded.stepIndex, 1);

    tpReloaded.finishTour();
    expect(tpReloaded.isTourActive, isFalse);
    expect(tpReloaded.completedFlows.contains('welcome'), isTrue);
    expect(tpReloaded.pausedFlowId, isNull);
  });

  test('TutorialProvider triggers contextual prompt once per tab', () async {
    final tp = TutorialProvider();
    await tp.init();

    tp.onTabChanged(1);
    expect(tp.contextualPrompt?.flowId, 'schedule_and_ai');

    tp.dismissContextualPrompt(startSuggestedTour: false);
    expect(tp.contextualPrompt, isNull);

    // Revisiting same tab does not re-trigger.
    tp.onTabChanged(0);
    tp.onTabChanged(1);
    expect(tp.contextualPrompt, isNull);
  });

  test('TutorialProvider advances interactively on matching actionId', () async {
    final tp = TutorialProvider();
    await tp.init();

    tp.startFlow('schedule_and_ai', startIndex: 0);
    expect(tp.activeStep?.actionId, 'opened_ai_sheet');

    tp.notifyAction('opened_ai_sheet');
    await Future.delayed(const Duration(milliseconds: 350));
    expect(tp.stepIndex, 1);
  });
}
