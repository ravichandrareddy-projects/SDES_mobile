import 'package:flutter/foundation.dart';

class AppStateProvider extends ChangeNotifier {
  String _currentDate = '';
  String _greeting = 'Good Morning';
  bool _isSynced = false;
  int _disciplineScore = 0;
  int _streak = 0;
  int _violations = 0;
  String _syncStatus = 'OFFLINE';
  String _serverIp = '';
  bool _isConnected = false;

  String get greeting => _greeting;
  int get disciplineScore => _disciplineScore;
  int get streak => _streak;
  int get violations => _violations;
  String get syncStatus => _syncStatus;
  bool get isConnected => _isConnected;
  String get serverIp => _serverIp;
  bool get isSynced => _isSynced;
  String get currentDate => _currentDate;

  AppStateProvider() {
    _updateGreeting();
    _updateDate();
  }

  void _updateGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) _greeting = 'Good Morning';
    else if (hour < 17) _greeting = 'Good Afternoon';
    else _greeting = 'Good Evening';
  }

  void _updateDate() {
    final now = DateTime.now();
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    _currentDate = '${days[now.weekday - 1]}, ${months[now.month - 1]} ${now.day}';
  }

  void completedSession() {
    _disciplineScore = (_disciplineScore + 5).clamp(0, 100);
    _streak++;
    notifyListeners();
  }

  void setServerIp(String ip) {
    _serverIp = ip;
    notifyListeners();
  }

  void setConnected(bool connected) {
    _isConnected = connected;
    _syncStatus = connected ? 'SYNCED' : 'OFFLINE';
    _isSynced = connected;
    notifyListeners();
  }

  void addViolation() {
    _violations++;
    _disciplineScore = (_disciplineScore - 5).clamp(0, 100);
    notifyListeners();
  }
}
