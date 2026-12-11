/// The five supported live-camera selfie challenges.
enum ChallengeType {
  smile(
    id: 'smile',
    shortCue: 'Smile',
    title: 'Big Smile',
    description: 'Open both eyes and smile at the camera',
  ),
  turnHeadLeft(
    id: 'turn_head_left',
    shortCue: 'Turn left',
    title: 'Turn Head Left',
    description: 'Keep both eyes open and turn your head left',
  ),
  turnHeadRight(
    id: 'turn_head_right',
    shortCue: 'Turn right',
    title: 'Turn Head Right',
    description: 'Keep both eyes open and turn your head right',
  ),
  winkLeftEye(
    id: 'wink_left_eye',
    shortCue: 'Wink left',
    title: 'Close Left Eye',
    description: 'Close your left eye and keep your right eye open',
  ),
  winkRightEye(
    id: 'wink_right_eye',
    shortCue: 'Wink right',
    title: 'Close Right Eye',
    description: 'Close your right eye and keep your left eye open',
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

  static ChallengeType? fromId(String? id) {
    if (id == null) return null;
    for (final value in ChallengeType.values) {
      if (value.id == id) return value;
    }
    return null;
  }
}
