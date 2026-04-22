# TFLite Model Assets

Place your trained TensorFlow Lite model here:

```
app/src/main/assets/prayer_mat_detector.tflite
```

The model will be loaded by `PrayerMatClassifier.kt` using:
```kotlin
val model = FileUtil.loadMappedFile(context, "prayer_mat_detector.tflite")
val interpreter = Interpreter(model)
```

## Model Requirements
- Input: RGB image tensor, typically 224×224×3 (NHWC format)
- Output: Classification probabilities for each class
- Class 0: not_prayer_mat
- Class 1: prayer_mat (sajadah)
- Confidence > 0.85 required to unlock

## Training Resources
- TensorFlow Lite Model Maker: https://www.tensorflow.org/lite/models/modify/model_maker
- Collect sample images of prayer mats from various angles and lighting conditions
- Also collect negative samples (floors, rugs, etc.) for accurate classification
