import 'dart:convert';
import 'dart:io';

void main() {
  final jsonFile = File('assets/data/exercises.json');
  final imagesDir = Directory('assets/images/exercises');

  if (!jsonFile.existsSync()) {
    print('JSON file not found.');
    return;
  }
  if (!imagesDir.existsSync()) {
    print('Images directory not found.');
    return;
  }

  final String jsonString = jsonFile.readAsStringSync();
  final List<dynamic> data = json.decode(jsonString);

  final List<String> imageFiles = imagesDir
      .listSync()
      .whereType<File>()
      .map((e) => e.path.replaceAll('\\', '/').split('/').last)
      .toList();

  int missingCount = 0;
  for (var exercise in data) {
    final imageAsset = exercise['imageAsset'] as String?;
    if (imageAsset != null && imageAsset.isNotEmpty) {
      final fileName = imageAsset.split('/').last;
      if (!imageFiles.contains(fileName)) {
        print('Missing image for ${exercise['name']}: $fileName');
        missingCount++;
      }
    }
  }
  print('Total missing images: $missingCount');
}
