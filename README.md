# Sigatoka IA

Aplicación Flutter offline para apoyar la clasificación del estado de Sigatoka Negra en hojas de plátano verde.

## Modelo integrado

- Arquitectura: MobileNetV2 con transfer learning y fine-tuning.
- Entrada: `1 x 224 x 224 x 3`, RGB `float32` en rango `0..255`.
- Normalización: incluida dentro del modelo (`x / 127.5 - 1`).
- Salida: tres probabilidades en este orden:
  1. `sano`
  2. `sigatoka_moderada`
  3. `sigatoka_severa`

## Funciones

- Cámara y galería.
- Escáner con superposición visual del resultado.
- Inferencia completamente offline con TensorFlow Lite.
- Diagnóstico, confianza y recomendaciones.
- Historial local de análisis.
- Validación técnica tolerante para uso en campo: solo rechaza archivos ilegibles, casi negros, casi blancos o extremadamente pequeños.

## Ejecutar

```bash
flutter clean
flutter pub get
flutter analyze
flutter run
```

Se recomienda probar primero en un teléfono Android físico. La aplicación requiere Android 7.0 (API 24) o superior.

## Importante

El resultado es una herramienta de apoyo y no sustituye la evaluación de un profesional agrícola. El modelo fue entrenado con un conjunto limitado y puede confundir estados moderados y severos.
