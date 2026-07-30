# Primera ejecución

```bash
flutter clean
flutter pub get
flutter analyze
flutter test
flutter run
```

El modelo final recibe RGB `float32` en rango `0..255`. La normalización ya forma parte del archivo TFLite; no dividas los píxeles por 255.
