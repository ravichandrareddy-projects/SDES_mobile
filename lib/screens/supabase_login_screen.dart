import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/supabase_config.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';

class SupabaseSession {
  final String uid;
  final String email;
  final String displayName;
  final String provider;
  final String accessToken;
  final String refreshToken;

  const SupabaseSession({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.provider,
    required this.accessToken,
    required this.refreshToken,
  });

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'email': email,
        'displayName': displayName,
        'provider': provider,
        'accessToken': accessToken,
        'refreshToken': refreshToken,
      };

  factory SupabaseSession.fromJson(Map<String, dynamic> json) => SupabaseSession(
        uid: (json['uid'] ?? '').toString(),
        email: (json['email'] ?? '').toString(),
        displayName: (json['displayName'] ?? '').toString(),
        provider: (json['provider'] ?? 'email').toString(),
        accessToken: (json['accessToken'] ?? '').toString(),
        refreshToken: (json['refreshToken'] ?? '').toString(),
      );
}

class SupabaseLoginScreen extends StatefulWidget {
  const SupabaseLoginScreen({super.key});

  static const String _prefsKey = 'sdes_supabase_session_v1';

  static Future<SupabaseSession?> loadSavedSession() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final sess = SupabaseSession.fromJson(map);
      return sess.accessToken.isNotEmpty && sess.email.isNotEmpty ? sess : null;
    } catch (_) {
      return null;
    }
  }

  @override
  State<SupabaseLoginScreen> createState() => _SupabaseLoginScreenState();
}

class _SupabaseLoginScreenState extends State<SupabaseLoginScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _isSignUp = false;
  bool _busy = false;
  String? _error;
  SupabaseSession? _session;

  @override
  void initState() {
    super.initState();
    SupabaseLoginScreen.loadSavedSession().then((s) {
      if (mounted) setState(() => _session = s);
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveSession(SupabaseSession? session) async {
    final prefs = await SharedPreferences.getInstance();
    if (session == null) {
      await prefs.remove(SupabaseLoginScreen._prefsKey);
    } else {
      await prefs.setString(
        SupabaseLoginScreen._prefsKey,
        jsonEncode(session.toJson()),
      );
    }
    if (mounted) setState(() => _session = session);
  }

  Future<void> _signInWithGoogle() async {
    final uri = SDESSupabaseConfig.isConfigured
        ? Uri.parse(
            '${SDESSupabaseConfig.url}/auth/v1/authorize?provider=google&redirect_to=${Uri.encodeComponent(SDESSupabaseConfig.websiteLoginUrl)}',
          )
        : Uri.parse(SDESSupabaseConfig.websiteLoginUrl);

    if (!SDESSupabaseConfig.isConfigured) {
      setState(() => _error =
          'Supabase keys are not configured yet. Add url and anonKey in lib/config/supabase_config.dart.');
      return;
    }

    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      setState(() => _error = 'Could not open browser for Google Sign-In.');
    }
  }

  Future<void> _submitEmailAuth() async {
    if (!SDESSupabaseConfig.isConfigured) {
      setState(() => _error =
          'Supabase keys are not configured yet. Add url and anonKey in lib/config/supabase_config.dart.');
      return;
    }
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    if (email.isEmpty || !email.contains('@') || password.length < 6) {
      setState(() =>
          _error = 'Enter a valid email and password (minimum 6 characters).');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final endpoint = _isSignUp
          ? '${SDESSupabaseConfig.url}/auth/v1/signup'
          : '${SDESSupabaseConfig.url}/auth/v1/token?grant_type=password';

      final body = _isSignUp
          ? {
              'email': email,
              'password': password,
              'data': {
                'full_name': _nameCtrl.text.trim().isEmpty
                    ? email.split('@').first
                    : _nameCtrl.text.trim(),
              },
            }
          : {'email': email, 'password': password};

      final res = await http.post(
        Uri.parse(endpoint),
        headers: {
          'Content-Type': 'application/json',
          'apikey': SDESSupabaseConfig.anonKey,
        },
        body: jsonEncode(body),
      );

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw Exception(
          (data['error_description'] ?? data['msg'] ?? data['error'] ?? 'Login failed').toString(),
        );
      }

      final accessToken = (data['access_token'] ?? '').toString();
      final refreshToken = (data['refresh_token'] ?? '').toString();
      if (accessToken.isEmpty) {
        setState(() {
          _error = 'Account created! Confirm your email from your inbox, then sign in.';
          _isSignUp = false;
        });
        return;
      }

      final user = (data['user'] ?? {}) as Map<String, dynamic>;
      final meta = (user['user_metadata'] ?? {}) as Map<String, dynamic>;
      final sess = SupabaseSession(
        uid: (user['id'] ?? '').toString(),
        email: (user['email'] ?? email).toString(),
        displayName: (meta['full_name'] ?? meta['name'] ?? email.split('@').first).toString(),
        provider: 'email',
        accessToken: accessToken,
        refreshToken: refreshToken,
      );
      await _saveSession(sess);
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final configured = SDESSupabaseConfig.isConfigured;
    return Scaffold(
      backgroundColor: SDESColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'SDOES Account',
          style: SDESFonts.display(size: 19, weight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          GlassCard(
            padding: const EdgeInsets.all(20),
            child: _session != null
                ? Column(
                    children: [
                      const Icon(Icons.verified_user_rounded,
                          size: 46, color: Color(0xFF22C55E)),
                      const SizedBox(height: 12),
                      Text(
                        _session!.displayName,
                        style: SDESFonts.display(size: 20, weight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _session!.email,
                        style: SDESFonts.body(size: 14, color: SDESColors.textMuted),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Signed in via ${_session!.provider} · Free Early Access (v1)',
                        style: SDESFonts.body(size: 12, color: const Color(0xFF16A34A)),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => _saveSession(null),
                          icon: const Icon(Icons.logout_rounded),
                          label: const Text('Sign Out'),
                        ),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Sign in to SDOES V3',
                        style: SDESFonts.display(size: 22, weight: FontWeight.w800),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Continue with Google or Email (Free Early Access — v1)',
                        style: SDESFonts.body(size: 13, color: SDESColors.textMuted),
                        textAlign: TextAlign.center,
                      ),
                      if (!configured) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFBEB),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFF59E0B)),
                          ),
                          child: Text(
                            'Waiting for Supabase keys in lib/config/supabase_config.dart.',
                            style: SDESFonts.body(
                              size: 12,
                              color: const Color(0xFF92400E),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      ElevatedButton.icon(
                        onPressed: _busy ? null : _signInWithGoogle,
                        icon: const Icon(Icons.g_mobiledata_rounded, size: 26),
                        label: const Text('Continue with Google'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Expanded(child: Divider()),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              'OR EMAIL',
                              style: SDESFonts.body(
                                  size: 11, color: SDESColors.textMuted),
                            ),
                          ),
                          const Expanded(child: Divider()),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (_isSignUp) ...[
                        TextField(
                          controller: _nameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Full name',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      TextField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _passwordCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Password (min 6 chars)',
                          prefixIcon: Icon(Icons.lock_outline_rounded),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _error!,
                          style: SDESFonts.body(
                              size: 12.5, color: const Color(0xFFDC2626)),
                        ),
                      ],
                      const SizedBox(height: 14),
                      ElevatedButton(
                        onPressed: _busy ? null : _submitEmailAuth,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor: const Color(0xFF16A34A),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          _busy
                              ? 'Please wait...'
                              : _isSignUp
                                  ? 'Create Free Account'
                                  : 'Sign In with Email',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => setState(() {
                          _isSignUp = !_isSignUp;
                          _error = null;
                        }),
                        child: Text(
                          _isSignUp
                              ? 'Already have an account? Sign in'
                              : 'New here? Create a free account',
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
