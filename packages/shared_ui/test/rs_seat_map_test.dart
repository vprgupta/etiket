import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_ui/shared_ui.dart';

void main() {
  testWidgets('RsSeatMap allows tapping available seat and ignores booked seat',
      (tester) async {
    final tapped = <String>[];
    final map = TripSeatMapResponse(
      tripId: 't1',
      totalDecks: 1,
      rows: 1,
      columns: 3,
      currency: 'USD',
      seats: const [
        TripSeat(
          id: 's1',
          seatCode: '1A',
          deck: 1,
          rowIdx: 0,
          colIdx: 0,
          seatType: 'standard',
          fare: 20,
          status: SeatStatus.available,
        ),
        TripSeat(
          id: 's2',
          seatCode: '',
          deck: 1,
          rowIdx: 0,
          colIdx: 1,
          seatType: 'aisle',
          fare: 0,
          status: SeatStatus.available,
        ),
        TripSeat(
          id: 's3',
          seatCode: '1B',
          deck: 1,
          rowIdx: 0,
          colIdx: 2,
          seatType: 'standard',
          fare: 20,
          status: SeatStatus.booked,
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: RsTheme.light(),
        home: Scaffold(
          body: RsSeatMap(
            seatMap: map,
            selectedSeatCodes: const {},
            onSeatTap: (s) => tapped.add(s.seatCode),
          ),
        ),
      ),
    );

    await tester.tap(find.text('1A'));
    await tester.tap(find.text('1B'));
    expect(tapped, ['1A']);
  });
}
