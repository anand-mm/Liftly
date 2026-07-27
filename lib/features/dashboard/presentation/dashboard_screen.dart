import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/dashboard_stats_provider.dart';
import '../../exercises/presentation/exercises_screen.dart';
import '../../workouts/presentation/workout_selection_flow.dart';
import '../../history/presentation/history_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../workouts/presentation/active_workout_provider.dart';
import '../../workouts/presentation/active_workout_screen.dart';
import '../../analytics/presentation/analytics_screen.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  int _selectedIndex = 0;

  static const List<Widget> _widgetOptions = <Widget>[
    _DashboardView(),
    ExercisesScreen(),
    AnalyticsScreen(),
    HistoryScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final workoutState = ref.watch(activeWorkoutProvider);
    final isWorkoutActive = workoutState.isActive;

    return Scaffold(
      extendBody: true, // Allow content to scroll underneath the floating nav
      appBar: AppBar(
        title: const Text('Gym Assistant'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: _widgetOptions.elementAt(_selectedIndex),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(left: 20.0, right: 20.0, bottom: 20.0),
          child: _buildFloatingNavBar(context, isWorkoutActive),
        ),
      ),
    );
  }

  Widget _buildFloatingNavBar(BuildContext context, bool isWorkoutActive) {
    return Container(
      height: 72,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(36),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildNavItem(icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard, label: 'Home', index: 0),
          _buildNavItem(icon: Icons.fitness_center_outlined, activeIcon: Icons.fitness_center, label: 'Exercises', index: 1),
          
          // Center Docked FAB
          _ActiveWorkoutFab(isWorkoutActive: isWorkoutActive),
          
          _buildNavItem(icon: Icons.insights_outlined, activeIcon: Icons.insights, label: 'Analytics', index: 2),
          _buildNavItem(icon: Icons.history_outlined, activeIcon: Icons.history, label: 'History', index: 3),
        ],
      ),
    );
  }

  Widget _buildNavItem({required IconData icon, required IconData activeIcon, required String label, required int index}) {
    final isSelected = _selectedIndex == index;
    final color = isSelected ? Theme.of(context).colorScheme.primary : Colors.grey;

    return GestureDetector(
      onTap: () => _onItemTapped(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(isSelected ? activeIcon : icon, color: color, size: 26),
            if (isSelected) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DashboardView extends ConsumerStatefulWidget {
  const _DashboardView();

  @override
  ConsumerState<_DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends ConsumerState<_DashboardView> {
  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    final suggestedRoutineAsync = ref.watch(suggestedRoutineProvider);
    final statsAsync = ref.watch(dashboardStatsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 24.0, bottom: 120.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${_getGreeting()}, Athlete!',
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.0,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Let\'s crush your goals today.',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 24),
          
          // Start Workout Banner
          suggestedRoutineAsync.when(
            data: (routine) {
              if (routine != null) {
                final Map<String, int> muscleVolume = {};
                for (var set in routine.sets) {
                  final muscle = set.exercise.category ?? set.exercise.targetMuscle;
                  muscleVolume[muscle] = (muscleVolume[muscle] ?? 0) + 1;
                }
                final mainMuscles = muscleVolume.keys.toList().join(', ');
                
                return _buildBannerCard(
                  context,
                  title: 'Fresh Day: $mainMuscles',
                  subtitle: 'Ready to crush it?',
                  icon: Icons.auto_awesome,
                  gradientColors: [Colors.purpleAccent.shade400, Colors.deepPurple],
                  onTap: () => _handleWorkoutStart(context),
                );
              } else {
                return _buildBannerCard(
                  context,
                  title: 'Start a Workout',
                  subtitle: 'Build your perfect routine',
                  icon: Icons.fitness_center,
                  gradientColors: [Colors.blueAccent, Colors.indigo],
                  onTap: () => _handleWorkoutStart(context),
                );
              }
            },
            loading: () => const SizedBox(height: 150, child: Center(child: CircularProgressIndicator())),
            error: (e, s) => Text('Error loading suggestion: $e'),
          ),
          
          const SizedBox(height: 32),
          
          // My Routines Section
          const Text(
            'My Routines',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 120,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _buildRoutineCard(context, 'Push Day', 'Chest, Shoulders, Triceps'),
                const SizedBox(width: 16),
                _buildRoutineCard(context, 'Pull Day', 'Back, Biceps'),
                const SizedBox(width: 16),
                _buildRoutineCard(context, 'Legs', 'Quads, Hamstrings, Calves'),
              ],
            ),
          ),
          
          const SizedBox(height: 32),
          
          // Dashboard Metrics
          const Text(
            'Dashboard',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          statsAsync.when(
            data: (stats) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Weekly consistency
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Weekly Consistency', style: TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: List.generate(7, (index) {
                            final isTrained = stats.weeklyConsistency[index];
                            final dayLabel = _getShortDayLabel(index);
                            return Column(
                              children: [
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isTrained ? Theme.of(context).colorScheme.primary : Colors.grey.withValues(alpha: 0.2),
                                  ),
                                  child: isTrained ? const Icon(Icons.check, color: Colors.white, size: 16) : null,
                                ),
                                const SizedBox(height: 8),
                                Text(dayLabel, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                              ],
                            );
                          }),
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Recent Activity
                  if (stats.lastWorkout != null)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.history, color: Theme.of(context).colorScheme.primary),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Last Session', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                const SizedBox(height: 4),
                                Text(
                                  '${stats.lastWorkout!.sets.length} Sets Completed',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            _formatDate(stats.lastWorkout!.workout.date),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, s) => Text('Error loading stats: $e'),
          ),
        ],
      ),
    );
  }

  String _getShortDayLabel(int index) {
    // index 6 is today, 5 is yesterday, etc.
    final date = DateTime.now().subtract(Duration(days: 6 - index));
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[date.weekday - 1].substring(0, 1);
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final workoutDate = DateTime(date.year, date.month, date.day);
    
    if (today == workoutDate) return 'Today';
    if (today.subtract(const Duration(days: 1)) == workoutDate) return 'Yesterday';
    return '${date.month}/${date.day}';
  }

  void _handleWorkoutStart(BuildContext context) {
    final workoutState = ref.read(activeWorkoutProvider);
    if (workoutState.isActive) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Resume current workout first.'), duration: Duration(seconds: 2)),
      );
      _showActiveWorkoutSheet(context);
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const WorkoutMuscleSelectionScreen(),
        ),
      );
    }
  }

  Widget _buildRoutineCard(BuildContext context, String title, String subtitle) {
    return GestureDetector(
      onTap: () {
        final workoutState = ref.read(activeWorkoutProvider);
        if (workoutState.isActive) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Resume current workout first.'), duration: Duration(seconds: 2)),
          );
          _showActiveWorkoutSheet(context);
        } else {
          ref.read(activeWorkoutProvider.notifier).startWorkout([]);
          _showActiveWorkoutSheet(context);
        }
      },
      child: Container(
        width: 160,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.fitness_center, color: Theme.of(context).colorScheme.primary, size: 20),
            ),
            const Spacer(),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 4),
            Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey[600]), maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }

  Widget _buildBannerCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Color> gradientColors,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 150,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradientColors,
          ),
          boxShadow: [
            BoxShadow(
              color: gradientColors.last.withValues(alpha: 0.3),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
            // Inner shadow illusion (subtle top border)
            BoxShadow(
              color: Colors.white.withValues(alpha: 0.2),
              offset: const Offset(0, 1),
              blurRadius: 1,
              spreadRadius: -1,
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -20,
              bottom: -20,
              child: Icon(icon, size: 120, color: Colors.white.withValues(alpha: 0.1)),
            ),
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 15,
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 20),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void _showActiveWorkoutSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent, // Let ActiveWorkoutScreen handle its own background
    builder: (context) {
      return Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        clipBehavior: Clip.hardEdge,
        child: const ActiveWorkoutScreen(),
      );
    },
  );
}

class _ActiveWorkoutFab extends ConsumerStatefulWidget {
  final bool isWorkoutActive;

  const _ActiveWorkoutFab({required this.isWorkoutActive});

  @override
  ConsumerState<_ActiveWorkoutFab> createState() => _ActiveWorkoutFabState();
}

class _ActiveWorkoutFabState extends ConsumerState<_ActiveWorkoutFab> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.3).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOutSine),
    );

    if (widget.isWorkoutActive) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant _ActiveWorkoutFab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isWorkoutActive && !oldWidget.isWorkoutActive) {
      _pulseController.repeat(reverse: true);
    } else if (!widget.isWorkoutActive && oldWidget.isWorkoutActive) {
      _pulseController.stop();
      _pulseController.reset();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _showQuickActions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          margin: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8.0),
                child: Text('Quick Actions', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              ),
              const Divider(),
              Consumer(
                builder: (context, ref, child) {
                  final state = ref.watch(activeWorkoutProvider);
                  final isPaused = state.isPaused;
                  return ListTile(
                    leading: Icon(isPaused ? Icons.play_arrow : Icons.pause, color: Theme.of(context).colorScheme.primary),
                    title: Text(isPaused ? 'Resume Workout' : 'Pause Workout', style: const TextStyle(fontWeight: FontWeight.w600)),
                    onTap: () {
                      if (isPaused) {
                        ref.read(activeWorkoutProvider.notifier).resumeWorkout();
                      } else {
                        ref.read(activeWorkoutProvider.notifier).pauseWorkout();
                      }
                      Navigator.pop(context);
                    },
                  );
                }
              ),
              ListTile(
                leading: const Icon(Icons.stop_circle, color: Colors.redAccent),
                title: const Text('Finish Workout', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.redAccent)),
                onTap: () async {
                  await ref.read(activeWorkoutProvider.notifier).finishWorkout();
                  if (context.mounted) Navigator.pop(context);
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isWorkoutActive) {
      return GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const WorkoutMuscleSelectionScreen()),
          );
        },
        child: Container(
          height: 56,
          width: 56,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.4),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(Icons.add, color: Colors.white, size: 32),
        ),
      );
    }

    // Active State: Deep Pulsing Blue
    final Color activeColor = Colors.blue.shade700;

    return GestureDetector(
      onTap: () => _showActiveWorkoutSheet(context),
      onLongPress: () => _showQuickActions(context),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Pulse Ring
          AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _pulseAnimation.value,
                child: Container(
                  height: 56,
                  width: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: activeColor.withValues(alpha: 0.3 * (1.3 - _pulseAnimation.value)),
                  ),
                ),
              );
            },
          ),
          // Main Button
          Container(
            height: 56,
            width: 56,
            decoration: BoxDecoration(
              color: activeColor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: activeColor.withValues(alpha: 0.5),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: AnimatedBuilder(
              animation: _pulseAnimation,
              builder: (context, child) {
                return Transform.scale(
                  // Inner icon scales slightly less than the outer ring
                  scale: 1.0 + (_pulseAnimation.value - 1.0) * 0.5,
                  child: const Icon(Icons.fitness_center, color: Colors.white, size: 28),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
