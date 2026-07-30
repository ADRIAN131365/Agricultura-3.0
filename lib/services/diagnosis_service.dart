class DiagnosisService {
  DiagnosisService._();

  static String _normalize(String label) =>
      label.trim().toLowerCase().replaceAll(' ', '_');

  static String displayLabel(String label) {
    switch (_normalize(label)) {
      case 'sano':
        return 'Hoja sana';
      case 'sigatoka_moderada':
        return 'Sigatoka moderada';
      case 'sigatoka_severa':
        return 'Sigatoka severa';
      default:
        return 'Resultado desconocido';
    }
  }

  static String diagnosis(String label) {
    switch (_normalize(label)) {
      case 'sano':
        return 'No se observan patrones compatibles con Sigatoka Negra en la '
            'imagen analizada.';
      case 'sigatoka_moderada':
        return 'La hoja presenta patrones visuales compatibles con una etapa '
            'moderada de Sigatoka Negra.';
      case 'sigatoka_severa':
        return 'La hoja presenta patrones visuales compatibles con una etapa '
            'avanzada de Sigatoka Negra.';
      default:
        return 'No fue posible generar un diagnóstico para esta imagen.';
    }
  }

  static List<String> recommendations(String label) {
    switch (_normalize(label)) {
      case 'sano':
        return const <String>[
          'Mantener el monitoreo periódico del cultivo.',
          'Evitar acumulaciones prolongadas de humedad en el follaje.',
          'Registrar nuevas manchas o cambios de coloración.',
        ];
      case 'sigatoka_moderada':
        return const <String>[
          'Revisar las plantas cercanas para identificar nuevos síntomas.',
          'Retirar hojas muy afectadas siguiendo el manejo técnico local.',
          'Consultar a un técnico agrícola antes de aplicar fungicidas.',
          'Mejorar ventilación y drenaje cuando sea posible.',
        ];
      case 'sigatoka_severa':
        return const <String>[
          'Solicitar evaluación de un técnico agrícola con prioridad.',
          'Aislar y retirar material foliar severamente afectado.',
          'Revisar de inmediato el plan de manejo fitosanitario.',
          'No aplicar productos sin verificar su autorización y dosificación.',
        ];
      default:
        return const <String>[
          'Intente otra fotografía desde un ángulo o distancia diferente.',
          'No es necesario usar un fondo especial ni llenar todo el encuadre.',
        ];
    }
  }
}
