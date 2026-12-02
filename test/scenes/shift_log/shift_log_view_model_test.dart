import 'package:findrive/core/events/data_events.dart';
import 'package:findrive/core/models/shift_model.dart';
import 'package:findrive/scenes/shift_log/server_shift_log.dart';
import 'package:findrive/scenes/shift_log/shift_log_coordinator.dart';
import 'package:findrive/scenes/shift_log/shift_log_factory.dart';
import 'package:findrive/scenes/shift_log/shift_log_view.dart';
import 'package:findrive/scenes/shift_log/shift_log_view_model.dart';
import 'package:findrive_design_system/findrive_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeCoordinator implements ShiftLogCoordinator {
  int heatmapOpened = 0;
  @override
  void openSmartShift(BuildContext context) => heatmapOpened++;
}

ShiftModel _shift({
  String id = '1',
  required DateTime start,
  DateTime? end,
  int breakMinutes = 0,
  String? breakStart,
  double gross = 200,
}) => ShiftModel(
  shiftId: id,
  isOnline: end == null,
  startedAt: start,
  endedAt: end,
  breakStart: breakStart,
  breakMinutes: breakMinutes,
  onlineDurationSeconds: 0,
  grossEarned: gross,
  fuelSpent: 40,
  kmDriven: 100,
  ridesCompleted: 10,
);

Future<ShiftLogViewModel> _vm(
  ServerShiftLog server, [
  DataEvents? events,
]) async {
  final vm = ShiftLogViewModel(
    server: server,
    coordinator: _FakeCoordinator(),
    events: events,
  );
  await Future<void>.delayed(Duration.zero);
  return vm;
}

void main() {
  test('lunch break at any time is taken out of online hours', () async {
    final server = InMemoryServerShiftLog();
    final vm = await _vm(server);
    final start = DateTime(2026, 12, 1, 8);

    final message = await vm.save(
      _shift(
        id: '',
        start: start,
        end: DateTime(2026, 12, 1, 18),
        breakStart: '14:15',
        breakMinutes: 45,
      ),
    );

    expect(message, 'Turno adicionado!');
    final saved = vm.shifts.single;
    expect(saved.breakStart, '14:15');
    // 10h span - 45min lunch = 9h15
    expect(saved.onlineDurationSeconds, (9 * 60 + 15) * 60);
    expect(saved.isOnline, isFalse);
  });

  test(
    'editing an existing shift updates it and notifies other scenes',
    () async {
      final start = DateTime.now().subtract(const Duration(hours: 5));
      final server = InMemoryServerShiftLog([_shift(start: start)]);
      final events = DataEvents();
      var notified = 0;
      events.addListener(() => notified++);
      final vm = await _vm(server, events);

      final edited = vm.shifts.single.copyWith(
        grossEarned: 350,
        endedAt: start.add(const Duration(hours: 4)),
      );
      final message = await vm.save(edited);

      expect(message, 'Turno salvo!');
      expect(vm.shifts.single.grossEarned, 350);
      expect((await server.fetchShifts()).single.grossEarned, 350);
      expect(notified, 1);
    },
  );

  test('rejects an end before the start', () async {
    final vm = await _vm(InMemoryServerShiftLog());
    final start = DateTime(2026, 12, 1, 10);

    final message = await vm.save(
      _shift(id: '', start: start, end: DateTime(2026, 12, 1, 9)),
    );

    expect(message, startsWith('Não'));
    expect(vm.shifts, isEmpty);
  });

  test('rejects a lunch break longer than the shift', () async {
    final vm = await _vm(InMemoryServerShiftLog());
    final start = DateTime(2026, 12, 1, 10);

    final message = await vm.save(
      _shift(
        id: '',
        start: start,
        end: DateTime(2026, 12, 1, 11),
        breakStart: '10:15',
        breakMinutes: 90,
      ),
    );

    expect(message, contains('pausa'));
  });

  testWidgets('factory builds the screen with the week summary', (
    tester,
  ) async {
    final server = InMemoryServerShiftLog([
      _shift(
        start: DateTime.now().subtract(const Duration(hours: 3)),
        breakStart: '12:00',
        breakMinutes: 60,
      ),
    ]);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: ShiftLogFactory.make(
          server: server,
          coordinator: _FakeCoordinator(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ShiftLogView), findsOneWidget);
    expect(find.text('ÚLTIMOS 7 DIAS'), findsOneWidget);
    expect(find.textContaining('almoço 12:00 (60 min)'), findsOneWidget);
    expect(find.text('Novo turno'), findsOneWidget);
  });
}
