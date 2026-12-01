enum RobotEmotion {
  idle,
  happy,
  listening,
  thinking,
  vibing,
  focused,
  alert,
  sleepy;

  static RobotEmotion fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'happy':
        return RobotEmotion.happy;
      case 'listening':
        return RobotEmotion.listening;
      case 'thinking':
        return RobotEmotion.thinking;
      case 'vibing':
        return RobotEmotion.vibing;
      case 'focused':
        return RobotEmotion.focused;
      case 'alert':
        return RobotEmotion.alert;
      case 'sleepy':
        return RobotEmotion.sleepy;
      default:
        return RobotEmotion.idle;
    }
  }
}
