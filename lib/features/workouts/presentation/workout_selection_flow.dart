import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database.dart';
import '../../exercises/data/exercise_repository.dart';
import '../../exercises/presentation/add_exercise_screen.dart';
import 'active_workout_screen.dart';
import 'active_workout_provider.dart';

class WorkoutMuscleSelectionScreen extends ConsumerWidget {
  final bool isPicker;

  const WorkoutMuscleSelectionScreen({super.key, this.isPicker = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercisesAsyncValue = ref.watch(exercisesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Muscle Group'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: exercisesAsyncValue.when(
        data: (exercises) {
          final musclesSet = {'Chest', 'Back', 'Legs', 'Shoulders'};
          for (var exercise in exercises) {
            final category = (exercise.category != null && exercise.category!.isNotEmpty) 
                ? exercise.category! 
                : exercise.targetMuscle;
            musclesSet.add(category);
          }
          final muscles = musclesSet.toList()..sort();

          return GridView.builder(
            padding: const EdgeInsets.all(16.0),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 1.2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
            ),
            itemCount: muscles.length,
            itemBuilder: (context, index) {
              final muscle = muscles[index];
              final count = exercises.where((e) => ((e.category != null && e.category!.isNotEmpty) ? e.category : e.targetMuscle) == muscle).length;
              
              return _MuscleCard(
                muscle: muscle, 
                exerciseCount: count,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => WorkoutExerciseSelectionScreen(
                        muscle: muscle,
                        isPicker: isPicker,
                      ),
                    ),
                  );
                },
              );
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
  final VoidCallback onTap;

  const _MuscleCard({required this.muscle, required this.exerciseCount, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Theme.of(context).colorScheme.primary.withValues(alpha: 0.8),
              Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.8),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              muscle,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$exerciseCount Exercises',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WorkoutExerciseSelectionScreen extends ConsumerStatefulWidget {
  final String muscle;
  final bool isPicker;

  const WorkoutExerciseSelectionScreen({
    super.key, 
    required this.muscle,
    required this.isPicker,
  });

  @override
  ConsumerState<WorkoutExerciseSelectionScreen> createState() => _WorkoutExerciseSelectionScreenState();
}

class _WorkoutExerciseSelectionScreenState extends ConsumerState<WorkoutExerciseSelectionScreen> {
  final Set<Exercise> _selectedExercises = {};

  void _onDone() {
    if (_selectedExercises.isEmpty) return;

    if (widget.isPicker) {
      Navigator.pop(context); // pop Exercise screen
      Navigator.pop(context, _selectedExercises.toList()); // pop Muscle screen with result
    } else {
      // Start a new workout globally
      ref.read(activeWorkoutProvider.notifier).startWorkout(_selectedExercises.toList());
      
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const ActiveWorkoutScreen(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final exercisesAsyncValue = ref.watch(exercisesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.muscle} Exercises'),
        leading: IconButton(icon: Icon(Icons.arrow_back_ios),onPressed: () => Navigator.pop(context),),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add Custom Exercise',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AddExerciseScreen(initialMuscle: widget.muscle),
                ),
              );
            },
          ),
        ],
      ),
      body: exercisesAsyncValue.when(
        data: (exercises) {
          final muscleExercises = exercises.where((e) => ((e.category != null && e.category!.isNotEmpty) ? e.category : e.targetMuscle) == widget.muscle).toList();
          
          if (muscleExercises.isEmpty) {
             return const Center(
               child: Text('No exercises found.'),
             );
          }
          
          return ListView.builder(
            itemCount: muscleExercises.length,
            itemBuilder: (context, index) {
              final exercise = muscleExercises[index];
              final isSelected = _selectedExercises.contains(exercise);
              
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 8.0),
                child: ListTile(
                  leading: exercise.imageAsset != null && exercise.imageAsset!.isNotEmpty
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.asset(
                            exercise.imageAsset!,
                            width: 80,
                            height: 80,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Container(
                              width: 80,
                              height: 80,
                              color: Colors.grey[300],
                              child: const Icon(Icons.fitness_center, color: Colors.grey, size: 32),
                            ),
                          ),
                        )
                      : Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              exercise.name.substring(0, 1).toUpperCase(),
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onPrimaryContainer,
                                fontWeight: FontWeight.bold,
                                fontSize: 28,
                              ),
                            ),
                          ),
                        ),
                title: Text(exercise.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                subtitle: Text(exercise.equipment, style: TextStyle(color: Colors.grey[600])),
                trailing: AnimatedDumbbell(isSelected: isSelected),
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      _selectedExercises.remove(exercise);
                    } else {
                      _selectedExercises.add(exercise);
                    }
                  });
                },
              ),
            );
          },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Error: $error')),
      ),
      floatingActionButton: _selectedExercises.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: _onDone,
              label: Text(widget.isPicker ? 'Add (${_selectedExercises.length})' : 'Start Workout (${_selectedExercises.length})'),
              icon: Icon(widget.isPicker ? Icons.add : Icons.play_arrow),
            )
          : null,
    );
  }
}

class AnimatedDumbbell extends StatefulWidget {
  final bool isSelected;
  const AnimatedDumbbell({super.key, required this.isSelected});
  @override
  State<AnimatedDumbbell> createState() => _AnimatedDumbbellState();
}

class _AnimatedDumbbellState extends State<AnimatedDumbbell> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _rotation;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _rotation = Tween<double>(begin: 0, end: -0.3).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));
    _scale = Tween<double>(begin: 1, end: 1.4).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));
    if (widget.isSelected) {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(AnimatedDumbbell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSelected && !oldWidget.isSelected) {
      _controller.forward(from: 0);
    } else if (!widget.isSelected && oldWidget.isSelected) {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.scale(
          scale: _scale.value,
          child: Transform.rotate(
            angle: _rotation.value,
            child: Icon(
              Icons.fitness_center,
              color: widget.isSelected ? Theme.of(context).colorScheme.primary : Colors.grey.withValues(alpha: 0.3),
              size: 28,
            ),
          ),
        );
      }
    );
  }
}
