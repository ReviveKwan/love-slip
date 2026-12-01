import 'package:flutter_test/flutter_test.dart';

import 'package:love_slip/core/models/models.dart';

void main() {
  test('mood emoji available', () {
    expect(Mood.love.emoji, isNotEmpty);
    expect(Mood.happy.label, '开心');
  });
}
