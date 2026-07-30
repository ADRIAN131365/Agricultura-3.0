# Integración del validador hoja/no hoja

La aplicación usa dos modelos en secuencia:

1. `assets/validador_hoja.tflite`
   - salida `no_hoja` / `hoja_platano`
   - umbral de aceptación leído desde `assets/validador_config.json`
2. `assets/modelo_sigatoka.tflite`
   - salida `sano` / `sigatoka_moderada` / `sigatoka_severa`

Flujo:

```text
imagen -> validación técnica -> validador hoja/no hoja
  -> no_hoja: "Formato no válido"
  -> hoja_platano: clasificador de Sigatoka
```

La normalización `x / 127.5 - 1` está incorporada dentro de ambos modelos. Flutter envía RGB `float32` en rango `0..255`.
