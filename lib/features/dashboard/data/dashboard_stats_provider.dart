import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../workouts/data/workout_repository.dart';

class DashboardStats {
  final int totalWorkouts;
  final int weeklyWorkouts;
  final List<bool> weeklyConsistency; // 7 days, true if trained
  final WorkoutWithDetails? lastWorkout;

  DashboardStats({
    required this.totalWorkouts,
    required this.weeklyWorkouts,
    required this.weeklyConsistency,
    required this.lastWorkout,
  });
}

final dashboardStatsProvider = Provider<AsyncValue<DashboardStats>>((ref) {
  final workoutsAsync = ref.watch(workoutsWithDetailsProvider);
  
  return workoutsAsync.whenData((workouts) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    
    // A simple week calculation (workouts in the last 7 days)
    final weeklyWorkouts = workouts.where((w) {
      final diff = now.difference(w.workout.date).inDays;
      return diff <= 7;
    }).length;

    // Consistency for the last 7 days (index 0 = 6 days ago, index 6 = today)
    List<bool> consistency = List.filled(7, false);
    for (var w in workouts) {
      final wDate = DateTime(w.workout.date.year, w.workout.date.month, w.workout.date.day);
      final diffDays = today.difference(wDate).inDays;
      if (diffDays >= 0 && diffDays < 7) {
        // Today is diffDays = 0, which corresponds to index 6
        consistency[6 - diffDays] = true;
      }
    }

    final lastWorkout = workouts.isNotEmpty ? workouts.first : null;

    return DashboardStats(
      totalWorkouts: workouts.length,
      weeklyWorkouts: weeklyWorkouts,
      weeklyConsistency: consistency,
      lastWorkout: lastWorkout,
    );
  });
});

final suggestedRoutineProvider = FutureProvider<WorkoutWithDetails?>((ref) async {
  final repo = ref.watch(workoutRepositoryProvider);
  return repo.getWorkoutFromDaysAgo(7);
});
