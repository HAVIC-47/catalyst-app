// 1.9.1: the last 30 days as a period (dashboard, Transactions filter, AI summaries).
import 'package:catalyst/util/format.dart';
import 'package:catalyst/util/range.dart';
import 'package:catalyst/widgets/charts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the last 30 days end today, and each step back is the 30 days before', () {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final w = rangeWindow(Range.last30, 0);
    expect(w.endKey, toDateKey(today));
    expect(w.startKey, toDateKey(DateTime(today.year, today.month, today.day - 29)));

    final back = rangeWindow(Range.last30, -1);
    expect(back.endKey, toDateKey(DateTime(today.year, today.month, today.day - 30)));
    expect(back.startKey, toDateKey(DateTime(today.year, today.month, today.day - 59)));
  });

  test('the AI summaries call it "30d"; the other periods keep their names', () {
    expect(Range.last30.apiName, '30d');
    expect(Range.month.apiName, 'month');
    expect(rangeName(Range.last30), 'Last 30 days');
  });

  test('the trend shows the 30 days one day at a time', () {
    final (points, _) = buildTrendPoints(const [], const [], Range.last30, 0);
    expect(points, hasLength(30));
    expect(points.last.key, rangeWindow(Range.last30, 0).endKey);
  });
}
