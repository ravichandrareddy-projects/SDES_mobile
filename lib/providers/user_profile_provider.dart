import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserProfileProvider extends ChangeNotifier {
  String _name = '';
  int _age = 0;
  String _goal = '';
  bool _isLoaded = false;

  String get name => _name.isEmpty ? 'Warrior' : _name;
  int get age => _age;
  String get goal => _goal;
  bool get isLoaded => _isLoaded;
  String get initials {
    if (_name.isEmpty) return 'S';
    final parts = _name.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return _name[0].toUpperCase();
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _name = prefs.getString('user_name') ?? '';
    _age = prefs.getInt('user_age') ?? 0;
    _goal = prefs.getString('user_goal') ?? '';
    _isLoaded = true;
    notifyListeners();
  }

  Future<void> setName(String v) async {
    _name = v.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_name', _name);
    notifyListeners();
  }

  Future<void> setAge(int v) async {
    _age = v;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('user_age', v);
    notifyListeners();
  }

  Future<void> setGoal(String v) async {
    _goal = v.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_goal', _goal);
    notifyListeners();
  }
}
