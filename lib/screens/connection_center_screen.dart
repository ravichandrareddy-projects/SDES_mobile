import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/app_state.dart';
import '../providers/schedule_provider.dart';
import '../providers/cloud_auth_provider.dart';
import '../config/firebase_config.dart';
import '../services/desktop_sync_service.dart';

/// Unified Liquid Glass Desktop Sync Hub:
/// - Option 1: Real LAN HTTP pairing (QR Code Scanner or Manual IP + Port + Token)
/// - Option 2: Same-Gmail Firebase Cloud Login (Auto-links Laptop & Verified Android Phone anywhere)
/// - Live Hardware Attestation badge proving genuine physical Android phone
class ConnectionCenterScreen extends StatefulWidget {
  const ConnectionCenterScreen({super.key});

  @override
  State<ConnectionCenterScreen> createState() => _ConnectionCenterScreenState();
}

class _ConnectionCenterScreenState extends State<ConnectionCenterScreen> {
  int _mode = 0; // 0 = QR Scan, 1 = Manual LAN, 2 = Cloud Login
  bool _processingQr = false;
  bool _torchOn = false;
  bool _isSignUp = false;
  bool _showConfigPaste = false;
  String? _statusMsg;
  MobileScannerController? _scanCtrl;

  final TextEditingController _hostCtrl = TextEditingController();
  final TextEditingController _portCtrl = TextEditingController(text: '4721');
  final TextEditingController _tokenCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passCtrl = TextEditingController();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _cfgCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final app = context.read<AppStateProvider>();
    if (app.host.isNotEmpty) _hostCtrl.text = app.host;
    _portCtrl.text = app.port.toString();
    if (app.token.isNotEmpty) _tokenCtrl.text = app.token;
    if (!app.isConnected) {
      _scanCtrl = MobileScannerController();
    }
  }

  @override
  void dispose() {
    _scanCtrl?.dispose();
    _hostCtrl.dispose();
    _portCtrl.dispose();
    _tokenCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _nameCtrl.dispose();
    _cfgCtrl.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_processingQr) return;
    final raw = capture.barcodes.firstOrNull?.rawValue;
    if (raw == null || raw.trim().isEmpty) return;

    final creds = DesktopSyncService.parsePairingPayload(raw);
    if (creds == null) {
      setState(() {
        _statusMsg = 'Unrecognized QR code. Open SDOES Desktop → Mobile Companion to display the pairing QR.';
      });
      return;
    }

    setState(() {
      _processingQr = true;
      _statusMsg = 'Connecting to ${creds.address}…';
    });
    await _scanCtrl?.stop();

    if (!mounted) return;
    final app = context.read<AppStateProvider>();
    final res = await app.pairAndConnect(creds);
    if (!mounted) return;

    if (res.ok) {
      setState(() {
        _processingQr = false;
        _statusMsg = null;
        _hostCtrl.text = creds.host;
        _portCtrl.text = creds.port.toString();
        _tokenCtrl.text = creds.token;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Paired with ${app.desktopName} (${app.serverIp})!'),
          backgroundColor: SDESColors.emerald,
        ),
      );
    } else {
      setState(() {
        _processingQr = false;
        _statusMsg = res.error ?? 'Could not connect to Desktop.';
      });
      await _scanCtrl?.start();
    }
  }

  Future<void> _connectManual() async {
    var rawHost = _hostCtrl.text.trim();
    var port = int.tryParse(_portCtrl.text.trim()) ?? 4721;
    final token = _tokenCtrl.text.trim();

    if (rawHost.contains(':')) {
      final parts = rawHost.split(':');
      rawHost = parts[0].trim();
      port = int.tryParse(parts[1].trim()) ?? port;
    }

    if (rawHost.isEmpty || token.isEmpty) {
      setState(() {
        _statusMsg = 'Enter both your Desktop LAN IP (e.g. 192.168.1.42) and Pairing Token.';
      });
      return;
    }

    setState(() => _statusMsg = 'Connecting to $rawHost:$port…');
    final app = context.read<AppStateProvider>();
    final res = await app.pairAndConnect(
      DesktopPairingCredentials(host: rawHost, port: port, token: token),
    );
    if (!mounted) return;
    if (res.ok) {
      setState(() => _statusMsg = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Connected to ${app.desktopName}!'),
          backgroundColor: SDESColors.emerald,
        ),
      );
    } else {
      setState(() => _statusMsg = res.error ?? 'Connection failed.');
    }
  }

  Future<void> _submitCloudAuth(CloudAuthProvider cloud) async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    if (email.isEmpty || pass.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid Gmail/email and a password of at least 6 characters.'),
          backgroundColor: SDESColors.amber,
        ),
      );
      return;
    }

    final ok = _isSignUp
        ? await cloud.signUpWithEmail(
            email: email,
            password: pass,
            displayName: _nameCtrl.text.trim(),
          )
        : await cloud.signInWithEmail(email: email, password: pass);

    if (!mounted) return;
    if (ok) {
      _passCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isSignUp
              ? 'Account created & Android hardware verified!'
              : 'Signed in! Auto-syncing with SDOES Desktop…'),
          backgroundColor: SDESColors.emerald,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<AppStateProvider, CloudAuthProvider>(
      builder: (context, app, cloud, _) {
        final anyConnected = app.isConnected || cloud.isCloudDesktopConnected;
        final badgeLabel =
            app.isConnected ? 'LAN LIVE' : (cloud.isCloudDesktopConnected ? 'CLOUD LIVE' : app.syncStatus);

        return Scaffold(
          backgroundColor: SDESColors.bg,
          body: CosmicBackground(
            primaryGlowColor: anyConnected ? SDESColors.emerald : SDESColors.cyan,
            secondaryGlowColor: SDESColors.violet,
            child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                    child: Row(
                      children: [
                        GlassIconButton(
                          icon: Icons.arrow_back_ios_new_rounded,
                          onTap: () => Navigator.pop(context),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Desktop Sync Hub',
                                style: SDESFonts.display(size: 20, weight: FontWeight.w800),
                              ),
                              Text(
                                'Option 1: Wi-Fi LAN  •  Option 2: Cloud Login',
                                style: SDESFonts.body(size: 11, color: SDESColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                        SDESBadge(
                          text: badgeLabel,
                          color: anyConnected ? SDESColors.emerald : SDESColors.amber,
                          pulsing: anyConnected,
                          fontSize: 9,
                        ),
                      ],
                    ),
                  ),

                  // 3-way pill bar always accessible so user can view LAN or Cloud anytime
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: GlassChip(
                            label: 'LAN QR',
                            icon: Icons.qr_code_scanner_rounded,
                            selected: _mode == 0,
                            accent: SDESColors.cyanLight,
                            onTap: () {
                              if (!app.isConnected) {
                                _scanCtrl ??= MobileScannerController();
                              }
                              setState(() => _mode = 0);
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GlassChip(
                            label: 'Manual IP',
                            icon: Icons.lan_rounded,
                            selected: _mode == 1,
                            accent: SDESColors.violetLight,
                            onTap: () => setState(() => _mode = 1),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GlassChip(
                            label: 'Cloud Login',
                            icon: Icons.cloud_sync_rounded,
                            selected: _mode == 2,
                            accent: SDESColors.emerald,
                            onTap: () => setState(() => _mode = 2),
                          ),
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: _mode == 2
                        ? _buildCloudTab(app, cloud)
                        : (app.isConnected ? _buildConnectedView(app, cloud) : _buildLanPairingView(app)),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  bool _sending = false;
  Future<void> _sendPlan(AppStateProvider app) async {
    if (_sending || !app.isConnected) return;
    final schedule = context.read<ScheduleProvider>();
    final credentials = app.credentials;
    if (credentials == null) return;
    final blocks = schedule.pendingForLaptop(DateTime.now());
    if (blocks.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('No new sessions to send for today.')));
      return;
    }
    final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
                title: const Text('Add to laptop?'),
                content: SingleChildScrollView(
                    child: Text(
                        'Send these upcoming sessions and their allowed resources to ${app.desktopName}? Existing laptop sessions stay in place.\n\n' +
                            blocks.map((b) => '${b.startTime}   ${b.title}').join('\n'))),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                  FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Send'))
                ]));
    if (!mounted ||
        ok != true ||
        !app.isConnected ||
        credentials.token != app.token ||
        credentials.address != app.serverIp) return;
    setState(() => _sending = true);
    final remaining = schedule.pendingForLaptop(DateTime.now()).where(blocks.contains).toList();
    if (remaining.isEmpty) {
      setState(() => _sending = false);
      return;
    }
    final result = await DesktopSyncService.pushAiScheduleToDesktop(
        credentials, remaining.map((b) => b.desktopPayload()).toList(),
        replaceToday: false);
    if (!mounted) return;
    if (result.snapshot != null && app.isConnected && credentials.token == app.token) {
      await schedule.syncDesktop(result.snapshot!);
    }
    if (!mounted) return;
    setState(() => _sending = false);
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.ok ? 'Sent to laptop' : result.error ?? 'Unable to send.')));
  }

  Widget _buildConnectedView(AppStateProvider app, CloudAuthProvider cloud) {
    final lastSync = app.lastSyncAt;
    final agoText = lastSync == null ? 'Just now' : '${DateTime.now().difference(lastSync).inSeconds}s ago';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        GlassCard(
          padding: const EdgeInsets.all(22),
          borderColor: SDESColors.emerald.withOpacity(0.55),
          glowColor: SDESColors.emerald,
          child: Column(
            children: [
              Container(
                width: 74,
                height: 74,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [SDESColors.emerald, SDESColors.cyan],
                  ),
                  boxShadow: [
                    BoxShadow(color: SDESColors.emerald.withOpacity(0.45), blurRadius: 24),
                  ],
                ),
                child: const Icon(Icons.desktop_windows_rounded, color: Colors.white, size: 34),
              ),
              const SizedBox(height: 16),
              Text(app.desktopName, style: SDESFonts.display(size: 22, weight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                app.serverIp,
                style: SDESFonts.mono(size: 13, color: SDESColors.emerald, weight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Text(
                'Live 5s LAN heartbeat active • Last synced $agoText',
                style: SDESFonts.body(size: 12, color: SDESColors.textMuted),
              ),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                  onPressed: _sending ? null : () => _sendPlan(app),
                  icon: const Icon(Icons.send_rounded),
                  label: Text(_sending ? 'Sending…' : 'Send today’s plan to laptop')),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: SDESButton(
                      label: app.isSyncing ? 'SYNCING…' : 'SYNC NOW',
                      icon: Icons.sync_rounded,
                      isSmall: true,
                      gradient: const [SDESColors.emerald, SDESColors.cyan],
                      onTap: app.isSyncing
                          ? null
                          : () async {
                              final r = await app.syncNow();
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    r.ok ? 'Synced with ${app.desktopName}!' : (r.error ?? 'Sync failed'),
                                  ),
                                ),
                              );
                            },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SDESButton(
                      label: 'DISCONNECT',
                      icon: Icons.link_off_rounded,
                      isSmall: true,
                      isOutlined: true,
                      gradient: const [SDESColors.crimson, SDESColors.rose],
                      onTap: () async {
                        final schedule = context.read<ScheduleProvider>();
                        await app.disconnect();
                        await schedule.clearDesktop();
                        if (!mounted) return;
                        _scanCtrl ??= MobileScannerController();
                        setState(() {});
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _buildHardwareAttestationCard(cloud),
      ],
    );
  }

  Widget _buildLanPairingView(AppStateProvider app) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        if (_statusMsg != null || app.lastError != null) ...[
          GlassCard(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            borderColor: SDESColors.amber.withOpacity(0.45),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded, color: SDESColors.amber, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _statusMsg ?? app.lastError!,
                    style: SDESFonts.body(size: 12, color: SDESColors.amber, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (_mode == 0) ...[
          GlassCard(
            padding: const EdgeInsets.all(12),
            borderRadius: 24,
            child: Column(
              children: [
                SizedBox(
                  height: 280,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (_scanCtrl != null) MobileScanner(controller: _scanCtrl!, onDetect: _onDetect),
                        Center(
                          child: Container(
                            width: 190,
                            height: 190,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: SDESColors.cyanLight, width: 2.5),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 12,
                          top: 12,
                          child: GlassIconButton(
                            icon: _torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                            iconColor: _torchOn ? SDESColors.amber : Colors.white,
                            onTap: () async {
                              await _scanCtrl?.toggleTorch();
                              setState(() => _torchOn = !_torchOn);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Point at the QR code in SDOES Desktop → Mobile Companion',
                  textAlign: TextAlign.center,
                  style: SDESFonts.body(size: 13, color: SDESColors.textSecondary),
                ),
                const SizedBox(height: 4),
                Text(
                  'Both laptop and phone must be on the same Wi-Fi network (or use Cloud Login).',
                  textAlign: TextAlign.center,
                  style: SDESFonts.body(size: 11, color: SDESColors.textMuted),
                ),
              ],
            ),
          ),
        ] else ...[
          GlassCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'MANUAL LAN CONNECTION',
                  style: SDESFonts.mono(size: 10, color: SDESColors.violetLight, letterSpacing: 1.3),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _hostCtrl,
                  keyboardType: TextInputType.url,
                  style: SDESFonts.mono(size: 14, color: SDESColors.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Desktop LAN IP Address',
                    hintText: 'e.g. 192.168.1.42',
                    prefixIcon: Icon(Icons.wifi_rounded, color: SDESColors.cyanLight, size: 18),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _portCtrl,
                  keyboardType: TextInputType.number,
                  style: SDESFonts.mono(size: 14, color: SDESColors.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Port',
                    hintText: '4721',
                    prefixIcon: Icon(Icons.router_rounded, color: SDESColors.textMuted, size: 18),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _tokenCtrl,
                  style: SDESFonts.mono(size: 13, color: SDESColors.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Pairing Token (from Desktop modal)',
                    hintText: 'Paste pairing token',
                    prefixIcon: Icon(Icons.key_rounded, color: SDESColors.violetLight, size: 18),
                  ),
                ),
                const SizedBox(height: 18),
                SDESButton(
                  label: app.isSyncing ? 'CONNECTING…' : 'CONNECT & SYNC',
                  icon: Icons.link_rounded,
                  onTap: app.isSyncing ? null : _connectManual,
                ),
              ],
            ),
          ),
        ],
        if (app.isPaired && !app.isConnected) ...[
          const SizedBox(height: 14),
          SDESButton(
            label: 'RETRY SAVED PC (${app.serverIp})',
            icon: Icons.refresh_rounded,
            isOutlined: true,
            onTap: app.isSyncing ? null : () => app.syncNow(),
          ),
        ],
      ],
    );
  }

  Widget _buildHardwareAttestationCard(CloudAuthProvider cloud) {
    final att = cloud.attestation;
    final verified = att?.verified ?? false;
    return GlassCard(
      padding: const EdgeInsets.all(16),
      borderColor: (verified ? SDESColors.emerald : SDESColors.amber).withOpacity(0.42),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: (verified ? SDESColors.emerald : SDESColors.amber).withOpacity(0.16),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: (verified ? SDESColors.emerald : SDESColors.amber).withOpacity(0.45),
              ),
            ),
            child: Icon(
              verified ? Icons.verified_user_rounded : Icons.phonelink_erase_rounded,
              color: verified ? SDESColors.emerald : SDESColors.amber,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  att?.displayName ?? 'Checking Android hardware…',
                  style: SDESFonts.body(size: 14, weight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  att?.summaryLabel ?? 'Verifying physical mobile device',
                  style: SDESFonts.mono(
                    size: 10.5,
                    color: verified ? SDESColors.emerald : SDESColors.amber,
                    weight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  att != null
                      ? 'Android API ${att.sdkInt} • Physical: ${att.isPhysicalDevice ? "Yes" : "No"} • Touchscreen: ${att.hasTouchscreen ? "Yes" : "No"}'
                      : 'Anti-spoof hardware attestation active.',
                  style: SDESFonts.body(size: 11, color: SDESColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCloudTab(AppStateProvider app, CloudAuthProvider cloud) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        _buildHardwareAttestationCard(cloud),
        const SizedBox(height: 14),
        if (!cloud.isConfigured) ...[
          GlassCard(
            padding: const EdgeInsets.all(18),
            borderColor: SDESColors.amber.withOpacity(0.45),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.vpn_key_rounded, color: SDESColors.amber, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Firebase Keys Needed Once',
                        style: SDESFonts.display(size: 15, weight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Paste your Firebase Web App keys into your desktop master file:',
                  style: SDESFonts.body(size: 12, color: SDESColors.textSecondary),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: SDESColors.cardBorder),
                  ),
                  child: Text(
                    SDESFirebaseConfigStore.masterConfigHintPath,
                    style: SDESFonts.mono(size: 11, color: SDESColors.cyanLight),
                  ),
                ),
                const SizedBox(height: 10),
                SDESButton(
                  label: _showConfigPaste ? 'HIDE CONFIG PASTE' : 'OR PASTE FIREBASE CONFIG HERE',
                  icon: Icons.content_paste_rounded,
                  isSmall: true,
                  isOutlined: true,
                  onTap: () => setState(() => _showConfigPaste = !_showConfigPaste),
                ),
                if (_showConfigPaste) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _cfgCtrl,
                    maxLines: 5,
                    style: SDESFonts.mono(size: 11, color: SDESColors.textPrimary),
                    decoration: const InputDecoration(
                      hintText: 'Paste Firebase JSON or JS snippet with apiKey & projectId…',
                    ),
                  ),
                  const SizedBox(height: 10),
                  SDESButton(
                    label: 'ACTIVATE FIREBASE',
                    icon: Icons.bolt_rounded,
                    isSmall: true,
                    onTap: () async {
                      final ok = await cloud.saveConfigSnippet(_cfgCtrl.text);
                      if (!mounted) return;
                      if (ok) {
                        _cfgCtrl.clear();
                        setState(() => _showConfigPaste = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Firebase activated (${cloud.config.projectId})!'),
                            backgroundColor: SDESColors.emerald,
                          ),
                        );
                      }
                    },
                  ),
                ],
              ],
            ),
          ),
        ] else if (!cloud.isSignedIn) ...[
          GlassCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SAME-GMAIL CLOUD PAIRING',
                  style: SDESFonts.mono(size: 10, color: SDESColors.emerald, letterSpacing: 1.3),
                ),
                const SizedBox(height: 4),
                Text(
                  'Sign in with the same account on your Laptop and Phone to auto-link across any network.',
                  style: SDESFonts.body(size: 12, color: SDESColors.textMuted),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: GlassChip(
                        label: 'Sign In',
                        selected: !_isSignUp,
                        accent: SDESColors.cyanLight,
                        onTap: () => setState(() => _isSignUp = false),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: GlassChip(
                        label: 'Create Account',
                        selected: _isSignUp,
                        accent: SDESColors.violetLight,
                        onTap: () => setState(() => _isSignUp = true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_isSignUp) ...[
                  TextField(
                    controller: _nameCtrl,
                    style: SDESFonts.body(size: 14, color: SDESColors.textPrimary),
                    decoration: const InputDecoration(
                      labelText: 'Display Name',
                      prefixIcon: Icon(Icons.person_outline_rounded, size: 18),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  style: SDESFonts.body(size: 14, color: SDESColors.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Gmail / Email',
                    prefixIcon: Icon(Icons.mail_outline_rounded, size: 18),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _passCtrl,
                  obscureText: true,
                  style: SDESFonts.body(size: 14, color: SDESColors.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Password (min 6 chars)',
                    prefixIcon: Icon(Icons.lock_outline_rounded, size: 18),
                  ),
                ),
                if (cloud.error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    cloud.error!,
                    style: SDESFonts.body(size: 12, color: SDESColors.crimson),
                  ),
                ],
                const SizedBox(height: 16),
                SDESButton(
                  label: cloud.authLoading
                      ? 'CONNECTING…'
                      : (_isSignUp ? 'CREATE CLOUD ACCOUNT' : 'SIGN IN & AUTO-LINK'),
                  icon: Icons.cloud_done_rounded,
                  onTap: cloud.authLoading ? null : () => _submitCloudAuth(cloud),
                ),
              ],
            ),
          ),
        ] else ...[
          GlassCard(
            padding: const EdgeInsets.all(18),
            borderColor: SDESColors.cyan.withOpacity(0.45),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.account_circle_rounded, color: SDESColors.cyanLight, size: 32),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cloud.user!.displayName,
                            style: SDESFonts.display(size: 16, weight: FontWeight.w800),
                          ),
                          Text(
                            cloud.user!.email,
                            style: SDESFonts.mono(size: 11, color: SDESColors.cyanLight),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => cloud.signOut(),
                      child: Text(
                        'SIGN OUT',
                        style: SDESFonts.mono(size: 10, color: SDESColors.crimson, weight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (cloud.connectedDesktop != null) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: (cloud.connectedDesktop!.online ? SDESColors.emerald : SDESColors.amber)
                          .withOpacity(0.12),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: (cloud.connectedDesktop!.online ? SDESColors.emerald : SDESColors.amber)
                            .withOpacity(0.4),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.laptop_windows_rounded,
                              color: cloud.connectedDesktop!.online ? SDESColors.emerald : SDESColors.amber,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                cloud.connectedDesktop!.deviceName,
                                style: SDESFonts.body(size: 14, weight: FontWeight.w800),
                              ),
                            ),
                            SDESBadge(
                              text: cloud.connectedDesktop!.online ? 'ONLINE' : 'RECENT',
                              color: cloud.connectedDesktop!.online ? SDESColors.emerald : SDESColors.amber,
                              pulsing: cloud.connectedDesktop!.online,
                              fontSize: 9,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Synced ${cloud.connectedDesktop!.desktopInstalledApps.length} Desktop apps • Last seen ${cloud.connectedDesktop!.lastSeenAgoSecs}s ago',
                          style: SDESFonts.body(size: 11.5, color: SDESColors.textSecondary),
                        ),
                        if (cloud.connectedDesktop!.lanIp.isNotEmpty &&
                            cloud.connectedDesktop!.lanToken.isNotEmpty &&
                            !app.isConnected) ...[
                          const SizedBox(height: 10),
                          SDESButton(
                            label: 'ALSO BRIDGE LAN (${cloud.connectedDesktop!.lanIp})',
                            icon: Icons.wifi_rounded,
                            isSmall: true,
                            onTap: () async {
                              final d = cloud.connectedDesktop!;
                              await app.pairAndConnect(
                                DesktopPairingCredentials(
                                  host: d.lanIp,
                                  port: d.lanPort,
                                  token: d.lanToken,
                                  desktopName: d.deviceName,
                                ),
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ] else ...[
                  Text(
                    'Waiting for SDOES Desktop to sign in with ${cloud.user!.email}…',
                    style: SDESFonts.body(size: 12, color: SDESColors.textMuted),
                  ),
                ],
                const SizedBox(height: 12),
                SDESButton(
                  label: cloud.syncing ? 'SYNCING CLOUD…' : 'SYNC CLOUD NOW',
                  icon: Icons.cloud_sync_rounded,
                  isSmall: true,
                  isOutlined: true,
                  onTap: cloud.syncing ? null : () => cloud.syncCloudNow(),
                ),
                if (cloud.error != null) ...[
                  const SizedBox(height: 8),
                  Text(cloud.error!, style: SDESFonts.body(size: 11, color: SDESColors.crimson)),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
