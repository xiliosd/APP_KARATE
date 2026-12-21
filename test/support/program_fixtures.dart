Map<String, dynamic> text(String es, [String? en]) {
  return {'es': es, 'en': ?en};
}

Map<String, dynamic> criterion(Map<String, dynamic> metric, String id) {
  return {
    'id': id,
    'metric': metric,
    'target': 100.0,
    'tolerance': 10,
    'weight': 2,
    'label': text('Etiqueta', 'Label'),
    'correctionWhenLow': text('Más'),
    'correctionWhenHigh': text('Menos'),
  };
}

Map<String, dynamic> buildProgramJson() {
  return {
    'id': 'liga-bogota',
    'name': text('Programa', 'Program'),
    'version': '1.0.0',
    'author': 'Oscar',
    'defaultLanguage': 'es',
    'sources': ['fuente'],
    'grades': [
      {
        'id': '10-kyu',
        'order': 1,
        'name': text('10º kyu'),
        'beltColor': '#FFFFFF',
        'requirements': [
          {'elementId': 'zenkutsu-dachi', 'note': text('Nota')},
          {'elementId': 'heian-shodan'},
        ],
      },
    ],
    'catalog': {
      'zenkutsu-dachi': {
        'id': 'zenkutsu-dachi',
        'kind': 'dachi',
        'japaneseName': 'Zenkutsu-dachi',
        'name': text('Posición adelantada', 'Front stance'),
        'description': text('Descripción'),
        'cameraView': 'side',
        'evaluation': 'criteria',
        'criteria': [
          criterion({
            'type': 'jointAngle',
            'a': 'front.hip',
            'vertex': 'front.knee',
            'c': 'front.ankle',
          }, 'knee'),
          criterion({
            'type': 'segmentTilt',
            'from': 'mid.hip',
            'to': 'nose',
          }, 'torso'),
          criterion({
            'type': 'normalizedOffset',
            'a': 'front.ankle',
            'b': 'back.ankle',
            'axis': 'horizontal',
            'referenceFrom': 'front.hip',
            'referenceTo': 'front.ankle',
          }, 'stance'),
        ],
        'notChecked': [text('Peso')],
        'sources': ['libro'],
      },
      'heian-shodan': {
        'id': 'heian-shodan',
        'kind': 'kata',
        'japaneseName': 'Heian Shodan',
        'name': text('Heian Shodan'),
        'description': text('Kata'),
        'evaluation': 'none',
        'components': ['zenkutsu-dachi'],
      },
    },
  };
}
