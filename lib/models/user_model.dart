import 'package:firebase_auth/firebase_auth.dart';

class UserModel {
  final String uid;
  final String? displayName;
  final String? email;
  final String? photoURL;

  const UserModel({
    required this.uid,
    this.displayName,
    this.email,
    this.photoURL,
  });

  factory UserModel.fromFirebase(User user) {
    return UserModel(
      uid: user.uid,
      displayName: user.displayName,
      email: user.email,
      photoURL: user.photoURL,
    );
  }
}
