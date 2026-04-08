import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Utility function to bulk upload users.
/// WARNING: This uses client-side Auth SDK which signs in the user immediately upon creation.
/// This is NOT recommended for Admin panels unless you don't mind being logged out.
///
/// For a proper Admin bulk upload without logout, you should use Firebase Admin SDK on a backend (Node.js/Python).
///
/// However, for initial seeding, you can run this, but you will need to re-login as Admin after it finishes.
Future<void> seedUsers(List<Map<String, dynamic>> users) async {
  final FirebaseAuth auth = FirebaseAuth.instance;
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  for (var userData in users) {
    try {
      String email = userData['email'];
      String password =
          userData['password'] ??
          'defaultPassword123'; // Default password if not provided

      // Create Auth User
      UserCredential result = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      User? user = result.user;

      if (user != null) {
        // Remove password from firestore data
        Map<String, dynamic> firestoreData = Map.from(userData);
        firestoreData.remove('password');

        // Add default fields if missing
        firestoreData.putIfAbsent('role', () => 'aslab');
        firestoreData.putIfAbsent(
          'createdAt',
          () => FieldValue.serverTimestamp(),
        );

        // Save to Firestore
        await firestore.collection('users').doc(user.uid).set(firestoreData);
        print('Created user: ${user.email}');
      }

      // Sign out immediately so we can create the next one (loop)
      // Note: This is slow and inefficient but works for client-side seeding.
      await auth.signOut();
    } catch (e) {
      print('Error creating user ${userData['email']}: $e');
    }
  }
  print('Seeding complete.');
}

// Example Data
final List<Map<String, dynamic>> dummyUsers = [
  {
    'email': 'admin@dtc.com',
    'password': 'admin123', // Change this!
    'role': 'admin',
    'name': 'Super Admin',
    'nim': '000000',
    'faculty': 'Engineering',
    'prodi': 'Informatics',
    'batch': '2020',
    'position': 'Head of Lab',
    'whatsapp': '08123456789',
    'linkedin': '-',
    'instagram': '-',
  },
  {
    'email': 'aslab1@dtc.com',
    'password': 'aslab123',
    'role': 'aslab',
    'name': 'John Doe',
    'nim': '1201190001',
    'faculty': 'Engineering',
    'prodi': 'Informatics',
    'batch': '2021',
    'position': 'Assistant',
    'whatsapp': '08123456789',
    'linkedin': 'linkedin.com/in/johndoe',
    'instagram': '@johndoe',
  },
  // Add more users here...
];
