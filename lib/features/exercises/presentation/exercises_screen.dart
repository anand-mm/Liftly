import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' as drift;
import '../data/exercise_repository.dart';
import 'exercise_details_screen.dart';
import 'add_exercise_screen.dart';
import '../../../core/database/database.dart';
import '../../workouts/presentation/active_workout_provider.dart';

class ExercisesScreen extends ConsumerWidget {
  const ExercisesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercisesAsyncValue = ref.watch(exercisesProvider);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            title: const Text(
              'Muscle Groups',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, letterSpacing: -0.5),
            ),
            centerTitle: false,
            floating: true,
            pinned: false,
            elevation: 0,
            actions: [
              IconButton(
                icon: const Icon(Icons.add),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AddExerciseScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
          exercisesAsyncValue.when(
            data: (exercises) {
              final musclesSet = {'Chest', 'Back', 'Legs', 'Shoulders'};
              for (var exercise in exercises) {
                final category = (exercise.category != null && exercise.category!.isNotEmpty) ? exercise.category! : exercise.targetMuscle;
                musclesSet.add(category);
              }
              final muscles = musclesSet.toList();
              muscles.sort();

              return SliverPadding(
                padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 8.0, bottom: 120.0),
                sliver: SliverList.builder(
                  itemCount: muscles.length,
                  itemBuilder: (context, index) {
                    final muscle = muscles[index];
                    final count = exercises.where((e) => ((e.category != null && e.category!.isNotEmpty) ? e.category : e.targetMuscle) == muscle).length;
                    return _MuscleCard(muscle: muscle, exerciseCount: count);
                  },
                ),
              );
            },
            loading: () => const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, stack) => SliverFillRemaining(
              child: Center(child: Text('Error: $error')),
            ),
          ),
        ],
      ),
    );
  }
}

class MuscleExercisesScreen extends ConsumerWidget {
  final String muscle;
  const MuscleExercisesScreen({super.key, required this.muscle});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercisesAsyncValue = ref.watch(exercisesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('$muscle Exercises'),
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios),onPressed: ()=> Navigator.pop(context),),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AddExerciseScreen(initialMuscle: muscle),
                ),
              );
            },
          ),
        ],
      ),
      body: exercisesAsyncValue.when(
        data: (exercises) {
          final muscleExercises = exercises.where((e) => ((e.category != null && e.category!.isNotEmpty) ? e.category : e.targetMuscle) == muscle).toList();
          
          if (muscleExercises.isEmpty) {
             return Center(
               child: Column(
                 mainAxisSize: MainAxisSize.min,
                 children: [
                   Text('No $muscle exercises found.', style: Theme.of(context).textTheme.titleMedium),
                   const SizedBox(height: 16),
                   ElevatedButton.icon(
                     onPressed: () {
                       Navigator.push(
                         context,
                         MaterialPageRoute(
                           builder: (context) => AddExerciseScreen(initialMuscle: muscle),
                         ),
                       );
                     },
                     icon: const Icon(Icons.add),
                     label: const Text('Add Exercise'),
                   ),
                 ],
               ),
             );
          }
          
          return GridView.builder(
            padding: const EdgeInsets.all(16.0),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.8,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
            ),
            itemCount: muscleExercises.length,
            itemBuilder: (context, index) {
              return _ExerciseCard(exercise: muscleExercises[index]);
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Error: $error')),
      ),
    );
  }
}

class _MuscleCard extends StatelessWidget {
  final String muscle;
  final int exerciseCount;

  const _MuscleCard({required this.muscle, required this.exerciseCount});

  IconData _getMuscleIcon(String muscle) {
    final m = muscle.toLowerCase();
    if (m.contains('chest')) return Icons.monitor_weight_outlined;
    if (m.contains('back')) return Icons.accessibility_new_outlined;
    if (m.contains('leg') || m.contains('quad') || m.contains('ham')) return Icons.directions_run_outlined;
    if (m.contains('shoulder') || m.contains('delt')) return Icons.accessibility_outlined;
    if (m.contains('arm') || m.contains('bicep') || m.contains('tricep')) return Icons.fitness_center;
    if (m.contains('core') || m.contains('abs')) return Icons.sports_gymnastics;
    if (m.contains('cardio')) return Icons.favorite_border;
    return Icons.fitness_center;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MuscleExercisesScreen(muscle: muscle),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                _getMuscleIcon(muscle),
                color: Theme.of(context).colorScheme.onPrimaryContainer,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    muscle,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$exerciseCount Exercises',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.grey[400]),
          ],
        ),
      ),
    );
  }
}

class _ExerciseCard extends ConsumerWidget {
  final Exercise exercise;

  const _ExerciseCard({required this.exercise});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ExerciseDetailsScreen(exercise: exercise),
          ),
        );
      },
      child: Hero(
        tag: 'exercise_image_${exercise.id}',
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Background Image
              if (exercise.imageAsset != null && exercise.imageAsset!.isNotEmpty)
                exercise.imageAsset!.startsWith('assets/') 
                  ? Image.asset(
                      exercise.imageAsset!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => 
                        const Center(child: Icon(Icons.fitness_center, size: 40, color: Colors.grey)),
                    )
                  : Image.file(
                      File(exercise.imageAsset!),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => 
                        const Center(child: Icon(Icons.broken_image, size: 40, color: Colors.grey)),
                    )
              else
                const Center(child: Icon(Icons.fitness_center, size: 40, color: Colors.grey)),
                
              // Gradient Overlay (Darker for readability)
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.4, 1.0],
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.9),
                    ],
                  ),
                ),
              ),
              
              // Text Content
              Positioned(
                bottom: 12,
                left: 12,
                right: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      exercise.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        height: 1.2,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    // Simplified Subtitle: Equipment & Difficulty tags
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        if (exercise.equipment.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primary,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              exercise.equipment,
                              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ),
                        if (exercise.difficulty.isNotEmpty && exercise.difficulty.toLowerCase() != 'unknown')
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              exercise.difficulty,
                              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              
              // Quick Add Action
              Positioned(
                top: 8,
                right: 8,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      final notifier = ref.read(activeWorkoutProvider.notifier);
                      final state = ref.read(activeWorkoutProvider);
                      
                      if (!state.isActive) {
                        notifier.startWorkout([exercise]);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Started new workout with ${exercise.name}'),
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: Theme.of(context).colorScheme.primary,
                          ),
                        );
                      } else {
                        notifier.addExercise(exercise);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Added ${exercise.name} to active workout'),
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: Theme.of(context).colorScheme.primary,
                          ),
                        );
                      }
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.add, color: Colors.white, size: 20),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
