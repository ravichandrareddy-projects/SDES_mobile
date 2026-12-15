import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../tutorials/mobile_tutorials.dart';

class TutorialProvider extends ChangeNotifier {
  static const String _prefsKey = 'sdes_mobile_tutorials_v1';

  bool _welcomeCompleted = false;
  Set<String> _completedFlows = {};
  Set<int> _seenContextualTabs = {};
  String? _pausedFlowId;
  int _pausedStepIndex = 0;

  String? _activeFlowId;
  int _stepIndex = 0;
  MobileContextualPrompt? _contextualPrompt;

  final Map<String, GlobalKey> _targetKeys = {};
  void Function(int tabIndex)? _tabSwitcher;
  int _currentTab = 0;
  Timer? _welcomeTimer;
  Timer? _actionTimer;

  bool get welcomeCompleted => _welcomeCompleted;
  Set<String> get completedFlows => _completedFlows;
  String? get pausedFlowId => _pausedFlowId;
  int get pausedStepIndex => _pausedStepIndex;
  MobileContextualPrompt? get contextualPrompt => _contextualPrompt;

  MobileTutorialFlow? get activeFlow {
    if (_activeFlowId == null) return null;
    for (final f in kMobileTutorialFlows) {
      if (f.id == _activeFlowId) return f;
    }
    return null;
  }

  MobileTutorialStep? get activeStep {
    final flow = activeFlow;
    if (flow == null || _stepIndex < 0 || _stepIndex >= flow.steps.length) return null;
    return flow.steps[_stepIndex];
  }

  int get stepIndex => _stepIndex;
  bool get isTourActive => activeFlow != null && activeStep != null;

  GlobalKey keyFor(String id) {
    return _targetKeys.putIfAbsent(id, () => GlobalKey(debugLabel: 'tour_$id'));
  }

  void attachTabSwitcher(void Function(int tabIndex)? fn) {
    _tabSwitcher = fn;
    if (fn == null) {
      cancelPendingTimers();
    }
  }

  void cancelPendingTimers() {
    _welcomeTimer?.cancel();
    _welcomeTimer = null;
    _actionTimer?.cancel();
    _actionTimer = null;
  }

  @override
  void dispose() {
    cancelPendingTimers();
    super.dispose();
  }

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _welcomeCompleted = decoded['welcomeCompleted'] == true;
        _completedFlows = Set<String>.from((decoded['completedFlows'] as List?) ?? const []);
        _seenContextualTabs = Set<int>.from(
          ((decoded['seenContextualTabs'] as List?) ?? const []).map((e) => (e as num).toInt()),
        );
        _pausedFlowId = decoded['pausedFlowId'] as String?;
        _pausedStepIndex = (decoded['pausedStepIndex'] as num?)?.toInt() ?? 0;
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefsKey,
        jsonEncode({
          'welcomeCompleted': _welcomeCompleted,
          'completedFlows': _completedFlows.toList(),
          'seenContextualTabs': _seenContextualTabs.toList(),
          'pausedFlowId': _pausedFlowId,
          'pausedStepIndex': _pausedStepIndex,
        }),
      );
    } catch (_) {}
  }

  void maybeStartWelcomeOnFirstLaunch() {
    if (_welcomeCompleted || _activeFlowId != null) return;
    _welcomeTimer?.cancel();
    _welcomeTimer = Timer(const Duration(milliseconds: 450), () {
      _welcomeTimer = null;
      if (_welcomeCompleted || _activeFlowId != null) return;
      startFlow('welcome', startIndex: 0);
    });
  }

  void startFlow(String flowId, {int startIndex = 0}) {
    MobileTutorialFlow? found;
    for (final f in kMobileTutorialFlows) {
      if (f.id == flowId) {
        found = f;
        break;
      }
    }
    if (found == null || found.steps.isEmpty) return;

    _contextualPrompt = null;
    _activeFlowId = found.id;
    _stepIndex = startIndex.clamp(0, found.steps.length - 1);
    _syncTabToCurrentStep();
    notifyListeners();
  }

  void resumePausedTour() {
    if (_pausedFlowId == null) return;
    startFlow(_pausedFlowId!, startIndex: _pausedStepIndex);
  }

  void nextStep() {
    final flow = activeFlow;
    if (flow == null) return;
    if (_stepIndex + 1 >= flow.steps.length) {
      finishTour();
    } else {
      _stepIndex += 1;
      _syncTabToCurrentStep();
      notifyListeners();
    }
  }

  void prevStep() {
    if (activeFlow == null || _stepIndex <= 0) return;
    _stepIndex -= 1;
    _syncTabToCurrentStep();
    notifyListeners();
  }

  void skipTour() {
    if (_activeFlowId != null) {
      if (_activeFlowId == 'welcome') {
        _welcomeCompleted = true;
      }
      _pausedFlowId = _activeFlowId;
      _pausedStepIndex = _stepIndex;
      _persist();
    }
    _activeFlowId = null;
    _stepIndex = 0;
    notifyListeners();
  }

  void finishTour() {
    if (_activeFlowId != null) {
      if (_activeFlowId == 'welcome') {
        _welcomeCompleted = true;
      }
      _completedFlows = {..._completedFlows, _activeFlowId!};
      if (_pausedFlowId == _activeFlowId) {
        _pausedFlowId = null;
        _pausedStepIndex = 0;
      }
      _persist();
    }
    _activeFlowId = null;
    _stepIndex = 0;
    notifyListeners();
  }

  void onTabChanged(int index) {
    _currentTab = index;
    if (isTourActive) return;

    final prompt = kMobileContextualPrompts[index];
    if (prompt == null ||
        _seenContextualTabs.contains(index) ||
        _completedFlows.contains(prompt.flowId)) {
      if (_contextualPrompt != null) {
        _contextualPrompt = null;
        notifyListeners();
      }
      return;
    }

    _contextualPrompt = prompt;
    notifyListeners();
  }

  void dismissContextualPrompt({bool startSuggestedTour = false}) {
    final prompt = _contextualPrompt;
    if (prompt == null) return;
    _seenContextualTabs = {..._seenContextualTabs, prompt.tabIndex};
    _contextualPrompt = null;
    _persist();
    if (startSuggestedTour) {
      startFlow(prompt.flowId, startIndex: 0);
    } else {
      notifyListeners();
    }
  }

  void notifyAction(String actionId) {
    final step = activeStep;
    if (step == null || step.actionId != actionId) return;
    _actionTimer?.cancel();
    _actionTimer = Timer(const Duration(milliseconds: 300), () {
      _actionTimer = null;
      if (isTourActive && activeStep?.id == step.id) {
        nextStep();
      }
    });
  }

  void resetAll() {
    _welcomeCompleted = false;
    _completedFlows = {};
    _seenContextualTabs = {};
    _pausedFlowId = null;
    _pausedStepIndex = 0;
    _activeFlowId = null;
    _stepIndex = 0;
    _contextualPrompt = null;
    _persist();
    notifyListeners();
  }

  void _syncTabToCurrentStep() {
    final desiredTab = activeStep?.tabIndex;
    if (desiredTab != null && desiredTab != _currentTab && _tabSwitcher != null) {
      _currentTab = desiredTab;
      _tabSwitcher!(desiredTab);
    }
  }
}
