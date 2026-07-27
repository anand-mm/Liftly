import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../workouts/data/workout_repository.dart';

class DashboardStats {
  final int totalWorkouts;
  final int weeklyWorkouts;
  // Note: Streak and other stats can be added here later

  DashboardStats({
    required this.totalWorkouts,
    required this.weeklyWorkouts,
  });
}

final dashboardStatsProvider = Provider<AsyncValue<DashboardStats>>((ref) {
  final workoutsAsync = ref.watch(workoutsWithDetailsProvider);
  
  return workoutsAsync.whenData((workouts) {
    final now = DateTime.now();
    // A simple week calculation (workouts in the last 7 days)
    final weeklyWorkouts = workouts.where((w) {
      final diff = now.difference(w.workout.date).inDays;
      return diff <= 7;
    }).length;

    return DashboardStats(
      totalWorkouts: workouts.length,
      weeklyWorkouts: weeklyWorkouts,
    );
  });
});

final suggestedRoutineProvider = FutureProvider<WorkoutWithDetails?>((ref) async {
  final repo = ref.watch(workoutRepositoryProvider);
  return repo.getWorkoutFromDaysAgo(7);
});
