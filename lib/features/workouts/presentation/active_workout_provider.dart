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
  final DateTime? restTimerEndTime;
  final int restDurationSeconds;

  final bool isPaused;
  final Duration pausedDuration;
  final DateTime? pauseStartTime;

  ActiveWorkoutState({
    this.isActive = false,
    this.startTime,
    this.exercises = const [],
    this.notes = '',
    this.restTimerEndTime,
    this.restDurationSeconds = 90,
    this.isPaused = false,
    this.pausedDuration = Duration.zero,
    this.pauseStartTime,
  });

  ActiveWorkoutState copyWith({
    bool? isActive,
    DateTime? startTime,
    List<ActiveExerciseData>? exercises,
    String? notes,
    DateTime? restTimerEndTime,
    bool clearRestTimer = false,
    int? restDurationSeconds,
    bool? isPaused,
    Duration? pausedDuration,
    bool clearPauseStartTime = false,
    DateTime? pauseStartTime,
  }) {
    return ActiveWorkoutState(
      isActive: isActive ?? this.isActive,
      startTime: startTime ?? this.startTime,
      exercises: exercises ?? this.exercises,
      notes: notes ?? this.notes,
      restTimerEndTime: clearRestTimer ? null : (restTimerEndTime ?? this.restTimerEndTime),
      restDurationSeconds: restDurationSeconds ?? this.restDurationSeconds,
      isPaused: isPaused ?? this.isPaused,
      pausedDuration: pausedDuration ?? this.pausedDuration,
      pauseStartTime: clearPauseStartTime ? null : (pauseStartTime ?? this.pauseStartTime),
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

  void pauseWorkout() {
    if (!state.isActive || state.isPaused) return;
    state = state.copyWith(
      isPaused: true,
      pauseStartTime: DateTime.now(),
      // Also clear rest timer if active
      clearRestTimer: true,
    );
  }

  void resumeWorkout() {
    if (!state.isActive || !state.isPaused || state.pauseStartTime == null) return;
    final pauseTime = DateTime.now().difference(state.pauseStartTime!);
    state = state.copyWith(
      isPaused: false,
      pausedDuration: state.pausedDuration + pauseTime,
      clearPauseStartTime: true,
    );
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
          previous: '${match.weight.toStringAsFixed(match.weight.truncateToDouble() == match.weight ? 0 : 1)}kg × ${match.reps}',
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
    
    // Auto-fill from previous set in the same workout if available
    double lastWeight = 0;
    int lastReps = 0;
    if (newSets.isNotEmpty) {
      lastWeight = newSets.last.weight;
      lastReps = newSets.last.reps;
    }
    
    newSets.add(ActiveSetData(
      setNumber: newSets.length + 1,
      weight: lastWeight,
      reps: lastReps,
    ));
    newExercises[exerciseIndex] = exData.copyWith(sets: newSets);
    
    state = state.copyWith(exercises: newExercises);
    // Also try to fetch previous history for this new set
    _fetchPreviousData(exerciseIndex, exData.exercise.id);
  }

  void updateSet(int exerciseIndex, int setIndex, {double? weight, int? reps, bool? isCompleted}) {
    final newExercises = List<ActiveExerciseData>.from(state.exercises);
    final exData = newExercises[exerciseIndex];
    final newSets = List<ActiveSetData>.from(exData.sets);
    
    final wasCompleted = newSets[setIndex].isCompleted;
    newSets[setIndex] = newSets[setIndex].copyWith(
      weight: weight,
      reps: reps,
      isCompleted: isCompleted,
    );
    
    newExercises[exerciseIndex] = exData.copyWith(sets: newSets);
    
    // Check if we just completed a set to start rest timer
    if (isCompleted == true && !wasCompleted) {
      state = state.copyWith(
        exercises: newExercises,
        restTimerEndTime: DateTime.now().add(Duration(seconds: state.restDurationSeconds)),
      );
    } else {
      state = state.copyWith(exercises: newExercises);
    }
  }
  
  void updateNotes(String notes) {
    state = state.copyWith(notes: notes);
  }

  void clearRestTimer() {
    state = state.copyWith(clearRestTimer: true);
  }

  Future<bool> finishWorkout() async {
    final List<WorkoutSet> completedSetsToSave = [];

    for (var exData in state.exercises) {
      for (var set in exData.sets) {
        if (set.isCompleted && (set.weight > 0 || set.reps > 0)) {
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

    await repo.saveWorkout(
      WorkoutsCompanion(
        date: drift.Value(DateTime.now()),
        notes: drift.Value(notes),
        durationSeconds: drift.Value(
          DateTime.now().difference(state.startTime ?? DateTime.now()).inSeconds - state.pausedDuration.inSeconds
        ),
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
