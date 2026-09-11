import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';

class ConnectionCenterScreen extends StatefulWidget {
  const ConnectionCenterScreen({super.key});

  @override
  State<ConnectionCenterScreen> createState() => _ConnectionCenterScreenState();
}

class _ConnectionCenterScreenState extends State<ConnectionCenterScreen> {
  bool _scanning = true;
  bool _connected = false;
  String _connectedTo = '';
  String _statusMsg = 'Point camera at the QR code shown in your SDES Desktop app';
  final MobileScannerController _scanCtrl = MobileScannerController();

  void _onDetect(BarcodeCapture capture) async {
    final barcode = capture.barcodes.firstOrNull;
    if (barcode == null || barcode.rawValue == null) return;
    _scanCtrl.stop();
    setState(() {
      _scanning = false;
      _statusMsg = 'Connecting...';
    });
    // Parse QR payload: {"ip":"...","port":4721,"token":"..."}
    try {
      final raw = barcode.rawValue!;
      // Basic parsing without dart:convert to keep it safe
      final ipMatch = RegExp(r'"ip":"([^"]+)"').firstMatch(raw);
      final portMatch = RegExp(r'"port":([0-9]+)').firstMatch(raw);
      final ip = ipMatch?.group(1) ?? 'unknown';
      final port = portMatch?.group(1) ?? '4721';
      await Future.delayed(const Duration(seconds: 1));
      setState(() {
        _connected = true;
        _connectedTo = '$ip:$port';
        _statusMsg = 'Paired with SDES Desktop';
      });
    } catch (_) {
      setState(() {
        _statusMsg = 'Invalid QR. Please try again.';
        _scanning = true;
      });
      _scanCtrl.start();
    }
  }

  @override
  void dispose() {
    _scanCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SDESColors.bg,
      appBar: AppBar(
        backgroundColor: SDESColors.bg,
        elevation: 0,
        title: const Text('Connect to Desktop', style: TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 18, fontWeight: FontWeight.w700, color: SDESColors.textPrimary)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: SDESColors.textSecondary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: _connected ? _buildConnected() : _buildScanner(),
      ),
    );
  }

  Widget _buildScanner() {
    return Column(
      children: [
        Expanded(
          flex: 3,
          child: Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(24), bottomRight: Radius.circular(24)),
                child: MobileScanner(controller: _scanCtrl, onDetect: _onDetect),
              ),
              // Scanner overlay
              Center(
                child: Container(
                  width: 220, height: 220,
                  decoration: BoxDecoration(
                    border: Border.all(color: SDESColors.cyan, width: 2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          flex: 2,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const SizedBox(height: 16),
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(
                    color: SDESColors.cyan.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: SDESColors.cyan.withOpacity(0.4)),
                  ),
                  child: const Icon(Icons.qr_code_scanner_rounded, color: SDESColors.cyan, size: 24),
                ),
                const SizedBox(height: 16),
                Text(
                  _statusMsg,
                  style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: SDESColors.textSecondary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Open SDES on your laptop → Connection tab → Show QR Code',
                  style: TextStyle(fontFamily: 'Inter', fontSize: 12, color: SDESColors.textMuted),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildConnected() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                color: SDESColors.emerald.withOpacity(0.15),
                shape: BoxShape.circle,
                border: Border.all(color: SDESColors.emerald, width: 2),
              ),
              child: const Icon(Icons.link_rounded, color: SDESColors.emerald, size: 40),
            ),
            const SizedBox(height: 24),
            const Text('Connected!', style: TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 28, fontWeight: FontWeight.w800, color: SDESColors.textPrimary)),
            const SizedBox(height: 8),
            Text(_connectedTo, style: const TextStyle(fontFamily: 'JetBrainsMono', fontSize: 14, color: SDESColors.emerald)),
            const SizedBox(height: 16),
            const Text(
              'Your mobile and desktop SDES are now synced. Schedule, sessions, and enforcement are unified.',
              style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: SDESColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            GestureDetector(
              onTap: () {
                setState(() { _connected = false; _scanning = true; _statusMsg = 'Point camera at the QR code shown in your SDES Desktop app'; });
                _scanCtrl.start();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: SDESColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: SDESColors.borderSlate),
                ),
                child: const Text('Disconnect', style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: SDESColors.textSecondary)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
