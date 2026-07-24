import 'dart:io';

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
  
  // Seed the database if it's empty
  Future<void> seedInitialData() async {
    final count = await customSelect('SELECT count(*) as c FROM exercises').getSingle();
    if (count.read<int>('c') == 0) {
      await batch((batch) {
        batch.insertAll(exercises, [
          ExercisesCompanion.insert(
            name: 'Bench Press',
            targetMuscle: 'Chest',
            secondaryMuscles: const Value('Triceps, Shoulders'),
            equipment: 'Barbell',
            difficulty: 'Intermediate',
            instructions: 'Lie on a flat bench. Grip the barbell slightly wider than shoulder-width. Lower the bar to your mid-chest, then press it back up until your arms are fully extended.',
            tips: const Value('Keep your feet flat on the ground. Retract your scapula.'),
          ),
          ExercisesCompanion.insert(
            name: 'Push Ups',
            targetMuscle: 'Chest',
            secondaryMuscles: const Value('Triceps, Shoulders, Core'),
            equipment: 'Bodyweight',
            difficulty: 'Beginner',
            instructions: 'Start in a plank position. Lower your body until your chest nearly touches the floor, then push yourself back up to the starting position.',
            tips: const Value('Keep your core tight and your body in a straight line.'),
          ),
          // We can add more exercises later
        ]);
      });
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
