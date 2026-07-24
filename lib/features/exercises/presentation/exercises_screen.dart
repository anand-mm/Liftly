import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/exercise_repository.dart';
import '../../../core/database/database.dart';

class ExercisesScreen extends ConsumerWidget {
  const ExercisesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercisesAsyncValue = ref.watch(exercisesProvider);

    return Scaffold(
      body: exercisesAsyncValue.when(
        data: (exercises) {
          if (exercises.isEmpty) {
            return const Center(child: Text('No exercises found.'));
          }
          return ListView.builder(
            itemCount: exercises.length,
            itemBuilder: (context, index) {
              final exercise = exercises[index];
              return Card(
                child: ListTile(
                  title: Text(exercise.name),
                  subtitle: Text('${exercise.targetMuscle} • ${exercise.equipment}'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    // Navigate to details
                  },
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Error: $error')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          _showAddExerciseDialog(context, ref);
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddExerciseDialog(BuildContext context, WidgetRef ref) {
    final nameController = TextEditingController();
    final muscleController = TextEditingController();
    final equipmentController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Add Custom Exercise'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Exercise Name'),
              ),
              TextField(
                controller: muscleController,
                decoration: const InputDecoration(labelText: 'Target Muscle (e.g. Chest)'),
              ),
              TextField(
                controller: equipmentController,
                decoration: const InputDecoration(labelText: 'Equipment (e.g. Barbell, Dumbbell)'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameController.text.isNotEmpty && muscleController.text.isNotEmpty) {
                  final repo = ref.read(exerciseRepositoryProvider);
                  await repo.addExercise(ExercisesCompanion.insert(
                    name: nameController.text.trim(),
                    targetMuscle: muscleController.text.trim(),
                    equipment: equipmentController.text.isNotEmpty ? equipmentController.text.trim() : 'Bodyweight',
                    difficulty: 'Beginner',
                    instructions: 'User added exercise.',
                  ));
                  if (context.mounted) Navigator.pop(context);
                }
              },
              child: const Text('Add'),
            ),
          ],
        );
      }
    );
  }
}
