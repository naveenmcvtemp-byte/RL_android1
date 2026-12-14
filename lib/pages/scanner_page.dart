import 'dart:async';

import 'package:flutter/material.dart';
import 'package:layout_native/layout_native.dart';
import 'package:permission_handler/permission_handler.dart';

import '../logic/detection_frame.dart';
import '../logic/fps_meter.dart';
import '../logic/marker_ids.dart';
import '../logic/scan_aggregator.dart';
import '../widgets/marker_overlay_painter.dart';
import 'scan_result_page.dart';

/// Screen 2: Camera Scanner.
class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key});

  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> with WidgetsBindingObserver {
  PermissionStatus? _permission;
  StreamSubscription<Map<Object?, Object?>>? _subscription;
  DetectionFrame? _latest;
  String? _error;
  String _openCvText = 'checking…';
  int _gridSize = 5;

  final ScanAggregator _aggregator = ScanAggregator(windowSize: 15);
  final FpsMeter _fps = FpsMeter();

  bool get _granted => _permission?.isGranted ?? false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _requestPermission();
    _loadStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _subscription?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // The user may have changed the permission in Android settings.
      _refreshPermission();
      if (_granted) LayoutNative.resume();
    } else if (state == AppLifecycleState.paused) {
      LayoutNative.pause();
    }
  }

  Future<void> _loadStatus() async {
    try {
      final s = await LayoutNative.status();
      final loaded = s['openCvLoaded'] == true;
      final version = s['openCvVersion']?.toString() ?? '';
      if (!mounted) return;
      setState(() => _openCvText = loaded ? 'OpenCV $version loaded' : 'OpenCV failed to load');
    } catch (e) {
      if (!mounted) return;
      setState(() => _openCvText = 'OpenCV status unknown ($e)');
    }
  }

  Future<void> _requestPermission() async {
    var status = await Permission.camera.status;
    if (!status.isGranted && !status.isPermanentlyDenied) {
      status = await Permission.camera.request();
    }
    _applyPermission(status);
  }

  Future<void> _refreshPermission() async {
    final status = await Permission.camera.status;
    _applyPermission(status);
  }

  void _applyPermission(PermissionStatus status) {
    if (!mounted) return;
    setState(() => _permission = status);
    if (status.isGranted) {
      _subscription ??= LayoutNative.events().listen(
        _onEvent,
        onError: (Object e) {
          if (mounted) setState(() => _error = 'Camera stream error: $e');
        },
      );
    }
  }

  void _onEvent(Map<Object?, Object?> event) {
    if (!mounted) return;
    if (event['type'] == 'error') {
      setState(() => _error = event['message']?.toString() ?? 'Unknown camera error');
      return;
    }
    final frame = DetectionFrame.fromMap(event);
    _aggregator.add(frame);
    _fps.add(frame.timestampNs);
    setState(() {
      _latest = frame;
      _error = null;
    });
  }

  void _scan() {
    final result = _aggregator.summarize(_gridSize);
    if (!result.boardFound) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Board not found: all four corner markers (10–13) must be visible.')),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ScanResultPage(result: result)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan Layout')),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    final permission = _permission;
    if (permission == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (!permission.isGranted) {
      return _PermissionMessage(
        permanentlyDenied: permission.isPermanentlyDenied,
        onRequest: _requestPermission,
      );
    }

    final frame = _latest;
    final aspect = (frame != null && frame.frameWidth > 0 && frame.frameHeight > 0)
        ? frame.frameWidth / frame.frameHeight
        : 3 / 4;

    return Column(
      children: [
        Expanded(
          child: Container(
            color: Colors.black,
            alignment: Alignment.center,
            child: AspectRatio(
              aspectRatio: aspect,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AndroidView(viewType: LayoutNative.previewViewType),
                  IgnorePointer(
                    child: CustomPaint(
                      painter: MarkerOverlayPainter(frame: frame, gridSize: _gridSize),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        _StatusPanel(
          frame: frame,
          fps: _fps.fps,
          openCvText: _openCvText,
          error: _error,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          child: Row(
            children: [
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 4, label: Text('4×4')),
                  ButtonSegment(value: 5, label: Text('5×5')),
                ],
                selected: {_gridSize},
                onSelectionChanged: (s) => setState(() => _gridSize = s.first),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: frame == null ? null : _scan,
                icon: const Icon(Icons.camera),
                label: const Text('Scan'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatusPanel extends StatelessWidget {
  const _StatusPanel({required this.frame, required this.fps, required this.openCvText, required this.error});

  final DetectionFrame? frame;
  final double fps;
  final String openCvText;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final f = frame;
    final small = Theme.of(context).textTheme.bodySmall;
    final lines = <Widget>[];

    final err = error;
    if (err != null) {
      lines.add(Text(err, style: small?.copyWith(color: Colors.red)));
    }

    if (f == null) {
      lines.add(Text('Waiting for camera…  ($openCvText)', style: small));
    } else {
      lines.add(Text(
        '${fps.toStringAsFixed(1)} fps · ${f.processingMs.toStringAsFixed(0)} ms per frame · '
        '${f.frameWidth}×${f.frameHeight} · $openCvText',
        style: small,
      ));

      final missingCorners = f.missingCornerIds;
      lines.add(Text(
        missingCorners.isEmpty
            ? 'Board: found'
            : 'Board: missing corner ${missingCorners.map((id) => '$id (${boardCornerNames[id]})').join(', ')}',
        style: small?.copyWith(color: missingCorners.isEmpty ? Colors.green[800] : Colors.red),
      ));

      final onBoard = f.boardPoints.map((p) => p.id).toSet();
      final inView = f.markers.map((m) => m.id).toSet();
      lines.add(const SizedBox(height: 4));
      lines.add(Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          for (final o in LayoutObject.values)
            _ObjectChip(
              label: o.label,
              state: onBoard.contains(o.markerId)
                  ? _ChipState.onBoard
                  : (inView.contains(o.markerId) ? _ChipState.inView : _ChipState.missing),
            ),
        ],
      ));

      final problems = <String>[];
      final dups = f.duplicateIds;
      if (dups.isNotEmpty) problems.add('Seen twice: ${dups.join(', ')}');
      final unknown = inView.where((id) => roleOf(id) == MarkerRole.unknown).toList()..sort();
      if (unknown.isNotEmpty) problems.add('Unknown IDs: ${unknown.join(', ')}');
      if (problems.isNotEmpty) {
        lines.add(Text(problems.join(' · '), style: small?.copyWith(color: Colors.red)));
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: lines),
    );
  }
}

enum _ChipState { onBoard, inView, missing }

class _ObjectChip extends StatelessWidget {
  const _ObjectChip({required this.label, required this.state});

  final String label;
  final _ChipState state;

  @override
  Widget build(BuildContext context) {
    final (Color color, IconData icon) = switch (state) {
      _ChipState.onBoard => (Colors.green, Icons.check_circle),
      _ChipState.inView => (Colors.orange, Icons.help),
      _ChipState.missing => (Colors.red, Icons.cancel),
    };
    return Chip(
      visualDensity: VisualDensity.compact,
      avatar: Icon(icon, color: color, size: 18),
      label: Text(label, style: const TextStyle(fontSize: 12)),
    );
  }
}

class _PermissionMessage extends StatelessWidget {
  const _PermissionMessage({required this.permanentlyDenied, required this.onRequest});

  final bool permanentlyDenied;
  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.no_photography_outlined, size: 64),
            const SizedBox(height: 12),
            const Text(
              'Camera permission is needed to scan the board.\n'
              'Images stay on this phone.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            if (permanentlyDenied)
              FilledButton(
                onPressed: () => openAppSettings(),
                child: const Text('Open app settings'),
              )
            else
              FilledButton(onPressed: onRequest, child: const Text('Allow camera')),
          ],
        ),
      ),
    );
  }
}
