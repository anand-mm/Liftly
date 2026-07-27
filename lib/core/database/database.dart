import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import 'tables.dart';

part 'database.g.dart';

@DriftDatabase(tables: [Exercises, Workouts, WorkoutSets])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  // Add a DAO or basic methods here if needed, or create separate DAOs.
  
  // Seed the database if it's empty (and sanitize existing data)
  Future<void> seedInitialData() async {
    try {
      // Ensure any previously seeded dirty data is scrubbed
      await customStatement("UPDATE exercises SET target_muscle = REPLACE(target_muscle, ', Contact US, Privacy Policy, Refund Policy, Simply Fitness', '')");
      await customStatement("UPDATE exercises SET secondary_muscles = REPLACE(secondary_muscles, ', Contact US, Privacy Policy, Refund Policy, Simply Fitness', '')");
      await customStatement("UPDATE exercises SET target_muscle = REPLACE(target_muscle, ', ,', ',')");
      await customStatement("UPDATE exercises SET secondary_muscles = REPLACE(secondary_muscles, ', ,', ',')");
    } catch (e) {
      // Ignore if table doesn't exist yet
    }

    final count = await customSelect('SELECT count(*) as c FROM exercises WHERE exercise_id IS NOT NULL').getSingle();
    if (count.read<int>('c') == 0) {
      try {
        final String response = await rootBundle.loadString('assets/data/exercises.json');
        final List<dynamic> data = json.decode(response);
        
        final exerciseEntries = data.map((json) {
          return ExercisesCompanion.insert(
            exerciseId: Value(json['id'] as String?),
            category: Value(json['category'] as String?),
            name: json['name'] as String? ?? 'Unknown',
            targetMuscle: json['mainMuscles'] as String? ?? 'Unknown',
            secondaryMuscles: Value(json['secondaryMuscles'] as String?),
            equipment: json['category'] as String? ?? 'Unknown', // Using category as equipment mapping since we didn't have equipment in JSON
            difficulty: 'Intermediate', // Default
            instructions: json['description'] as String? ?? '',
            pageUrl: Value(json['pageUrl'] as String?),
            imageAsset: Value(json['imageAsset'] as String?),
          );
        }).toList();

        await batch((batch) {
          batch.insertAll(exercises, exerciseEntries);
        });
      } catch (e) {
        // Fallback or error handling
        print('Error parsing exercises: $e');
      }
    }
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'gym_assistant.sqlite'));

    final cachebase = (await getTemporaryDirectory()).path;
    sqlite3.tempDirectory = cachebase;

    return NativeDatabase.createInBackground(file);
  });
}
