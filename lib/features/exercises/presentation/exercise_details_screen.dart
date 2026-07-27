import 'dart:io';
import 'package:flutter/material.dart';
import '../../../core/database/database.dart';
import 'package:url_launcher/url_launcher.dart';

class ExerciseDetailsScreen extends StatelessWidget {
  final Exercise exercise;

  const ExerciseDetailsScreen({super.key, required this.exercise});

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image Header
            Stack(
              children: [
                Hero(
                  tag: 'exercise_image_${exercise.id}',
                  child: Container(
                    height: 350,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    ),
                    child: exercise.imageAsset != null && exercise.imageAsset!.isNotEmpty
                        ? (exercise.imageAsset!.startsWith('assets/')
                            ? Image.asset(
                                exercise.imageAsset!,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => 
                                  const Center(child: Icon(Icons.fitness_center, size: 80, color: Colors.grey)),
                              )
                            : Image.file(
                                File(exercise.imageAsset!),
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => 
                                  const Center(child: Icon(Icons.broken_image, size: 80, color: Colors.grey)),
                              ))
                        : const Center(child: Icon(Icons.fitness_center, size: 80, color: Colors.grey)),
                  ),
                ),
                // Gradient overlay
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.5),
                          Colors.transparent,
                          Theme.of(context).scaffoldBackgroundColor,
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exercise.name,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  
                  // Tags (Equipment, Difficulty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (exercise.equipment.isNotEmpty)
                        Chip(
                          label: Text(exercise.equipment, style: const TextStyle(fontWeight: FontWeight.bold)),
                          backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                          side: BorderSide.none,
                        ),
                      if (exercise.difficulty.isNotEmpty && exercise.difficulty.toLowerCase() != 'unknown')
                        Chip(
                          label: Text(exercise.difficulty, style: const TextStyle(fontWeight: FontWeight.bold)),
                          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                          side: BorderSide.none,
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  
                  // Muscles targeted
                  Text(
                    'Muscles Targeted',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _MuscleChips(
                    title: 'Primary', 
                    value: exercise.targetMuscle,
                    chipColor: Theme.of(context).colorScheme.primaryContainer,
                  ),
                  if (exercise.secondaryMuscles != null && exercise.secondaryMuscles!.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _MuscleChips(
                      title: 'Secondary', 
                      value: exercise.secondaryMuscles!,
                      chipColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                    ),
                  ],
                  const SizedBox(height: 32),
                  
                  // Description
                  if (exercise.instructions.isNotEmpty) ...[
                    Text(
                      'Instructions',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ...exercise.instructions.split(RegExp(r'\n|\.\s+(?=[A-Z0-9])')).where((s) => s.trim().isNotEmpty).map((step) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              margin: const EdgeInsets.only(top: 8, right: 12),
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                step.trim() + (step.trim().endsWith('.') ? '' : '.'),
                                style: const TextStyle(fontSize: 16, height: 1.5),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 32),
                  ],

                  // More Info Link
                  if (exercise.pageUrl != null && exercise.pageUrl!.isNotEmpty)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.play_circle_fill, size: 24),
                        label: const Text('View Detailed Guide', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          foregroundColor: Theme.of(context).colorScheme.onPrimary,
                          backgroundColor: Theme.of(context).colorScheme.primary,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 2,
                        ),
                        onPressed: () => _launchUrl(exercise.pageUrl!),
                      ),
                    ),
                  
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MuscleChips extends StatelessWidget {
  final String title;
  final String value;
  final Color chipColor;

  const _MuscleChips({required this.title, required this.value, required this.chipColor});

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();
    
    // Split by comma, trim, remove empty
    final muscles = value.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (muscles.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 13),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: muscles.map((m) => Chip(
            label: Text(m, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
            backgroundColor: chipColor,
            side: BorderSide.none,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
          )).toList(),
        ),
      ],
    );
  }
}
