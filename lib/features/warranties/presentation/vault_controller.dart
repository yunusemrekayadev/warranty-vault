import 'package:flutter/foundation.dart';

import '../domain/warranty.dart';
import '../domain/warranty_repository.dart';

class VaultController extends ChangeNotifier {
  VaultController(this.repository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final WarrantyRepository repository;
  final DateTime Function() _clock;
  DateTime get today => calendarDay(_clock());
  List<Warranty> records = const [];
  VaultIssue? issue;
  bool loading = true;
  int _revision = 0;

  Future<void> load() async {
    final revision = ++_revision;
    loading = true;
    notifyListeners();
    final result = await repository.list();
    if (revision != _revision) return;
    switch (result) {
      case Success(:final value):
        records = List.unmodifiable(value);
        issue = null;
      case Failure(:final issue):
        this.issue = issue;
    }
    loading = false;
    notifyListeners();
  }

  Warranty? find(String id) {
    for (final record in records) {
      if (record.id == id) return record;
    }
    return null;
  }

  Future<VaultResult<Warranty>> save(WarrantyInput input, {String? id}) async {
    final result = await repository.save(input, id: id);
    if (result is Success<Warranty>) await load();
    return result;
  }

  @override
  void dispose() {
    _revision++;
    super.dispose();
  }
}
