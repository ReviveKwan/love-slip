import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:love_slip/core/models/models.dart';
import 'package:love_slip/services/couple_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('create space and send letter', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = CoupleRepository(prefs);

    final me = await repo.signInGuest('阿狸');
    final space = await repo.createSpace(me.id);
    expect(space.inviteCode.length, 6);

    await repo.createDemoPartner(me.id, '小熊');
    final partner = repo.partnerOf(me.id);
    expect(partner?.nickname, '小熊');

    final letter = await repo.sendLetter(
      spaceId: space.id,
      fromUserId: me.id,
      body: '想你了',
    );
    expect(letter.body, '想你了');
    expect(Mood.love.emoji, isNotEmpty);
  });
}
