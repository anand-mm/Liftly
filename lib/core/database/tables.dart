import 'package:drift/drift.dart';

class Exercises extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get exerciseId => text().nullable()(); // Added for external JSON id
  TextColumn get name => text()();
  TextColumn get category => text().nullable()(); // Added from JSON
  TextColumn get targetMuscle => text()(); // Mapped from mainMuscles
  TextColumn get secondaryMuscles => text().nullable()(); // Comma separated
  TextColumn get equipment => text()();
  TextColumn get difficulty => text()(); // Beginner, Intermediate, Advanced
  TextColumn get instructions => text()(); // Mapped from description
  TextColumn get tips => text().nullable()();
  TextColumn get pageUrl => text().nullable()(); // Added from JSON
  TextColumn get imageAsset => text().nullable()(); // Added from JSON
}

class Workouts extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()();
  IntColumn get durationSeconds => integer().nullable()();
  TextColumn get notes => text().nullable()();
}

class WorkoutSets extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get workoutId => integer().references(Workouts, #id)();
  IntColumn get exerciseId => integer().references(Exercises, #id)();
  IntColumn get setNumber => integer()();
  RealColumn get weight => real()();
  IntColumn get reps => integer()();
  IntColumn get restTimeSeconds => integer().nullable()();
}
