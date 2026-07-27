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

  @override
  Widget build(BuildContext context) {
    final workoutsAsync = ref.watch(workoutsWithDetailsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Workout History'),
        centerTitle: true,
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

          return Column(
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
                ),
              ),
              const Divider(),
              Expanded(
                child: selectedDayWorkouts.isEmpty
                    ? Center(
                        child: Text(
                          'No workouts on ${DateFormat('MMM d, yyyy').format(_selectedDay!)}',
                          style: const TextStyle(color: Colors.grey),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16.0),
                        itemCount: selectedDayWorkouts.length,
                        itemBuilder: (context, index) {
                          final workoutWithDetails = selectedDayWorkouts[index];
                          final workout = workoutWithDetails.workout;
                          final sets = workoutWithDetails.sets;

                          final Map<String, int> volumeByExercise = {};
                          for (var s in sets) {
                            final exName = s.exercise.name;
                            volumeByExercise[exName] = (volumeByExercise[exName] ?? 0) + 1;
                          }

                          final subtitleText = volumeByExercise.entries
                              .map((e) => '${e.value} sets of ${e.key}')
                              .join(', ');

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12.0),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        DateFormat('h:mm a').format(workout.date),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                      if (workout.durationSeconds != null)
                                        Text(
                                          '${(workout.durationSeconds! / 60).floor()} min',
                                          style: const TextStyle(color: Colors.grey),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  if (workout.notes != null && workout.notes!.isNotEmpty)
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
                      ),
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
