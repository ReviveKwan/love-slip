enum Mood {
  happy,
  love,
  calm,
  tired,
  sad,
  miss;

  String get emoji => switch (this) {
        Mood.happy => '😊',
        Mood.love => '🥰',
        Mood.calm => '😌',
        Mood.tired => '😮‍💨',
        Mood.sad => '😔',
        Mood.miss => '💭',
      };

  String get label => switch (this) {
        Mood.happy => '开心',
        Mood.love => '恋爱脑',
        Mood.calm => '平静',
        Mood.tired => '有点累',
        Mood.sad => '低落',
        Mood.miss => '想你',
      };

  static Mood fromName(String? name) {
    return Mood.values.firstWhere(
      (m) => m.name == name,
      orElse: () => Mood.calm,
    );
  }
}

class AppUser {
  AppUser({
    required this.id,
    required this.nickname,
    this.mood = Mood.calm,
    this.spaceId,
  });

  final String id;
  final String nickname;
  final Mood mood;
  final String? spaceId;

  AppUser copyWith({
    String? nickname,
    Mood? mood,
    String? spaceId,
    bool clearSpace = false,
  }) {
    return AppUser(
      id: id,
      nickname: nickname ?? this.nickname,
      mood: mood ?? this.mood,
      spaceId: clearSpace ? null : (spaceId ?? this.spaceId),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nickname': nickname,
        'mood': mood.name,
        'spaceId': spaceId,
      };

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'] as String,
        nickname: json['nickname'] as String,
        mood: Mood.fromName(json['mood'] as String?),
        spaceId: json['spaceId'] as String?,
      );
}

class CoupleSpace {
  CoupleSpace({
    required this.id,
    required this.inviteCode,
    required this.memberIds,
    required this.pairedAt,
    this.anniversary,
  });

  final String id;
  final String inviteCode;
  final List<String> memberIds;
  final DateTime pairedAt;
  final DateTime? anniversary;

  bool get isFull => memberIds.length >= 2;

  int get daysTogether {
    final start = anniversary ?? pairedAt;
    return DateTime.now().difference(start).inDays + 1;
  }

  CoupleSpace copyWith({
    List<String>? memberIds,
    DateTime? anniversary,
  }) {
    return CoupleSpace(
      id: id,
      inviteCode: inviteCode,
      memberIds: memberIds ?? this.memberIds,
      pairedAt: pairedAt,
      anniversary: anniversary ?? this.anniversary,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'inviteCode': inviteCode,
        'memberIds': memberIds,
        'pairedAt': pairedAt.toIso8601String(),
        'anniversary': anniversary?.toIso8601String(),
      };

  factory CoupleSpace.fromJson(Map<String, dynamic> json) => CoupleSpace(
        id: json['id'] as String,
        inviteCode: json['inviteCode'] as String,
        memberIds: (json['memberIds'] as List).cast<String>(),
        pairedAt: DateTime.parse(json['pairedAt'] as String),
        anniversary: json['anniversary'] != null
            ? DateTime.parse(json['anniversary'] as String)
            : null,
      );
}

class Letter {
  Letter({
    required this.id,
    required this.spaceId,
    required this.fromUserId,
    required this.body,
    required this.createdAt,
    this.read = false,
  });

  final String id;
  final String spaceId;
  final String fromUserId;
  final String body;
  final DateTime createdAt;
  final bool read;

  Letter copyWith({bool? read}) => Letter(
        id: id,
        spaceId: spaceId,
        fromUserId: fromUserId,
        body: body,
        createdAt: createdAt,
        read: read ?? this.read,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'spaceId': spaceId,
        'fromUserId': fromUserId,
        'body': body,
        'createdAt': createdAt.toIso8601String(),
        'read': read,
      };

  factory Letter.fromJson(Map<String, dynamic> json) => Letter(
        id: json['id'] as String,
        spaceId: json['spaceId'] as String,
        fromUserId: json['fromUserId'] as String,
        body: json['body'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        read: json['read'] as bool? ?? false,
      );
}
