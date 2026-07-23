import 'dart:io';
import 'package:image/image.dart';

void main() {
  final imgBytes = File('assets/splash_logo.png').readAsBytesSync();
  final img = decodeImage(imgBytes);
  if (img == null) return;
  
  // Create a new image with #0A1128 background
  final bg = Image(width: img.width, height: img.height);
  // Fill with navy blue
  fill(bg, color: ColorRgb8(10, 17, 40));
  
  // Composite the original image over the background
  compositeImage(bg, img);
  
  File('assets/icon.png').writeAsBytesSync(encodePng(bg));
  File('assets/icon1.png').writeAsBytesSync(encodePng(bg));
  print("Created new icons");
}
