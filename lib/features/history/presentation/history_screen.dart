import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../workouts/data/workout_repository.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workoutsAsync = ref.watch(workoutsWithDetailsProvider);

    return Scaffold(
      body: workoutsAsync.when(
        data: (workouts) {
          if (workouts.isEmpty) {
            return const Center(child: Text('No workouts logged yet.'));
          }
          return ListView.builder(
            itemCount: workouts.length,
            itemBuilder: (context, index) {
              final workoutWithDetails = workouts[index];
              final workout = workoutWithDetails.workout;
              final sets = workoutWithDetails.sets;
              
              // Group sets by exercise
              final Map<String, int> volumeByExercise = {};
              for (var s in sets) {
                final exName = s.exercise.name;
                volumeByExercise[exName] = (volumeByExercise[exName] ?? 0) + 1;
              }

              final subtitleText = volumeByExercise.entries
                  .map((e) => '${e.value} sets of ${e.key}')
                  .join(', ');

              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DateFormat('EEEE, MMM d, yyyy - h:mm a').format(workout.date),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 8),
                      if (workout.notes != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Text(
                            'Notes: ${workout.notes}',
                            style: const TextStyle(fontStyle: FontStyle.italic),
                          ),
                        ),
                      Text(subtitleText.isEmpty ? 'Empty workout' : subtitleText),
                    ],
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Center(child: Text('Error: $e')),
      ),
    );
  }
}
