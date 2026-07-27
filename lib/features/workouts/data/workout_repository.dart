import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' as drift;
import 'package:rxdart/rxdart.dart';
import '../../../core/database/database.dart';
import '../../../core/database/database_provider.dart';

final workoutRepositoryProvider = Provider<WorkoutRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return WorkoutRepository(db);
});

final workoutsWithDetailsProvider = StreamProvider<List<WorkoutWithDetails>>((ref) {
  final repo = ref.watch(workoutRepositoryProvider);
  return repo.watchWorkoutsWithDetails();
});

class WorkoutWithDetails {
  final Workout workout;
  final List<WorkoutSetWithExercise> sets;

  WorkoutWithDetails(this.workout, this.sets);
}

class WorkoutSetWithExercise {
  final WorkoutSet setDetails;
  final Exercise exercise;

  WorkoutSetWithExercise(this.setDetails, this.exercise);
}

class WorkoutRepository {
  final AppDatabase _db;

  WorkoutRepository(this._db);

  Future<int> saveWorkout(WorkoutsCompanion workout, List<WorkoutSetsCompanion> sets) async {
    return _db.transaction(() async {
      final workoutId = await _db.into(_db.workouts).insert(workout);
      
      for (var set in sets) {
        await _db.into(_db.workoutSets).insert(
          set.copyWith(workoutId: drift.Value(workoutId)),
        );
      }
      return workoutId;
    });
  }

  Stream<List<Workout>> watchAllWorkouts() {
    return (_db.select(_db.workouts)
      ..orderBy([(t) => drift.OrderingTerm.desc(t.date)])
    ).watch();
  }

  Stream<List<WorkoutWithDetails>> watchWorkoutsWithDetails() {
    final workoutQuery = _db.select(_db.workouts)
      ..orderBy([(t) => drift.OrderingTerm.desc(t.date)]);

    return workoutQuery.watch().switchMap((workouts) {
      if (workouts.isEmpty) {
        return Stream.value([]);
      }

      final workoutIds = workouts.map((w) => w.id).toList();

      final setsQuery = _db.select(_db.workoutSets).join([
        drift.innerJoin(
          _db.exercises,
          _db.exercises.id.equalsExp(_db.workoutSets.exerciseId),
        ),
      ])..where(_db.workoutSets.workoutId.isIn(workoutIds));

      return setsQuery.watch().map((rows) {
        final setsByWorkout = <int, List<WorkoutSetWithExercise>>{};
        for (final row in rows) {
          final set = row.readTable(_db.workoutSets);
          final exercise = row.readTable(_db.exercises);
          final wse = WorkoutSetWithExercise(set, exercise);
          setsByWorkout.putIfAbsent(set.workoutId, () => []).add(wse);
        }

        return workouts.map((workout) {
          return WorkoutWithDetails(workout, setsByWorkout[workout.id] ?? []);
        }).toList();
      });
    });
  }

  Future<List<WorkoutSet>> getRecentSetsForExercise(int exerciseId) async {
    // Get the most recent workout that included this exercise
    final mostRecentWorkoutIdQuery = _db.select(_db.workoutSets)
      ..where((t) => t.exerciseId.equals(exerciseId))
      ..orderBy([(t) => drift.OrderingTerm.desc(t.workoutId)])
      ..limit(1);
      
    final mostRecentSet = await mostRecentWorkoutIdQuery.getSingleOrNull();
    if (mostRecentSet == null) return [];

    // Return all sets from that specific workout for this exercise
    return (_db.select(_db.workoutSets)
      ..where((t) => t.workoutId.equals(mostRecentSet.workoutId) & t.exerciseId.equals(exerciseId))
      ..orderBy([(t) => drift.OrderingTerm.asc(t.setNumber)])
    ).get();
  }

  Future<WorkoutWithDetails?> getWorkoutFromDaysAgo(int days) async {
    final now = DateTime.now();
    final targetDate = DateTime(now.year, now.month, now.day - days);
    final nextDate = targetDate.add(const Duration(days: 1));

    final workoutQuery = _db.select(_db.workouts)
      ..where((t) => t.date.isBiggerOrEqualValue(targetDate) & t.date.isSmallerThanValue(nextDate))
      ..orderBy([(t) => drift.OrderingTerm.desc(t.date)])
      ..limit(1);

    final workout = await workoutQuery.getSingleOrNull();
    if (workout == null) return null;

    final setsQuery = _db.select(_db.workoutSets).join([
      drift.innerJoin(
        _db.exercises,
        _db.exercises.id.equalsExp(_db.workoutSets.exerciseId),
      ),
    ])..where(_db.workoutSets.workoutId.equals(workout.id));

    final rows = await setsQuery.get();
    final sets = rows.map((row) {
      return WorkoutSetWithExercise(
        row.readTable(_db.workoutSets),
        row.readTable(_db.exercises),
      );
    }).toList();

    return WorkoutWithDetails(workout, sets);
  }
}


