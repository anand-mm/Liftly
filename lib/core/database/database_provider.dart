import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'database.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  
  // Seed initial data when database is created
  db.seedInitialData();
  
  ref.onDispose(() {
    db.close();
  });
  return db;
});
