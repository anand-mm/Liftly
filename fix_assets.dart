import 'dart:convert';
import 'dart:io';

void main() {
  final jsonFile = File('assets/data/exercises.json');
  final imagesDir = Directory('assets/images/exercises');

  final String jsonString = jsonFile.readAsStringSync();
  final List<dynamic> data = json.decode(jsonString);

  final List<String> imageFiles = imagesDir
      .listSync()
      .whereType<File>()
      .map((e) => e.path.replaceAll('\\', '/').split('/').last)
      .toList();

  int fixedCount = 0;
  for (var exercise in data) {
    final imageAsset = exercise['imageAsset'] as String?;
    if (imageAsset != null && imageAsset.isNotEmpty) {
      final fileName = imageAsset.split('/').last;
      if (!imageFiles.contains(fileName)) {
        // Try to find a close match
        String? match;
        // Check for dashes vs underscores
        final underscored = fileName.replaceAll('-', '_');
        final dashed = fileName.replaceAll('_', '-');
        
        for (var f in imageFiles) {
          if (f.toLowerCase() == fileName.toLowerCase() ||
              f.toLowerCase() == underscored.toLowerCase() ||
              f.toLowerCase() == dashed.toLowerCase() ||
              f.replaceAll('-', '_').toLowerCase() == fileName.replaceAll('-', '_').toLowerCase()) {
            match = f;
            break;
          }
        }
        
        // Manual mapping for tricky ones
        if (match == null) {
          if (fileName == 'Peck_Deck.png') match = 'Pec_Deck.png';
          if (fileName == 'Dumbbell_Bent_Over_Row_.png') match = 'Dumbbell_Bent-Over_Row_(Single_Arm).png';
          if (fileName == 'plank_get_ups.svg') match = 'Plank_Get_Ups.svg';
          if (fileName == 'Dumbbell_Romanian_Deadlift.png') match = 'Dumbbell_Stiff-Leg_Deadlift.png';
          if (fileName == 'Barbell_Romanian_Deadlift.png') match = 'Barbell_Stiff-Leg_Deadlift.png';
          if (fileName == 'Mini_Band_Air_Squat.png') match = 'Mini-Band_Air_Squat.png';
          if (fileName == 'Fire_Hydrant.png') match = 'Fire_Hydrants.png';
          if (fileName == 'Mini_Band_Lateral_Walks.png') match = 'Lateral_Mini-Band_Walk.png';
          if (fileName == 'Kettlebell_Swing.png') match = 'Kettlebell_Swings.png';
          if (fileName == 'logo_simplyfitness.svg') match = 'Meal_Plan_Creator.svg'; // Just a fallback
        }

        if (match != null) {
          exercise['imageAsset'] = 'assets/images/exercises/$match';
          fixedCount++;
          print('Fixed $fileName -> $match');
        } else {
          print('Could not fix $fileName');
        }
      }
    }
  }
  
  if (fixedCount > 0) {
    jsonFile.writeAsStringSync(json.encode(data));
    print('Fixed $fixedCount image paths in JSON.');
  }
}
