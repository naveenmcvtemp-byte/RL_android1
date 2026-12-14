import 'package:flutter/material.dart';

import '../logic/marker_ids.dart';
import '../logic/scan_aggregator.dart';
import '../widgets/scanned_grid_painter.dart';

/// Shows what one scan found. (Editing and confirming the layout is milestone 2.)
class ScanResultPage extends StatelessWidget {
  const ScanResultPage({super.key, required this.result});

  final ScanResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final issues = _issues();

    return Scaffold(
      appBar: AppBar(title: const Text('Scan Result')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '${result.gridSize}×${result.gridSize} grid · board seen in ${result.boardFrames} of '
            '${result.framesUsed} recent frames',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          AspectRatio(
            aspectRatio: 1,
            child: CustomPaint(painter: ScannedGridPainter(result)),
          ),
          const SizedBox(height: 16),
          Text('Objects', style: theme.textTheme.titleMedium),
          for (final o in LayoutObject.values) _objectRow(o),
          if (result.obstaclePlacements.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Obstacles', style: theme.textTheme.titleMedium),
            for (final p in result.obstaclePlacements)
              ListTile(
                dense: true,
                leading: const Icon(Icons.block),
                title: Text('Obstacle ${p.markerId}'),
                subtitle: Text('${p.cell} · ${_percent(p.confidence)} of frames'),
              ),
          ],
          const SizedBox(height: 12),
          Card(
            color: issues.isEmpty ? Colors.green[50] : Colors.orange[50],
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    issues.isEmpty ? 'Layout looks complete' : 'Check these before continuing',
                    style: theme.textTheme.titleSmall,
                  ),
                  for (final i in issues) Text('• $i'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.refresh),
                label: const Text('Rescan'),
              ),
              const Spacer(),
              const Tooltip(
                message: 'Editing and confirming the layout comes in milestone 2',
                child: FilledButton(onPressed: null, child: Text('Edit layout (next)')),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _objectRow(LayoutObject o) {
    final p = result.placements[o.markerId];
    final kind = o.isMovable ? 'movable' : 'fixed';
    if (p == null) {
      final outside = result.outsideBoardIds.contains(o.markerId);
      return ListTile(
        dense: true,
        leading: const Icon(Icons.cancel, color: Colors.red),
        title: Text('${o.label} (ID ${o.markerId}, $kind)'),
        subtitle: Text(outside ? 'Seen, but outside the board' : 'Not found'),
      );
    }
    return ListTile(
      dense: true,
      leading: const Icon(Icons.check_circle, color: Colors.green),
      title: Text('${o.label} (ID ${o.markerId}, $kind)'),
      subtitle: Text('${p.cell} · ${_percent(p.confidence)} of frames'),
    );
  }

  List<String> _issues() {
    final list = <String>[];
    for (final o in result.missingObjects) {
      list.add('${o.label} (marker ${o.markerId}) was not found on the board.');
    }
    result.conflicts.forEach((cell, ids) {
      list.add('$cell holds more than one marker: ${ids.map(markerLabel).join(', ')}.');
    });
    if (result.duplicateIds.isNotEmpty) {
      list.add('Marker IDs seen twice: ${result.duplicateIds.join(', ')} (duplicate print or reflection).');
    }
    if (result.unknownIds.isNotEmpty) {
      list.add('Unknown marker IDs ignored: ${result.unknownIds.join(', ')}.');
    }
    for (final p in result.placements.values) {
      if (p.confidence < 0.5) {
        list.add('${markerLabel(p.markerId)} was unsteady (${_percent(p.confidence)} of frames in ${p.cell}).');
      }
    }
    return list;
  }

  static String _percent(double v) => '${(v * 100).round()}%';
}
