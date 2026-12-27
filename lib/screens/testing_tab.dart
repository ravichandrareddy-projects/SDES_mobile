import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../providers/settings_provider.dart';
import '../theme/sdes_theme.dart';

/// Private sandbox for the Astra prototype. No access to schedules or shield preferences.
class TestingTab extends StatefulWidget {
  const TestingTab({super.key});
  @override
  State<TestingTab> createState() => _TestingTabState();
}

class _TestingTabState extends State<TestingTab> with WidgetsBindingObserver {
  static const _duration = 3.0;
  WebViewController? _controller;
  Timer? _timeout;
  double _position = .46;
  bool _playing = false, _slow = false, _ready = false, _failed = false, _dragging = false;
  bool _resumeAfterDrag = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timeout?.cancel();
    _generation++;
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _ready) _run('stop()');
  }

  void _fail() {
    _timeout?.cancel();
    if (!mounted) return;
    _generation++;
    setState(() {
      _failed = true;
      _ready = false;
      _playing = false;
      _controller = null;
    });
  }

  Future<void> _run(String action) async {
    final generation = _generation;
    try {
      await _controller?.runJavaScript('window.astra.$action');
    } catch (_) {
      if (generation == _generation) _fail();
    }
  }

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() {
      _failed = false;
      _ready = false;
      _position = .46;
      _playing = false;
    });
    _timeout = Timer(const Duration(seconds: 15), _fail);
    try {
      final controller = WebViewController();
      await controller.setBackgroundColor(const Color(0xff101027));
      await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await controller.setNavigationDelegate(NavigationDelegate(onNavigationRequest: (request) {
        final uri = Uri.tryParse(request.url);
        return uri?.scheme == 'file' && uri!.path.endsWith('/assets/astra/index.html')
            ? NavigationDecision.navigate
            : NavigationDecision.prevent;
      }));
      await controller.addJavaScriptChannel('Stage', onMessageReceived: (msg) {
        if (!mounted || generation != _generation) return;
        if (msg.message == 'failed') {
          _fail();
          return;
        }
        if (msg.message == 'ready') {
          _timeout?.cancel();
          setState(() => _ready = true);
          _start(generation);
          return;
        }
        if (_dragging) return;
        final pair = msg.message.split(':');
        if (pair.length != 2) return;
        final seconds = double.tryParse(pair[1]);
        if (seconds == null || !seconds.isFinite) return;
        setState(() {
          _position = seconds.clamp(0, _duration).toDouble();
          _playing = pair[0] == 'playing';
        });
      });
      if (!mounted || generation != _generation) return;
      setState(() => _controller = controller);
      await controller.loadFlutterAsset('assets/astra/index.html');
    } catch (_) {
      if (generation == _generation) _fail();
    }
  }

  Future<void> _start(int generation) async {
    final autoPlay =
        !MediaQuery.disableAnimationsOf(context) && context.read<SettingsProvider>().ambientAnimations;
    try {
      final raw = await rootBundle.load('assets/logo.png');
      final codec = await ui.instantiateImageCodec(
          raw.buffer.asUint8List(raw.offsetInBytes, raw.lengthInBytes),
          targetWidth: 256);
      final frame = await codec.getNextFrame();
      final png = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      frame.image.dispose();
      codec.dispose();
      if (!mounted || generation != _generation) return;
      if (png != null) await _run("logo('data:image/png;base64,${base64Encode(png.buffer.asUint8List())}')");
    } catch (_) {
      // The renderer includes a letter tile if the logo cannot be decoded.
    }
    if (!mounted || generation != _generation) return;
    await _run(_slow ? 'speed(.5)' : 'speed(1)');
    if (autoPlay && mounted && generation == _generation && ModalRoute.of(context)?.isCurrent == true) {
      await _run('play(true)');
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
      children: [
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: const Color(0xff101027), borderRadius: BorderRadius.circular(26)),
          child: Column(children: [
            Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 16, 0),
                child: Row(children: [
                  Expanded(child: Text('Astra', style: SDESFonts.display(size: 24, color: Colors.white))),
                  Text('3D PREVIEW',
                      style:
                          SDESFonts.body(size: 12, color: const Color(0xff79efcd), weight: FontWeight.w700)),
                  IconButton(
                      tooltip: 'Reset camera',
                      onPressed: _ready ? () => _run('reset()') : null,
                      icon: const Icon(Icons.center_focus_strong_rounded, color: Colors.white)),
                ])),
            SizedBox(
                height: (MediaQuery.sizeOf(context).height * .42).clamp(230.0, 420.0),
                child: Stack(fit: StackFit.expand, children: [
                  if (controller != null)
                    WebViewWidget(key: ValueKey(_generation), controller: controller, gestureRecognizers: {
                      Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer())
                    }),
                  if (!_ready)
                    ColoredBox(
                        color: const Color(0xff101027),
                        child: Center(
                            child: _failed
                                ? Column(mainAxisSize: MainAxisSize.min, children: [
                                    const Text('3D preview unavailable',
                                        style: TextStyle(color: Colors.white)),
                                    const SizedBox(height: 12),
                                    OutlinedButton(
                                        onPressed: _load,
                                        child:
                                            const Text('Try again', style: TextStyle(color: Colors.white))),
                                  ])
                                : const CircularProgressIndicator(color: Color(0xff79efcd)))),
                ])),
            Text('Drag to rotate the scene', style: SDESFonts.body(color: const Color(0xffcac5e9), size: 13)),
            Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 18, 0),
                child: Row(children: [
                  Expanded(
                      child: Slider(
                    semanticFormatterCallback: (n) => '${n.toStringAsFixed(1)} seconds',
                    value: _position,
                    max: _duration,
                    activeColor: const Color(0xff79efcd),
                    inactiveColor: Colors.white24,
                    onChangeStart: (_) {
                      _resumeAfterDrag = _playing;
                      _dragging = true;
                      _run('stop()');
                    },
                    onChanged: _ready
                        ? (v) {
                            setState(() => _position = v);
                            _run('seek($v)');
                          }
                        : null,
                    onChangeEnd: (v) {
                      _dragging = false;
                      if (_resumeAfterDrag && v < _duration) _run('play()');
                    },
                  )),
                  Text('${_position.toStringAsFixed(1)} / 3s',
                      style: SDESFonts.body(color: Colors.white, size: 12))
                ])),
            Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                child: Row(children: [
                  Expanded(
                      child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xff79efcd),
                              foregroundColor: SDESColors.ink,
                              padding: const EdgeInsets.symmetric(horizontal: 6)),
                          onPressed: _ready ? () => _run(_playing ? 'stop()' : 'play()') : null,
                          icon: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                          label: Text(_playing
                              ? 'Pause'
                              : _position >= _duration
                                  ? 'Replay'
                                  : 'Play'))),
                  IconButton(
                      onPressed: _ready ? () => _run('play(true)') : null,
                      tooltip: 'Replay attack',
                      icon: const Icon(Icons.replay_rounded, color: Colors.white)),
                  TextButton(
                      onPressed: _ready
                          ? () {
                              setState(() => _slow = !_slow);
                              _run(_slow ? 'speed(.5)' : 'speed(1)');
                            }
                          : null,
                      child: Text(_slow ? '0.5×' : '1×',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
                ]))
          ]),
        ),
        const SizedBox(height: 18),
        Text('Crescent strike', style: SDESFonts.display(size: 19)),
        const SizedBox(height: 6),
        Text(
            'Watch the three hits at half speed or drag the timeline to inspect a pose. This preview leaves your equipped guardian, focus timer and coins unchanged.',
            style: SDESFonts.body(size: 14, color: SDESColors.textSecondary, height: 1.45)),
      ],
    );
  }
}
