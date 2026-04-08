class UserModel {
  final String uid;
  final String role; // 'admin' | 'aslab' | 'talent'
  final String name;
  final String nim;
  final String faculty;
  final String prodi;
  final String batch;
  final String position;
  final String email;
  final String whatsapp;
  final String linkedin;
  final String instagram;
  final String? fcmToken;

  UserModel({
    required this.uid,
    required this.role,
    required this.name,
    required this.nim,
    required this.faculty,
    required this.prodi,
    required this.batch,
    required this.position,
    required this.email,
    required this.whatsapp,
    required this.linkedin,
    required this.instagram,
    this.fcmToken,
  });

  factory UserModel.fromMap(Map<String, dynamic> data, String uid) {
    return UserModel(
      uid: uid,
      role: data['role'] ?? 'aslab',
      name: data['name'] ?? '',
      nim: data['nim'] ?? '',
      faculty: data['faculty'] ?? '',
      prodi: data['prodi'] ?? '',
      batch: data['batch'] ?? '',
      position: data['position'] ?? '',
      email: data['email'] ?? '',
      whatsapp: data['whatsapp'] ?? '',
      linkedin: data['linkedin'] ?? '',
      instagram: data['instagram'] ?? '',
      fcmToken: data['fcmToken'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'role': role,
      'name': name,
      'nim': nim,
      'faculty': faculty,
      'prodi': prodi,
      'batch': batch,
      'position': position,
      'email': email,
      'whatsapp': whatsapp,
      'linkedin': linkedin,
      'instagram': instagram,
      'fcmToken': fcmToken,
    };
  }
}
