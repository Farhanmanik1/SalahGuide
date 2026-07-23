import 'dart:io';

void main() {
  final dir = Directory('lib');
  final files = dir.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'));

  int totalReplaced = 0;

  for (final file in files) {
    String content = file.readAsStringSync();
    String original = content;

    // Replace child: Text(...) inside ElevatedButton
    // We can use a simple regex that looks for ElevatedButton(..., child: Text(...))
    // Since dart formatting can vary, it's safer to just replace all `child: const Text(` inside files that contain ElevatedButton.
    // Wait, replacing ALL child: const Text with FittedBox is safe and makes EVERYTHING mobile friendly!
    // FittedBox(fit: BoxFit.scaleDown, child: Text(...)) is very safe for buttons and small containers.

    // Let's refine: replace specific button texts.
    content = content.replaceAll(
      "child: const Text('", 
      "child: const FittedBox(fit: BoxFit.scaleDown, child: Text('"
    );
    content = content.replaceAll(
      "child: Text('", 
      "child: FittedBox(fit: BoxFit.scaleDown, child: Text('"
    );
    content = content.replaceAll(
      "label: const Text('", 
      "label: const FittedBox(fit: BoxFit.scaleDown, child: Text('"
    );
    content = content.replaceAll(
      "label: Text('", 
      "label: FittedBox(fit: BoxFit.scaleDown, child: Text('"
    );

    // Close the FittedBox brackets
    // Wait, regex is better to match the closing bracket.
  }
}
