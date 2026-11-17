class TripStopPlan {
  const TripStopPlan({this.start, this.minutes = 60, this.note = ''});

  final DateTime? start;
  final int minutes;
  final String note;

  DateTime? get end => start?.add(Duration(minutes: minutes));

  Map<String, Object?> toMap() => {
    'start': start?.toIso8601String(),
    'minutes': minutes,
    'note': note,
  };

  factory TripStopPlan.fromMap(Map<String, dynamic> map) => TripStopPlan(
    start: DateTime.tryParse(map['start'] as String? ?? ''),
    minutes: (map['minutes'] as int? ?? 60).clamp(1, 1440),
    note: map['note'] as String? ?? '',
  );
}

class TripExpense {
  const TripExpense({
    required this.label,
    required this.category,
    required this.paise,
    this.paidBy,
    this.splitAmong = const [],
  });

  final String label;
  final String category;
  final int paise;
  final String? paidBy;
  final List<String> splitAmong;

  Map<String, Object?> toMap() => {
    'label': label,
    'category': category,
    'paise': paise,
    'paidBy': paidBy,
    'splitAmong': splitAmong,
  };

  factory TripExpense.fromMap(Map<String, dynamic> map) => TripExpense(
    label: map['label'] as String,
    category: map['category'] as String,
    paise: map['paise'] as int,
    paidBy: map['paidBy'] as String?,
    splitAmong:
        (map['splitAmong'] as List?)?.whereType<String>().toList() ?? [],
  );
}

class TripPlan {
  const TripPlan({
    this.meetingPoint = '',
    this.bookingReferences = '',
    this.notes = '',
    this.stopPlans = const {},
    this.estimates = const {},
    this.expenses = const [],
    this.people = const [],
    this.votes = const {},
    this.assignments = const {},
    this.groupId,
  });

  final String meetingPoint;
  final String bookingReferences;
  final String notes;
  final Map<String, TripStopPlan> stopPlans;
  final Map<String, int> estimates;
  final List<TripExpense> expenses;
  final List<String> people;
  final Map<String, Set<String>> votes;
  final Map<String, String> assignments;
  final String? groupId;

  TripPlan copyWith({
    String? meetingPoint,
    String? bookingReferences,
    String? notes,
    Map<String, TripStopPlan>? stopPlans,
    Map<String, int>? estimates,
    List<TripExpense>? expenses,
    List<String>? people,
    Map<String, Set<String>>? votes,
    Map<String, String>? assignments,
    String? groupId,
  }) => TripPlan(
    meetingPoint: meetingPoint ?? this.meetingPoint,
    bookingReferences: bookingReferences ?? this.bookingReferences,
    notes: notes ?? this.notes,
    stopPlans: stopPlans ?? this.stopPlans,
    estimates: estimates ?? this.estimates,
    expenses: expenses ?? this.expenses,
    people: people ?? this.people,
    votes: votes ?? this.votes,
    assignments: assignments ?? this.assignments,
    groupId: groupId ?? this.groupId,
  );

  Map<String, Object?> toMap() => {
    'meetingPoint': meetingPoint,
    'bookingReferences': bookingReferences,
    'notes': notes,
    'stopPlans': stopPlans.map((id, plan) => MapEntry(id, plan.toMap())),
    'estimates': estimates,
    'expenses': expenses.map((expense) => expense.toMap()).toList(),
    'people': people,
    'votes': votes.map((id, names) => MapEntry(id, names.toList())),
    'assignments': assignments,
    'groupId': groupId,
  };

  factory TripPlan.fromMap(Map<String, dynamic> map) => TripPlan(
    meetingPoint: map['meetingPoint'] as String? ?? '',
    bookingReferences: map['bookingReferences'] as String? ?? '',
    notes: map['notes'] as String? ?? '',
    stopPlans: (map['stopPlans'] as Map<String, dynamic>? ?? {}).map(
      (id, data) =>
          MapEntry(id, TripStopPlan.fromMap(data as Map<String, dynamic>)),
    ),
    estimates: (map['estimates'] as Map<String, dynamic>? ?? {})
        .cast<String, int>(),
    expenses: (map['expenses'] as List? ?? [])
        .map((item) => TripExpense.fromMap(item as Map<String, dynamic>))
        .toList(),
    people: (map['people'] as List?)?.whereType<String>().toList() ?? [],
    votes: (map['votes'] as Map<String, dynamic>? ?? {}).map(
      (id, names) => MapEntry(id, (names as List).whereType<String>().toSet()),
    ),
    assignments: (map['assignments'] as Map<String, dynamic>? ?? {})
        .cast<String, String>(),
    groupId: map['groupId'] as String?,
  );

  Set<String> overlappingStops(Iterable<String> ids) {
    final scheduled = ids.where((id) => stopPlans[id]?.start != null).toList()
      ..sort((a, b) => stopPlans[a]!.start!.compareTo(stopPlans[b]!.start!));
    final conflicts = <String>{};
    for (var i = 0; i < scheduled.length; i++) {
      final current = scheduled[i];
      final end = stopPlans[current]!.end!;
      for (final next in scheduled.skip(i + 1)) {
        if (!stopPlans[next]!.start!.isBefore(end)) break;
        conflicts.addAll([current, next]);
      }
    }
    return conflicts;
  }

  Map<String, int> get balances {
    final totals = <String, int>{for (final person in people) person: 0};
    for (final expense in expenses) {
      final payer = expense.paidBy;
      final members = expense.splitAmong.toSet().toList()..sort();
      if (payer == null || members.isEmpty) continue;
      totals.update(
        payer,
        (value) => value + expense.paise,
        ifAbsent: () => expense.paise,
      );
      final share = expense.paise ~/ members.length;
      final remainder = expense.paise % members.length;
      for (final (index, member) in members.indexed) {
        final owed = share + (index < remainder ? 1 : 0);
        totals.update(member, (value) => value - owed, ifAbsent: () => -owed);
      }
    }
    return totals;
  }
}
