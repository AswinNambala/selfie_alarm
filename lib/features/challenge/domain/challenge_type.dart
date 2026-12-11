/// The single live-camera selfie challenge required to turn off an alarm.
enum ChallengeType {
  smile(
    id: 'smile',
    shortCue: 'Smile',
    title: 'Big Smile',
    description: 'Open both eyes and smile at the camera',
  );

  const ChallengeType({
    required this.id,
    required this.shortCue,
    required this.title,
    required this.description,
  });

  final String id;
  final String shortCue;
  final String title;
  final String description;
}
