import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' as drift;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../../../core/database/database.dart';
import '../data/exercise_repository.dart';

class AddExerciseScreen extends ConsumerStatefulWidget {
  final String? initialMuscle;
  const AddExerciseScreen({super.key, this.initialMuscle});

  @override
  ConsumerState<AddExerciseScreen> createState() => _AddExerciseScreenState();
}

class _AddExerciseScreenState extends ConsumerState<AddExerciseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _instructionsController = TextEditingController();

  String _selectedMuscle = 'Chest';
  final Set<String> _selectedEquipmentTags = {'Bodyweight'};
  bool _isLoading = false;
  String? _pickedImagePath;
  final ImagePicker _picker = ImagePicker();

  final List<String> _muscles = ['Chest', 'Back', 'Legs', 'Biceps', 'Shoulders', 'Abdominals', 'Triceps', 'Cardio', 'Full Body'];

  final List<String> _equipmentTags = ['Barbell', 'Dumbbell', 'Cable', 'Machine', 'Bodyweight', 'Kettlebell', 'Other'];

  @override
  void initState() {
    super.initState();
    if (widget.initialMuscle != null && _muscles.contains(widget.initialMuscle)) {
      _selectedMuscle = widget.initialMuscle!;
    } else if (widget.initialMuscle != null) {
      _muscles.add(widget.initialMuscle!);
      _selectedMuscle = widget.initialMuscle!;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  Future<String?> _saveImageToAppDir(String tempPath) async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final fileName = p.basename(tempPath);
      final uniqueFileName = '${DateTime.now().millisecondsSinceEpoch}_$fileName';
      final savedImage = await File(tempPath).copy(p.join(appDir.path, uniqueFileName));
      return savedImage.path;
    } catch (e) {
      debugPrint('Error saving image: $e');
      return null;
    }
  }

  void _saveExercise() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      final repo = ref.read(exerciseRepositoryProvider);

      try {
        String? finalImagePath;
        if (_pickedImagePath != null) {
          finalImagePath = await _saveImageToAppDir(_pickedImagePath!);
        }

        await repo.addExercise(
          ExercisesCompanion.insert(
            name: _nameController.text.trim(),
            targetMuscle: _selectedMuscle,
            category: drift.Value(_selectedMuscle),
            equipment: _selectedEquipmentTags.isNotEmpty ? _selectedEquipmentTags.join(', ') : 'Bodyweight',
            difficulty: 'Beginner', // Removed from UI, hardcoded for DB schema
            instructions: _instructionsController.text.trim().isNotEmpty
                ? _instructionsController.text.trim()
                : 'User added exercise.',
            imageAsset: drift.Value(finalImagePath),
          ),
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Exercise added successfully!')));
          Navigator.pop(context);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error adding exercise: $e')));
        }
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(source: source, imageQuality: 80);
      if (image != null) {
        setState(() {
          _pickedImagePath = image.path;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to pick image: $e')));
      }
    }
  }

  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Take a Photo'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, left: 4.0),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Exercise'),
        leading: IconButton(icon: Icon(Icons.arrow_back_ios), onPressed: () => Navigator.pop(context)),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildLabel('Exercise Name *'),
                    TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        hintText: 'e.g. Incline Bench Press',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.3)),
                        ),
                        prefixIcon: const Icon(Icons.fitness_center),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter a name';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),

                    _buildLabel('Target Muscle Group *'),
                    Wrap(
                      spacing: 8.0,
                      runSpacing: 8.0,
                      children: _muscles.map((muscle) {
                        return ChoiceChip(
                          label: Text(muscle),
                          selected: _selectedMuscle == muscle,
                          onSelected: (selected) {
                            if (selected) {
                              setState(() => _selectedMuscle = muscle);
                            }
                          },
                          selectedColor: Theme.of(context).colorScheme.primaryContainer,
                          labelStyle: TextStyle(
                            color: _selectedMuscle == muscle ? Theme.of(context).colorScheme.onPrimaryContainer : null,
                            fontWeight: _selectedMuscle == muscle ? FontWeight.bold : FontWeight.normal,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),

                    _buildLabel('Equipment *'),
                    Wrap(
                      spacing: 8.0,
                      runSpacing: 8.0,
                      children: _equipmentTags.map((equipment) {
                        final isSelected = _selectedEquipmentTags.contains(equipment);
                        return FilterChip(
                          label: Text(equipment),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _selectedEquipmentTags.add(equipment);
                              } else {
                                _selectedEquipmentTags.remove(equipment);
                              }
                            });
                          },
                          selectedColor: Theme.of(context).colorScheme.primaryContainer,
                          labelStyle: TextStyle(
                            color: isSelected ? Theme.of(context).colorScheme.onPrimaryContainer : null,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),

                    _buildLabel('Exercise Image (Optional)'),
                    if (_pickedImagePath != null)
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.file(File(_pickedImagePath!), height: 200, width: double.infinity, fit: BoxFit.cover),
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: GestureDetector(
                              onTap: () => setState(() => _pickedImagePath = null),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                                child: const Icon(Icons.close, color: Colors.white, size: 20),
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      InkWell(
                        onTap: _showImageSourceDialog,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          height: 120,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
                            borderRadius: BorderRadius.circular(12),
                            color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_a_photo, size: 32, color: Theme.of(context).colorScheme.primary),
                              const SizedBox(height: 8),
                              Text(
                                'Add Image',
                                style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 24),

                    _buildLabel('Instructions (Optional)'),
                    TextFormField(
                      controller: _instructionsController,
                      decoration: InputDecoration(
                        hintText: 'Any specific form cues or notes?',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.3)),
                        ),
                        prefixIcon: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: const [Padding(padding: EdgeInsets.only(top: 16.0), child: Icon(Icons.description))],
                        ),
                      ),
                      maxLines: 4,
                    ),
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: ElevatedButton(
                onPressed: _isLoading ? null : _saveExercise,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(56),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: _isLoading
                    ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Save Exercise', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
