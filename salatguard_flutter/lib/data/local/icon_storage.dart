import 'dart:io';
import 'dart:typed_data';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:flutter/foundation.dart';

class IconStorage {
  static Future<String> _getIconsDir() async {
    final dbPath = await getDatabasesPath();
    final dir = Directory(p.join(dbPath, 'app_icons'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir.path;
  }

  static Future<void> saveIcon(String packageName, Uint8List iconBytes) async {
    try {
      final dir = await _getIconsDir();
      final file = File(p.join(dir, '$packageName.png'));
      await file.writeAsBytes(iconBytes);
    } catch (e) {
      debugPrint('Error saving icon for $packageName: $e');
    }
  }

  static Future<Uint8List?> getIcon(String packageName) async {
    try {
      final dir = await _getIconsDir();
      final file = File(p.join(dir, '$packageName.png'));
      if (await file.exists()) {
        return await file.readAsBytes();
      }
    } catch (e) {
      debugPrint('Error reading icon for $packageName: $e');
    }
    return null;
  }

  static Future<void> deleteIcon(String packageName) async {
    try {
      final dir = await _getIconsDir();
      final file = File(p.join(dir, '$packageName.png'));
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      debugPrint('Error deleting icon for $packageName: $e');
    }
  }
}
