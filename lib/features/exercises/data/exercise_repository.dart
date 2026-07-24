import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database.dart';
import '../../../core/database/database_provider.dart';

final exerciseRepositoryProvider = Provider<ExerciseRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return ExerciseRepository(db);
});

final exercisesProvider = StreamProvider<List<Exercise>>((ref) {
  final repo = ref.watch(exerciseRepositoryProvider);
  return repo.watchAllExercises();
});

class ExerciseRepository {
  final AppDatabase _db;

  ExerciseRepository(this._db);

  Stream<List<Exercise>> watchAllExercises() {
    return _db.select(_db.exercises).watch();
  }

  Future<List<Exercise>> getExercisesByMuscleGroup(String muscle) {
    return (_db.select(_db.exercises)..where((t) => t.targetMuscle.equals(muscle))).get();
  }

  Future<int> addExercise(ExercisesCompanion entry) {
    return _db.into(_db.exercises).insert(entry);
  }
}
