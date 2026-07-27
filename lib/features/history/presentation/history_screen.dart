import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../workouts/data/workout_repository.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  CalendarFormat _calendarFormat = CalendarFormat.month;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
  }

  Widget _buildWorkoutCard(BuildContext context, WorkoutWithDetails workoutWithDetails) {
    final workout = workoutWithDetails.workout;
    final sets = workoutWithDetails.sets;

    // Group sets by exercise
    final Map<int, List<WorkoutSetWithExercise>> setsByExercise = {};
    for (var s in sets) {
      setsByExercise.putIfAbsent(s.exercise.id, () => []).add(s);
    }

    // Determine Routine Name based on Target Muscles
    final Map<String, int> muscleVolume = {};
    for (var s in sets) {
      final muscle = s.exercise.category ?? s.exercise.targetMuscle;
      muscleVolume[muscle] = (muscleVolume[muscle] ?? 0) + 1;
    }
    
    // Sort muscles by volume descending
    final sortedMuscles = muscleVolume.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    String routineName = 'Workout Session';
    if (sortedMuscles.isNotEmpty) {
      if (sortedMuscles.length == 1) {
        routineName = '${sortedMuscles.first.key} Day';
      } else {
        routineName = '${sortedMuscles[0].key} & ${sortedMuscles[1].key}';
      }
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16.0),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Routine Name
            Text(
              routineName,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 22,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 6),
            // Sub-header: Time & Duration
            Row(
              children: [
                Icon(Icons.access_time, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  DateFormat('h:mm a').format(workout.date),
                  style: TextStyle(color: Colors.grey[600], fontSize: 14),
                ),
                if (workout.durationSeconds != null) ...[
                  const SizedBox(width: 16),
                  Icon(Icons.timer_outlined, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    '${(workout.durationSeconds! / 60).floor()} min',
                    style: TextStyle(color: Colors.grey[600], fontSize: 14),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            // Notes
            if (workout.notes != null && workout.notes!.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.edit_note, size: 18, color: Colors.grey[600]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        workout.notes!,
                        style: TextStyle(
                          fontStyle: FontStyle.italic,
                          color: Colors.grey[700],
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            
            // Exercises List
            ...setsByExercise.values.map((exerciseSets) {
              final exercise = exerciseSets.first.exercise;
              // Summarize sets by finding the max weight set
              WorkoutSetWithExercise bestSet = exerciseSets.first;
              for (var s in exerciseSets) {
                if (s.setDetails.weight > bestSet.setDetails.weight) {
                  bestSet = s;
                } else if (s.setDetails.weight == bestSet.setDetails.weight && s.setDetails.reps > bestSet.setDetails.reps) {
                  bestSet = s;
                }
              }

              final weightStr = bestSet.setDetails.weight.toStringAsFixed(
                bestSet.setDetails.weight.truncateToDouble() == bestSet.setDetails.weight ? 0 : 1
              );
              final volumeText = '${exerciseSets.length} sets x ${bestSet.setDetails.reps} reps @ $weightStr lbs';

              return Padding(
                padding: const EdgeInsets.only(bottom: 16.0),
                child: Row(
                  children: [
                    // Muscle thumbnail/icon
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.fitness_center, 
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            exercise.name,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            volumeText,
                            style: TextStyle(color: Colors.grey[700], fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final workoutsAsync = ref.watch(workoutsWithDetailsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'History',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, letterSpacing: -0.5),
        ),
        centerTitle: false,
        elevation: 0,
      ),
      body: workoutsAsync.when(
        data: (workouts) {
          // Group workouts by day (ignoring time)
          final Map<DateTime, List<WorkoutWithDetails>> workoutsByDay = {};
          for (var w in workouts) {
            final date = DateTime(w.workout.date.year, w.workout.date.month, w.workout.date.day);
            workoutsByDay.putIfAbsent(date, () => []).add(w);
          }

          final selectedDateWithoutTime = DateTime(_selectedDay!.year, _selectedDay!.month, _selectedDay!.day);
          final selectedDayWorkouts = workoutsByDay[selectedDateWithoutTime] ?? [];

          return Stack(
            children: [
              // Top Calendar
              Column(
                children: [
                  TableCalendar(
                    firstDay: DateTime.utc(2020, 1, 1),
                    lastDay: DateTime.now().add(const Duration(days: 365)),
                    focusedDay: _focusedDay,
                    calendarFormat: _calendarFormat,
                    onFormatChanged: (format) {
                      setState(() {
                        _calendarFormat = format;
                      });
                    },
                    selectedDayPredicate: (day) {
                      return isSameDay(_selectedDay, day);
                    },
                    onDaySelected: (selectedDay, focusedDay) {
                      setState(() {
                        _selectedDay = selectedDay;
                        _focusedDay = focusedDay;
                      });
                    },
                    eventLoader: (day) {
                      final d = DateTime(day.year, day.month, day.day);
                      return workoutsByDay[d] ?? [];
                    },
                    availableCalendarFormats: const {
                      CalendarFormat.month: 'Month',
                      CalendarFormat.week: 'Week',
                    },
                    calendarStyle: CalendarStyle(
                      markerDecoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                      selectedDecoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      selectedTextStyle: TextStyle(
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              // Bottom Draggable Sheet
              DraggableScrollableSheet(
                initialChildSize: 0.45,
                minChildSize: 0.45,
                maxChildSize: 0.95,
                builder: (BuildContext context, ScrollController scrollController) {
                  return Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 15,
                          offset: const Offset(0, -5),
                        )
                      ],
                    ),
                    child: Column(
                      children: [
                        // Drag handle
                        Container(
                          margin: const EdgeInsets.symmetric(vertical: 16),
                          width: 48,
                          height: 5,
                          decoration: BoxDecoration(
                            color: Colors.grey[300],
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        Expanded(
                          child: selectedDayWorkouts.isEmpty
                              ? Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.event_busy, size: 48, color: Colors.grey[400]),
                                      const SizedBox(height: 16),
                                      Text(
                                        'No workouts on ${DateFormat('MMM d, yyyy').format(_selectedDay!)}',
                                        style: TextStyle(color: Colors.grey[600], fontSize: 16),
                                      ),
                                    ],
                                  ),
                                )
                              : ListView.builder(
                                  controller: scrollController,
                                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                                  itemCount: selectedDayWorkouts.length,
                                  itemBuilder: (context, index) {
                                    final workoutWithDetails = selectedDayWorkouts[index];
                                    return _buildWorkoutCard(context, workoutWithDetails);
                                  },
                                ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Center(child: Text('Error: $e')),
      ),
    );
  }
}
