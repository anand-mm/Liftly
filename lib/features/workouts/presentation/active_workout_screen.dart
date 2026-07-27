import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database.dart';
import 'active_workout_provider.dart';
import 'workout_selection_flow.dart';

class ActiveWorkoutScreen extends ConsumerStatefulWidget {
  const ActiveWorkoutScreen({super.key});

  @override
  ConsumerState<ActiveWorkoutScreen> createState() => _ActiveWorkoutScreenState();
}

class _ActiveWorkoutScreenState extends ConsumerState<ActiveWorkoutScreen> {
  late TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    final initialNotes = ref.read(activeWorkoutProvider).notes;
    _notesController = TextEditingController(text: initialNotes);
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _onAddExerciseTapped() async {
    final selected = await Navigator.push<List<Exercise>>(
      context,
      MaterialPageRoute(
        builder: (context) => const WorkoutMuscleSelectionScreen(isPicker: true),
      ),
    );

    if (selected != null && selected.isNotEmpty) {
      final notifier = ref.read(activeWorkoutProvider.notifier);
      for (var ex in selected) {
        notifier.addExercise(ex);
      }
    }
  }

  Future<void> _finishWorkout() async {
    // Update notes before finishing
    ref.read(activeWorkoutProvider.notifier).updateNotes(_notesController.text);
    
    final success = await ref.read(activeWorkoutProvider.notifier).finishWorkout();
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Workout saved successfully!')),
      );
      Navigator.popUntil(context, (route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final workoutState = ref.watch(activeWorkoutProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Active Workout'),
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0, top: 8.0, bottom: 8.0),
            child: ElevatedButton(
              onPressed: _finishWorkout,
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Finish', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          const _RestTimerBanner(),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: workoutState.exercises.length + 2, // +1 for notes, +1 for Add Exercise
              itemBuilder: (context, index) {
                if (index == workoutState.exercises.length) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16.0),
                    child: TextField(
                      controller: _notesController,
                      decoration: const InputDecoration(
                        labelText: 'Workout Notes',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.notes),
                      ),
                      maxLines: 2,
                      onChanged: (val) {
                        ref.read(activeWorkoutProvider.notifier).updateNotes(val);
                      },
                    ),
                  );
                }
                
                if (index == workoutState.exercises.length + 1) {
                  return ElevatedButton.icon(
                    onPressed: _onAddExerciseTapped,
                    icon: const Icon(Icons.add),
                    label: const Text('Add Exercise'),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                      backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                      foregroundColor: Theme.of(context).colorScheme.onSecondaryContainer,
                    ),
                  );
                }

                final exData = workoutState.exercises[index];
                return _ActiveExerciseCard(
                  exerciseIndex: index,
                  data: exData,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveExerciseCard extends ConsumerWidget {
  final int exerciseIndex;
  final ActiveExerciseData data;

  const _ActiveExerciseCard({
    required this.exerciseIndex,
    required this.data,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isBodyweight = (data.exercise.equipment ?? '').toLowerCase().contains('bodyweight');

    return Card(
      margin: const EdgeInsets.only(bottom: 24.0),
      elevation: 0,
      color: Colors.transparent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  data.exercise.name,
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24, letterSpacing: -0.5),
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.grey),
                onSelected: (val) {
                  if (val == 'remove') {
                    ref.read(activeWorkoutProvider.notifier).removeExercise(exerciseIndex);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'remove',
                    child: Text('Remove Exercise', style: TextStyle(color: Colors.red)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Header Row
          Row(
            children: [
              const SizedBox(width: 40, child: Text('Set', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 12))),
              const Expanded(flex: 2, child: Text('Previous', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 12))),
              Expanded(child: Text(isBodyweight ? '+ kg' : 'kg', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 12), textAlign: TextAlign.center)),
              const Expanded(child: Text('Reps', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 12), textAlign: TextAlign.center)),
              const SizedBox(width: 48, child: Icon(Icons.check, size: 16, color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 8),
          // Sets
          ...data.sets.asMap().entries.map((entry) => _ActiveSetRow(
            exerciseIndex: exerciseIndex,
            setIndex: entry.key,
            set: entry.value,
            isBodyweight: isBodyweight,
          )),
          const SizedBox(height: 8),
          // Add Set Button
          TextButton.icon(
            onPressed: () {
              ref.read(activeWorkoutProvider.notifier).addSet(exerciseIndex);
            },
            icon: const Icon(Icons.add),
            label: const Text('Add Set'),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveSetRow extends ConsumerStatefulWidget {
  final int exerciseIndex;
  final int setIndex;
  final ActiveSetData set;
  final bool isBodyweight;

  const _ActiveSetRow({
    required this.exerciseIndex,
    required this.setIndex,
    required this.set,
    required this.isBodyweight,
  });

  @override
  ConsumerState<_ActiveSetRow> createState() => _ActiveSetRowState();
}

class _ActiveSetRowState extends ConsumerState<_ActiveSetRow> {
  late TextEditingController _weightController;
  late TextEditingController _repsController;

  @override
  void initState() {
    super.initState();
    _weightController = TextEditingController(
      text: (widget.set.weight > 0) ? widget.set.weight.toStringAsFixed(widget.set.weight.truncateToDouble() == widget.set.weight ? 0 : 1) : '',
    );
    _repsController = TextEditingController(
      text: widget.set.reps > 0 ? widget.set.reps.toString() : '',
    );
  }
  
  @override
  void didUpdateWidget(covariant _ActiveSetRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.set != widget.set) {
      if (widget.set.weight > 0 && _weightController.text.isEmpty) {
        _weightController.text = widget.set.weight.toStringAsFixed(widget.set.weight.truncateToDouble() == widget.set.weight ? 0 : 1);
      }
      if (widget.set.reps > 0 && _repsController.text.isEmpty) {
        _repsController.text = widget.set.reps.toString();
      }
    }
  }

  @override
  void dispose() {
    _weightController.dispose();
    _repsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDone = widget.set.isCompleted;
    final rowColor = isDone ? Colors.green.withValues(alpha: 0.1) : Colors.transparent;
    final textColor = isDone ? Colors.grey : Colors.black87;
    final textStyle = TextStyle(
      color: textColor, 
      decoration: isDone ? TextDecoration.lineThrough : null,
      decorationColor: Colors.grey,
    );

    return Container(
      color: rowColor,
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: isDone ? Colors.green : Colors.grey.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '${widget.set.setNumber}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isDone ? Colors.white : Colors.black87,
                ),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Text(
                widget.set.previous,
                style: const TextStyle(color: Colors.grey, fontSize: 13),
              ),
            ),
          ),
          Expanded(
            child: Container(
              height: 48, // Bigger tap target
              margin: const EdgeInsets.symmetric(horizontal: 4),
              child: TextField(
                controller: _weightController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textAlign: TextAlign.center,
                style: textStyle.copyWith(fontWeight: FontWeight.bold, fontSize: 16),
                decoration: InputDecoration(
                  contentPadding: EdgeInsets.zero,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: isDone ? Colors.transparent : Colors.grey.withValues(alpha: 0.15),
                ),
                onChanged: (val) {
                  final w = double.tryParse(val) ?? 0.0;
                  ref.read(activeWorkoutProvider.notifier).updateSet(
                    widget.exerciseIndex,
                    widget.setIndex,
                    weight: w,
                    isCompleted: isDone ? false : null,
                  );
                },
              ),
            ),
          ),
          Expanded(
            child: Container(
              height: 48, // Bigger tap target
              margin: const EdgeInsets.symmetric(horizontal: 4),
              child: TextField(
                controller: _repsController,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                style: textStyle.copyWith(fontWeight: FontWeight.bold, fontSize: 16),
                decoration: InputDecoration(
                  contentPadding: EdgeInsets.zero,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: isDone ? Colors.transparent : Colors.grey.withValues(alpha: 0.15),
                ),
                onChanged: (val) {
                  final r = int.tryParse(val) ?? 0;
                  ref.read(activeWorkoutProvider.notifier).updateSet(
                    widget.exerciseIndex,
                    widget.setIndex,
                    reps: r,
                    isCompleted: isDone ? false : null,
                  );
                },
              ),
            ),
          ),
          SizedBox(
            width: 48,
            child: InkWell(
              onTap: () {
                ref.read(activeWorkoutProvider.notifier).updateSet(
                  widget.exerciseIndex,
                  widget.setIndex,
                  isCompleted: !isDone,
                );
              },
              child: Container(
                height: 48,
                margin: const EdgeInsets.only(left: 4),
                decoration: BoxDecoration(
                  color: isDone ? Colors.green : Colors.grey.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.check,
                  color: isDone ? Colors.white : Colors.grey[700],
                  size: 28,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RestTimerBanner extends ConsumerStatefulWidget {
  const _RestTimerBanner();

  @override
  ConsumerState<_RestTimerBanner> createState() => _RestTimerBannerState();
}

class _RestTimerBannerState extends ConsumerState<_RestTimerBanner> {
  late Stream<DateTime> _ticker;
  bool _hasVibrated = false;

  @override
  void initState() {
    super.initState();
    _ticker = Stream.periodic(const Duration(seconds: 1), (_) => DateTime.now());
  }

  @override
  Widget build(BuildContext context) {
    final endTime = ref.watch(activeWorkoutProvider.select((state) => state.restTimerEndTime));
    if (endTime == null) return const SizedBox.shrink();

    return StreamBuilder<DateTime>(
      stream: _ticker,
      builder: (context, snapshot) {
        final now = DateTime.now();
        if (now.isAfter(endTime)) {
          if (!_hasVibrated) {
            _hasVibrated = true;
            HapticFeedback.vibrate();
          }
          return const SizedBox.shrink();
        } else {
          _hasVibrated = false;
        }

        final diff = endTime.difference(now);
        final minutes = diff.inMinutes.toString().padLeft(2, '0');
        final seconds = (diff.inSeconds % 60).toString().padLeft(2, '0');

        return Container(
          color: Theme.of(context).colorScheme.primaryContainer,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.timer, color: Theme.of(context).colorScheme.onPrimaryContainer),
                  const SizedBox(width: 8),
                  Text('Resting', style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onPrimaryContainer)),
                ],
              ),
              Text(
                '$minutes:$seconds',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Theme.of(context).colorScheme.onPrimaryContainer),
              ),
              IconButton(
                icon: Icon(Icons.close, color: Theme.of(context).colorScheme.onPrimaryContainer),
                onPressed: () {
                  ref.read(activeWorkoutProvider.notifier).clearRestTimer();
                },
              )
            ],
          ),
        );
      },
    );
  }
}
