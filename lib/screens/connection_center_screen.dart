import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/app_state.dart';
import '../services/desktop_sync_service.dart';

/// Unified Liquid Glass Desktop Sync Hub:
/// - Real LAN HTTP verification + persistent pairing credentials
/// - QR Code Scanner (with torch toggle & curved glass reticle)
/// - Manual IP + Port + Token entry
/// - Live Connected Dashboard (Sync Now, Last Synced, Disconnect)
class ConnectionCenterScreen extends StatefulWidget {
  const ConnectionCenterScreen({super.key});

  @override
  State<ConnectionCenterScreen> createState() => _ConnectionCenterScreenState();
}

class _ConnectionCenterScreenState extends State<ConnectionCenterScreen> {
  int _mode = 0; // 0 = QR Scan, 1 = Manual Entry
  bool _processingQr = false;
  bool _torchOn = false;
  String? _statusMsg;
  MobileScannerController? _scanCtrl;

  final TextEditingController _hostCtrl = TextEditingController();
  final TextEditingController _portCtrl = TextEditingController(text: '4721');
  final TextEditingController _tokenCtrl = TextEditingController();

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
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_processingQr) return;
    final raw = capture.barcodes.firstOrNull?.rawValue;
    if (raw == null || raw.trim().isEmpty) return;

    final creds = DesktopSyncService.parsePairingPayload(raw);
    if (creds == null) {
      setState(() {
        _statusMsg =
            'Unrecognized QR code. Open SDES Desktop → Mobile Companion to display the pairing QR.';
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

  @override
  Widget build(BuildContext context) {
    return Consumer<AppStateProvider>(
      builder: (context, app, _) {
        return Scaffold(
          backgroundColor: SDESColors.bg,
          body: CosmicBackground(
            primaryGlowColor: app.isConnected ? SDESColors.emerald : SDESColors.cyan,
            secondaryGlowColor: SDESColors.violet,
            child: SafeArea(
              child: Column(
                children: [
                  // Header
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
                                'Real-time LAN pairing with Windows & Linux',
                                style: SDESFonts.body(size: 11, color: SDESColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                        SDESBadge(
                          text: app.syncStatus,
                          color: app.isConnected ? SDESColors.emerald : SDESColors.amber,
                          pulsing: app.isConnected,
                          fontSize: 9,
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: app.isConnected
                        ? _buildConnectedView(app)
                        : _buildPairingView(app),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildConnectedView(AppStateProvider app) {
    final lastSync = app.lastSyncAt;
    final agoText = lastSync == null
        ? 'Just now'
        : '${DateTime.now().difference(lastSync).inSeconds}s ago';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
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
                'Live 5s heartbeat active • Last synced $agoText',
                style: SDESFonts.body(size: 12, color: SDESColors.textMuted),
              ),
              const SizedBox(height: 18),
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
                        await app.disconnect();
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
        GlassCard(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: SDESColors.violet.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: SDESColors.violet.withOpacity(0.4)),
                ),
                child: const Icon(Icons.smartphone_rounded, color: SDESColors.violetLight),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('This Android Device', style: SDESFonts.body(size: 14, weight: FontWeight.w700)),
                    Text(
                      'Schedule, strict laptop lock & focus stats stay unified.',
                      style: SDESFonts.body(size: 11, color: SDESColors.textMuted),
                    ),
                  ],
                ),
              ),
              const SDESBadge(text: 'LIVE', color: SDESColors.emerald, pulsing: true),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPairingView(AppStateProvider app) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        // Mode switcher pills
        Row(
          children: [
            Expanded(
              child: GlassChip(
                label: 'Scan Desktop QR',
                icon: Icons.qr_code_scanner_rounded,
                selected: _mode == 0,
                accent: SDESColors.cyanLight,
                onTap: () {
                  _scanCtrl ??= MobileScannerController();
                  setState(() => _mode = 0);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GlassChip(
                label: 'Manual IP + Token',
                icon: Icons.lan_rounded,
                selected: _mode == 1,
                accent: SDESColors.violetLight,
                onTap: () => setState(() => _mode = 1),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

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
                    style: SDESFonts.body(size: 12, color: const Color(0xFFFDE68A), height: 1.4),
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
                  height: 290,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (_scanCtrl != null)
                          MobileScanner(controller: _scanCtrl!, onDetect: _onDetect),
                        Center(
                          child: Container(
                            width: 196,
                            height: 196,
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
                  'Point at the QR code in SDES Desktop → Mobile Companion',
                  textAlign: TextAlign.center,
                  style: SDESFonts.body(size: 13, color: SDESColors.textSecondary),
                ),
                const SizedBox(height: 4),
                Text(
                  'Both laptop and phone must be on the same Wi-Fi network.',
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
}
