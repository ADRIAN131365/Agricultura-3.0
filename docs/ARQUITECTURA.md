# Arquitectura

```text
Cámara / galería
      ↓
Decodificación y orientación EXIF
      ↓
Validación técnica tolerante
      ↓
Redimensionamiento completo a 224 x 224
      ↓
MobileNetV2 TensorFlow Lite
      ↓
Sano / Sigatoka moderada / Sigatoka severa
      ↓
Resultado, recomendaciones e historial local
```

La normalización MobileNetV2 está incorporada dentro del modelo.
