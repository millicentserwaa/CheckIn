class UserProfile {
  final String name;
  final DateTime dateOfBirth;
  final String gender;
  final bool hasHypertension;
  final bool hasDiabetes;
  final bool hasPriorStroke;
  final bool hasHeartFailure;
  final bool hasVascularDisease;

  UserProfile({
    required this.name,
    required this.dateOfBirth,
    required this.gender,
    required this.hasHypertension,
    required this.hasDiabetes,
    required this.hasPriorStroke,
    required this.hasHeartFailure,
    required this.hasVascularDisease,
  });

  int get age {
    final today = DateTime.now();
    int age = today.year - dateOfBirth.year;
    if (today.month < dateOfBirth.month ||
        (today.month == dateOfBirth.month && today.day < dateOfBirth.day)) {
      age--;
    }
    return age;
  }

  int get strokeRiskScore {
    int score = 0;
    if (hasHeartFailure) score += 1;
    if (hasHypertension) score += 1;
    if (age >= 75)
      score += 2;
    else if (age >= 65)
      score += 1;
    if (hasDiabetes) score += 1;
    if (hasPriorStroke) score += 2;
    if (hasVascularDisease) score += 1;
    if (gender == 'Female') score += 1;
    return score;
  }

  String get strokeRiskLevel {
    if (gender == 'Male') {
      if (strokeRiskScore == 0) return 'Low';
      if (strokeRiskScore == 1) return 'Moderate';
      return 'High';
    } else {
      if (strokeRiskScore <= 1) return 'Low';
      if (strokeRiskScore == 2) return 'Moderate';
      return 'High';
    }
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      name: map['name'],
      dateOfBirth: DateTime.parse(map['dateOfBirth']),
      gender: map['gender'],
      hasHypertension: map['hasHypertension'],
      hasDiabetes: map['hasDiabetes'],
      hasPriorStroke: map['hasPriorStroke'],
      hasHeartFailure: map['hasHeartFailure'],
      hasVascularDisease: map['hasVascularDisease'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'dateOfBirth': dateOfBirth.toIso8601String(),
      'gender': gender,
      'hasHypertension': hasHypertension,
      'hasDiabetes': hasDiabetes,
      'hasPriorStroke': hasPriorStroke,
      'hasHeartFailure': hasHeartFailure,
      'hasVascularDisease': hasVascularDisease,
    };
  }
}
