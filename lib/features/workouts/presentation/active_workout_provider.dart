import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' as drift;
import '../../../core/database/database.dart';
import '../data/workout_repository.dart';

class ActiveSetData {
  int setNumber;
  String previous;
  double weight;
  int reps;
  bool isCompleted;

  ActiveSetData({
    required this.setNumber,
    this.previous = '-',
    this.weight = 0.0,
    this.reps = 0,
    this.isCompleted = false,
  });

  ActiveSetData copyWith({
    int? setNumber,
    String? previous,
    double? weight,
    int? reps,
    bool? isCompleted,
  }) {
    return ActiveSetData(
      setNumber: setNumber ?? this.setNumber,
      previous: previous ?? this.previous,
      weight: weight ?? this.weight,
      reps: reps ?? this.reps,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

class ActiveExerciseData {
  final Exercise exercise;
  final List<ActiveSetData> sets;

  ActiveExerciseData({
    required this.exercise,
    required this.sets,
  });

  ActiveExerciseData copyWith({
    Exercise? exercise,
    List<ActiveSetData>? sets,
  }) {
    return ActiveExerciseData(
      exercise: exercise ?? this.exercise,
      sets: sets ?? this.sets,
    );
  }
}

class ActiveWorkoutState {
  final bool isActive;
  final DateTime? startTime;
  final List<ActiveExerciseData> exercises;
  final String notes;

  ActiveWorkoutState({
    this.isActive = false,
    this.startTime,
    this.exercises = const [],
    this.notes = '',
  });

  ActiveWorkoutState copyWith({
    bool? isActive,
    DateTime? startTime,
    List<ActiveExerciseData>? exercises,
    String? notes,
  }) {
    return ActiveWorkoutState(
      isActive: isActive ?? this.isActive,
      startTime: startTime ?? this.startTime,
      exercises: exercises ?? this.exercises,
      notes: notes ?? this.notes,
    );
  }
}

class ActiveWorkoutNotifier extends Notifier<ActiveWorkoutState> {
  @override
  ActiveWorkoutState build() {
    return ActiveWorkoutState();
  }

  void startWorkout(List<Exercise> initialExercises) {
    state = ActiveWorkoutState(
      isActive: true,
      startTime: DateTime.now(),
      exercises: [],
    );
    for (var ex in initialExercises) {
      addExercise(ex);
    }
  }

  void addExercise(Exercise ex) {
    // Check if it already exists
    if (state.exercises.any((e) => e.exercise.id == ex.id)) return;

    final newExercise = ActiveExerciseData(
      exercise: ex,
      sets: [ActiveSetData(setNumber: 1)],
    );

    state = state.copyWith(
      exercises: [...state.exercises, newExercise],
    );

    // Fetch previous data asynchronously
    _fetchPreviousData(state.exercises.length - 1, ex.id);
  }

  Future<void> _fetchPreviousData(int exerciseIndex, int exerciseId) async {
    final repo = ref.read(workoutRepositoryProvider);
    final recentSets = await repo.getRecentSetsForExercise(exerciseId);

    if (recentSets.isEmpty) return;
    
    // We need to re-check if the exercise is still at the same index
    if (exerciseIndex >= state.exercises.length || state.exercises[exerciseIndex].exercise.id != exerciseId) {
      return;
    }

    final newExercises = List<ActiveExerciseData>.from(state.exercises);
    final exerciseData = newExercises[exerciseIndex];
    final newSets = List<ActiveSetData>.from(exerciseData.sets);

    for (int i = 0; i < newSets.length; i++) {
      final setNum = newSets[i].setNumber;
      final match = recentSets.where((s) => s.setNumber == setNum).firstOrNull;
      if (match != null) {
        newSets[i] = newSets[i].copyWith(
          previous: '${match.weight}kg × ${match.reps}',
          weight: (newSets[i].weight == 0 && newSets[i].reps == 0) ? match.weight : newSets[i].weight,
          reps: (newSets[i].weight == 0 && newSets[i].reps == 0) ? match.reps : newSets[i].reps,
        );
      }
    }

    newExercises[exerciseIndex] = exerciseData.copyWith(sets: newSets);
    state = state.copyWith(exercises: newExercises);
  }

  void removeExercise(int index) {
    final newExercises = List<ActiveExerciseData>.from(state.exercises);
    newExercises.removeAt(index);
    state = state.copyWith(exercises: newExercises);
  }

  void addSet(int exerciseIndex) {
    final newExercises = List<ActiveExerciseData>.from(state.exercises);
    final exData = newExercises[exerciseIndex];
    final newSets = List<ActiveSetData>.from(exData.sets);
    
    newSets.add(ActiveSetData(setNumber: newSets.length + 1));
    newExercises[exerciseIndex] = exData.copyWith(sets: newSets);
    
    state = state.copyWith(exercises: newExercises);
  }

  void updateSet(int exerciseIndex, int setIndex, {double? weight, int? reps, bool? isCompleted}) {
    final newExercises = List<ActiveExerciseData>.from(state.exercises);
    final exData = newExercises[exerciseIndex];
    final newSets = List<ActiveSetData>.from(exData.sets);
    
    newSets[setIndex] = newSets[setIndex].copyWith(
      weight: weight,
      reps: reps,
      isCompleted: isCompleted,
    );
    
    newExercises[exerciseIndex] = exData.copyWith(sets: newSets);
    state = state.copyWith(exercises: newExercises);
  }
  
  void updateNotes(String notes) {
    state = state.copyWith(notes: notes);
  }

  Future<bool> finishWorkout() async {
    final List<WorkoutSet> completedSetsToSave = [];

    for (var exData in state.exercises) {
      for (var set in exData.sets) {
        if (set.isCompleted && set.weight > 0 && set.reps > 0) {
          completedSetsToSave.add(
            WorkoutSet(
              id: 0,
              workoutId: 0,
              exerciseId: exData.exercise.id,
              setNumber: set.setNumber,
              weight: set.weight,
              reps: set.reps,
              restTimeSeconds: null,
            ),
          );
        }
      }
    }

    if (completedSetsToSave.isEmpty) {
      // Nothing completed to save, just cancel
      cancelWorkout();
      return true;
    }

    final repo = ref.read(workoutRepositoryProvider);
    final setsCompanion = completedSetsToSave.map((s) => WorkoutSetsCompanion(
      exerciseId: drift.Value(s.exerciseId),
      setNumber: drift.Value(s.setNumber),
      weight: drift.Value(s.weight),
      reps: drift.Value(s.reps),
    )).toList();

    final notes = state.notes.isNotEmpty ? state.notes : 'Quick Workout';
    // optionally use state.startTime for duration

    await repo.saveWorkout(
      WorkoutsCompanion(
        date: drift.Value(DateTime.now()),
        notes: drift.Value(notes),
      ),
      setsCompanion,
    );

    cancelWorkout();
    return true;
  }

  void cancelWorkout() {
    state = ActiveWorkoutState();
  }
}

final activeWorkoutProvider = NotifierProvider<ActiveWorkoutNotifier, ActiveWorkoutState>(() {
  return ActiveWorkoutNotifier();
});
