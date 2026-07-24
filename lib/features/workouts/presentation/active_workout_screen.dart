import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' as drift;
import '../../../core/database/database.dart';
import '../data/workout_repository.dart';
import '../../exercises/data/exercise_repository.dart';

class ActiveWorkoutScreen extends ConsumerStatefulWidget {
  final String? initialMuscleGroup;

  const ActiveWorkoutScreen({super.key, this.initialMuscleGroup});

  @override
  ConsumerState<ActiveWorkoutScreen> createState() => _ActiveWorkoutScreenState();
}

class _ActiveWorkoutScreenState extends ConsumerState<ActiveWorkoutScreen> {
  final List<WorkoutSet> _currentSets = [];
  Exercise? _selectedExercise;
  List<WorkoutSet> _recentSets = [];
  List<Exercise> _alternativeExercises = [];
  bool _isLoadingRecentSets = false;

  final _weightController = TextEditingController();
  final _repsController = TextEditingController();

  Future<void> _onExerciseSelected(Exercise? val) async {
    setState(() {
      _selectedExercise = val;
      _recentSets = [];
      if (val != null) {
        _isLoadingRecentSets = true;
      }
    });

    if (val != null) {
      final repo = ref.read(workoutRepositoryProvider);
      final recent = await repo.getRecentSetsForExercise(val.id);
      
      // Get alternatives with same target muscle
      final allExercises = await ref.read(exerciseRepositoryProvider).getExercisesByMuscleGroup(val.targetMuscle);
      final alternatives = allExercises.where((e) => e.id != val.id).toList();

      if (mounted && _selectedExercise?.id == val.id) {
        setState(() {
          _recentSets = recent;
          _alternativeExercises = alternatives;
          _isLoadingRecentSets = false;
        });
      }
    }
  }

  void _addSet() {
    if (_selectedExercise == null) return;
    
    final weight = double.tryParse(_weightController.text) ?? 0.0;
    final reps = int.tryParse(_repsController.text) ?? 0;
    
    if (weight > 0 && reps > 0) {
      setState(() {
        _currentSets.add(WorkoutSet(
          id: 0,
          workoutId: 0,
          exerciseId: _selectedExercise!.id,
          setNumber: _currentSets.length + 1,
          weight: weight,
          reps: reps,
          restTimeSeconds: null,
        ));
      });
      _weightController.clear();
      _repsController.clear();
    }
  }

  Future<void> _finishWorkout() async {
    if (_currentSets.isEmpty) {
      Navigator.pop(context);
      return;
    }

    final repo = ref.read(workoutRepositoryProvider);
    final setsCompanion = _currentSets.map((s) => WorkoutSetsCompanion(
      exerciseId: drift.Value(s.exerciseId),
      setNumber: drift.Value(s.setNumber),
      weight: drift.Value(s.weight),
      reps: drift.Value(s.reps),
    )).toList();

    await repo.saveWorkout(
      WorkoutsCompanion(
        date: drift.Value(DateTime.now()),
        notes: const drift.Value('Quick Workout'),
      ),
      setsCompanion,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Workout saved successfully!')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final exercisesAsync = ref.watch(exercisesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Active Workout'),
        actions: [
          TextButton(
            onPressed: _finishWorkout,
            child: const Text('Finish', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: exercisesAsync.when(
              data: (exercises) {
                final filteredExercises = widget.initialMuscleGroup != null
                    ? exercises.where((e) => e.targetMuscle.contains(widget.initialMuscleGroup!)).toList()
                    : exercises;

                return DropdownButton<Exercise>(
                  hint: Text(widget.initialMuscleGroup != null ? 'Select ${widget.initialMuscleGroup} Exercise' : 'Select Exercise'),
                  value: _selectedExercise,
                  isExpanded: true,
                  items: filteredExercises.map((e) => DropdownMenuItem(
                    value: e,
                    child: Text(e.name),
                  )).toList(),
                  onChanged: _onExerciseSelected,
                );
              },
              loading: () => const CircularProgressIndicator(),
              error: (e, s) => Text('Error: $e'),
            ),
          ),
          if (_selectedExercise != null) ...[
            if (_isLoadingRecentSets)
              const Padding(
                padding: EdgeInsets.all(8.0),
                child: CircularProgressIndicator(),
              )
            else if (_recentSets.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Last time you did this:',
                        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue),
                      ),
                      const SizedBox(height: 4),
                      ..._recentSets.map((s) => Text('Set ${s.setNumber}: ${s.weight} kg × ${s.reps} reps')),
                      const SizedBox(height: 8),
                      const Text(
                        'Suggestion: Try adding 2.5kg or 1-2 more reps!',
                        style: TextStyle(fontStyle: FontStyle.italic, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            if (_recentSets.length >= 3 && _alternativeExercises.isNotEmpty) // Simulate logic: if done enough times, suggest rotation
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.lightbulb, color: Colors.orange, size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Smart Rotation',
                            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'You have been doing this exercise frequently. Consider switching to one of these to avoid plateaus:',
                        style: TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      ..._alternativeExercises.take(2).map((e) => Text('• ${e.name}', style: const TextStyle(fontWeight: FontWeight.bold))),
                    ],
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _weightController,
                      decoration: const InputDecoration(labelText: 'Weight (kg)'),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: _repsController,
                      decoration: const InputDecoration(labelText: 'Reps'),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_circle, color: Colors.blue, size: 36),
                    onPressed: _addSet,
                  ),
                ],
              ),
            ),
          ],
          const Divider(),
          Expanded(
            child: ListView.builder(
              itemCount: _currentSets.length,
              itemBuilder: (context, index) {
                final set = _currentSets[index];
                return ListTile(
                  leading: CircleAvatar(child: Text('${set.setNumber}')),
                  title: Text('Exercise ID: ${set.exerciseId}'), // We will improve this later to show name
                  subtitle: Text('${set.weight} kg × ${set.reps} reps'),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
