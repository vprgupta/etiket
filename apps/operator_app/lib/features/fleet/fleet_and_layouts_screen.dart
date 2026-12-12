import 'package:flutter/material.dart';
import 'package:shared_api/shared_api.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_ui/shared_ui.dart';
import '../../core/operator_deps.dart';

class FleetAndLayoutsScreen extends StatefulWidget {
  final OperatorDeps deps;
  const FleetAndLayoutsScreen({super.key, required this.deps});

  @override
  State<FleetAndLayoutsScreen> createState() => _FleetAndLayoutsScreenState();
}

class _FleetAndLayoutsScreenState extends State<FleetAndLayoutsScreen> {
  List<VehicleRecord> _vehicles = [];
  List<SeatLayoutTemplate> _layouts = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await Future.wait([
        widget.deps.api.listOperatorVehicles(),
        widget.deps.api.listSeatLayouts(),
      ]);
      if (!mounted) return;
      setState(() {
        _vehicles = res[0] as List<VehicleRecord>;
        _layouts = res[1] as List<SeatLayoutTemplate>;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _openLayoutEditor() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SeatLayoutEditorScreen(deps: widget.deps),
      ),
    );
    _load();
  }

  Future<void> _openRegisterVehicle() async {
    if (_layouts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Create a seat layout template first.')),
      );
      return;
    }
    final plateCtrl = TextEditingController();
    final modelCtrl = TextEditingController();
    String coachClass = 'executive';
    String layoutId = _layouts.first.id;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            16, 20, 16, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Register New Coach',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            TextField(
              controller: plateCtrl,
              decoration:
                  const InputDecoration(labelText: 'Registration Plate'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: modelCtrl,
              decoration:
                  const InputDecoration(labelText: 'Make & Model (e.g. Volvo 9800)'),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: coachClass,
              decoration: const InputDecoration(labelText: 'Coach Class'),
              items: const [
                DropdownMenuItem(value: 'executive', child: Text('Executive')),
                DropdownMenuItem(value: 'sleeper', child: Text('Sleeper')),
                DropdownMenuItem(value: 'luxury', child: Text('Luxury')),
              ],
              onChanged: (v) {
                if (v != null) coachClass = v;
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: layoutId,
              decoration: const InputDecoration(labelText: 'Seat Layout'),
              items: _layouts
                  .map((l) => DropdownMenuItem(value: l.id, child: Text(l.name)))
                  .toList(),
              onChanged: (v) {
                if (v != null) layoutId = v;
              },
            ),
            const SizedBox(height: 16),
            RsPrimaryButton(
              label: 'Save Vehicle',
              onPressed: () async {
                await widget.deps.api.createOperatorVehicle(
                  registrationPlate: plateCtrl.text.trim(),
                  makeModel: modelCtrl.text.trim(),
                  coachClass: coachClass,
                  seatLayoutId: layoutId,
                );
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              },
            ),
          ],
        ),
      ),
    );
    if (saved == true) _load();
  }

  Future<void> _addPhotoDialog(VehicleRecord vehicle) async {
    final urlCtrl = TextEditingController();
    final captionCtrl = TextEditingController();
    String category = 'interior';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Add Photo • ${vehicle.registrationPlate}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: urlCtrl,
              decoration: const InputDecoration(labelText: 'Photo URL'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: captionCtrl,
              decoration: const InputDecoration(labelText: 'Caption'),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: const [
                DropdownMenuItem(value: 'exterior', child: Text('Exterior')),
                DropdownMenuItem(value: 'interior', child: Text('Interior')),
                DropdownMenuItem(value: 'seat', child: Text('Seat')),
                DropdownMenuItem(value: 'legroom', child: Text('Legroom')),
              ],
              onChanged: (v) {
                if (v != null) category = v;
              },
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              await widget.deps.api.addVehiclePhoto(
                vehicleId: vehicle.id,
                url: urlCtrl.text.trim(),
                category: category,
                caption: captionCtrl.text.trim(),
                isPrimary: vehicle.photos.isEmpty,
              );
              if (ctx.mounted) Navigator.pop(ctx, true);
            },
            child: const Text('Upload'),
          ),
        ],
      ),
    );
    if (ok == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fleet & Seat Layouts'),
        actions: [
          IconButton(
            onPressed: _openLayoutEditor,
            icon: const Icon(Icons.grid_view),
            tooltip: 'Seat Layout Editor',
          ),
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openRegisterVehicle,
        icon: const Icon(Icons.add),
        label: const Text('Add Vehicle'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Padding(
                  padding: const EdgeInsets.all(RsSpacing.lg),
                  child: RsErrorBanner(message: _error!, onRetry: _load),
                )
              : ListView(
                  padding: const EdgeInsets.all(RsSpacing.lg),
                  children: [
                    RsSectionHeader(
                      title: 'Seat Layout Templates (${_layouts.length})',
                      trailing: TextButton.icon(
                        onPressed: _openLayoutEditor,
                        icon: const Icon(Icons.edit),
                        label: const Text('New Layout'),
                      ),
                    ),
                    const SizedBox(height: RsSpacing.sm),
                    for (final l in _layouts) ...[
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.grid_on,
                              color: RsColors.primary),
                          title: Text(l.name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                              '${l.totalDecks} deck • ${l.rows}×${l.columns} grid'),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: RsSpacing.xl),
                    RsSectionHeader(title: 'Registered Coaches (${_vehicles.length})'),
                    const SizedBox(height: RsSpacing.sm),
                    for (final v in _vehicles) ...[
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(RsSpacing.lg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${v.makeModel} (${v.registrationPlate})',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 16),
                                    ),
                                  ),
                                  RsStatusBadge(status: v.verificationStatus),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                  '${v.coachClass.toUpperCase()} • ${v.totalSeats} seats • ${v.photos.length} photos'),
                              const SizedBox(height: 10),
                              RsSecondaryButton(
                                label: 'Attach Coach Photo',
                                icon: Icons.add_a_photo_outlined,
                                onPressed: () => _addPhotoDialog(v),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: RsSpacing.md),
                    ],
                  ],
                ),
    );
  }
}

class SeatLayoutEditorScreen extends StatefulWidget {
  final OperatorDeps deps;
  const SeatLayoutEditorScreen({super.key, required this.deps});

  @override
  State<SeatLayoutEditorScreen> createState() => _SeatLayoutEditorScreenState();
}

class _SeatLayoutEditorScreenState extends State<SeatLayoutEditorScreen> {
  final _nameCtrl = TextEditingController(text: 'Custom 2x2 Executive');
  final int _rows = 6;
  final int _cols = 5;
  late List<List<String>> _grid;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _grid = List.generate(
      _rows,
      (r) => List.generate(
        _cols,
        (c) => c == 2 ? 'aisle' : (r == 0 ? 'vip' : 'standard'),
      ),
    );
  }

  void _cycleCell(int r, int c) {
    const order = ['standard', 'vip', 'sleeper', 'aisle', 'empty'];
    final nextIdx = (order.indexOf(_grid[r][c]) + 1) % order.length;
    setState(() => _grid[r][c] = order[nextIdx]);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final cells = <Map<String, dynamic>>[];
    const colLetters = ['A', 'B', 'C', 'D', 'E', 'F'];
    for (var r = 0; r < _rows; r++) {
      var seatCol = 0;
      for (var c = 0; c < _cols; c++) {
        final type = _grid[r][c];
        final isSeat = type != 'aisle' && type != 'empty';
        final code = isSeat ? '${r + 1}${colLetters[seatCol++]}' : '';
        cells.add({
          'deck': 1,
          'row': r,
          'col': c,
          'seat_code': code,
          'seat_type': type,
          'price_multiplier': type == 'vip'
              ? 1.25
              : type == 'sleeper'
                  ? 1.35
                  : 1.0,
        });
      }
    }
    try {
      await widget.deps.api.createSeatLayout(
        name: _nameCtrl.text.trim(),
        totalDecks: 1,
        rows: _rows,
        columns: _cols,
        layoutCells: cells,
      );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Seat Layout Editor')),
      body: ListView(
        padding: const EdgeInsets.all(RsSpacing.lg),
        children: [
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: 'Template Name'),
          ),
          const SizedBox(height: RsSpacing.md),
          const Text(
            'Tap any cell to cycle: Standard -> VIP -> Sleeper -> Aisle -> Empty',
            style: TextStyle(fontSize: 13, color: RsColors.inkMuted),
          ),
          const SizedBox(height: RsSpacing.md),
          for (var r = 0; r < _rows; r++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  for (var c = 0; c < _cols; c++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: InkWell(
                          onTap: () => _cycleCell(r, c),
                          child: Container(
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: switch (_grid[r][c]) {
                                'vip' => RsColors.primarySoft,
                                'sleeper' => RsColors.emeraldSoft,
                                'aisle' => RsColors.surfaceAlt,
                                'empty' => Colors.transparent,
                                _ => RsColors.surface,
                              },
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: RsColors.border),
                            ),
                            child: Text(
                              _grid[r][c].substring(0, 3).toUpperCase(),
                              style: const TextStyle(
                                  fontSize: 11, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: RsSpacing.xl),
          RsPrimaryButton(
            label: 'Save Seat Layout',
            isLoading: _saving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
