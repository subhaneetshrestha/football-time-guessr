/// The example payload from `apps/api/docs/daily-round.md`.
Map<String, Object?> contractExample() => {
  'date': '2026-12-12',
  'timeline': {'startYear': 1872, 'endYear': 2026},
  'photos': [
    {
      'id': 'Q3265412',
      'imageUrl': 'https://upload.wikimedia.org/photo.jpg',
      'takenAt': '2012-06-13',
      'datePrecision': 'day',
      'title':
          '2012 UEFA European Championship Match 12, Netherlands v Germany',
      'description':
          'association football match at Metalist Stadium during 2012 UEFA '
          'European Championship with score 1:2',
      'location': {
        'lat': 49.980858,
        'lng': 36.261703,
        'name': 'Metalist Stadium',
      },
      'difficulty': 'easy',
      'attribution': {
        'artist': 'Ailura',
        'license': 'CC BY-SA 3.0 AT',
        'sourceUrl': 'https://commons.wikimedia.org/wiki/File:x.jpg',
      },
    },
  ],
};
