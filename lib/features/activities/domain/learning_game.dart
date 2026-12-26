enum LearningGame {
  memoryPairs(
    id: 'game_memory_pairs',
    title: 'Memory match',
    description: 'Turn over cards and find the friendly picture pairs.',
    illustration: '🧸',
  ),
  pictureMatch(
    id: 'game_picture_match',
    title: 'Picture match',
    description: 'Look closely and find the picture that matches.',
    illustration: '🐸',
  ),
  shapeFinder(
    id: 'game_shape_finder',
    title: 'Shape finder',
    description: 'Spot circles, squares, and triangles together.',
    illustration: '🔺',
  );

  const LearningGame({
    required this.id,
    required this.title,
    required this.description,
    required this.illustration,
  });

  final String id;
  final String title;
  final String description;
  final String illustration;
}
