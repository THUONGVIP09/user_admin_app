import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

class UserRepo {
  final _col = FirebaseFirestore.instance.collection('users');

  Stream<List<AppUser>> streamUsers({String query = ''}) {
    return _col.snapshots().map((snap) {
      final users = snap.docs.map((d) {
        final data = d.data();
        // đảm bảo đọc đúng field imageData từ Firestore
        return AppUser.fromMap(d.id, data);
      }).toList();

      if (query.isEmpty) return users;
      return users
          .where((u) =>
              u.username.toLowerCase().contains(query.toLowerCase()) ||
              u.email.toLowerCase().contains(query.toLowerCase()))
          .toList();
    });
  }
  

  Future<void> create(AppUser user) => _col.doc(user.id).set(user.toMap());
  Future<void> update(AppUser user) => _col.doc(user.id).update(user.toMap());
  Future<void> delete(String id) => _col.doc(id).delete();
}
