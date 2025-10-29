import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/user_repo.dart';
import '../models/user_model.dart';
import 'user_form_page.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final _repo = UserRepo();
  String _query = '';
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  // nút icon dùng ảnh asset
  Widget _imgButton({
    required String asset,
    required VoidCallback onTap,
    String? tooltip,
    double size = 30,
    EdgeInsets padding = const EdgeInsets.all(8),
    Color? bg,
  }) {
    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: bg ?? Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: padding,
            child: Image.asset(asset, width: size, height: size),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();
    const primary = Color(0xFF8E7CC3);   // tím nhạt
    const cream   = Color(0xFFFFF7E6);   // nền ô tìm kiếm

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        leading: IconButton(
          onPressed: () => Navigator.maybePop(context),
          icon: Image.asset('assets/images/back.png', width: 22, height: 22),
          tooltip: 'Quay lại',
        ),
      
        centerTitle: false,
        actions: [
          _imgButton(
            asset: 'assets/images/cracking.png',
            tooltip: 'Đổi mật khẩu của tôi',
            onTap: () => _showChangeMyPasswordDialog(context),
          ),
          const SizedBox(width: 6),
          _imgButton(
            asset: 'assets/images/logout.png',
            tooltip: 'Đăng xuất',
            onTap: () async => auth.signOut(),
          ),
          const SizedBox(width: 10),
        ],
      ),

      // FAB bo tròn viền tím + ảnh "+"
      floatingActionButton: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: primary, width: 2.2),
          boxShadow: [
            BoxShadow(
              color: primary.withOpacity(0.18),
              blurRadius: 10,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: FloatingActionButton(
          backgroundColor: Colors.white,
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const UserFormPage()),
            );
          },
          child: Image.asset('assets/images/add-user.png', width: 40, height: 40),
        ),
      ),

      body: Column(
        children: [
          // Ô tìm kiếm: icon ảnh + nền vàng nhạt
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              style: const TextStyle(fontSize: 15),
              decoration: InputDecoration(
                hintText: 'Tìm user hoặc email...',
                hintStyle: TextStyle(color: Colors.grey.shade600),
                prefixIcon: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Image.asset('assets/images/search.png', width: 22, height: 22),
                ),
                prefixIconConstraints:
                    const BoxConstraints(minWidth: 22, minHeight: 22),
                filled: true,
                fillColor: cream,
                contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (v) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 300), () {
                  setState(() => _query = v.trim());
                });
              },
            ),
          ),

          // Danh sách users
          Expanded(
            child: StreamBuilder<List<AppUser>>(
              stream: _repo.streamUsers(query: _query),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Lỗi: ${snapshot.error}'));
                }
                final users = snapshot.data ?? [];
                if (users.isEmpty) {
                  return const Center(
                    child: Text('Chưa có user nào', style: TextStyle(color: Colors.grey)),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 80),
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemCount: users.length,
                  itemBuilder: (context, i) {
                    final u = users[i];

                    // Avatar giữ nguyên: base64 nếu có, không thì khung tròn mặc định
                    final avatar = (u.imageData.isNotEmpty)
                        ? CircleAvatar(
                            radius: 26,
                            backgroundImage: MemoryImage(base64Decode(u.imageData)),
                          )
                        : const CircleAvatar(
                            radius: 26,
                            backgroundColor: Color(0xFFEDEAF6),
                            child: Icon(Icons.person, color: Colors.black54),
                          );

                    return Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.06),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        leading: avatar,
                        title: Text(
                          u.username,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Colors.black87,
                          ),
                        ),

                        // THAY = email của user (1 dòng, có dấu "...")
                        subtitle: Text(
                          u.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.black54, height: 1.3),
                        ),

                        // tránh overflow: cố định vùng trailing
                        trailing: SizedBox(
                          width: 100,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              _imgButton(
                                asset: 'assets/images/edit.png',
                                tooltip: 'Chỉnh sửa',
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => UserFormPage(user: u),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(width: 4),
                              _imgButton(
                                asset: 'assets/images/recycle-bin.png',
                                tooltip: 'Xóa',
                                onTap: () async {
                                  final ok = await showDialog<bool>(
                                        context: context,
                                        builder: (_) => AlertDialog(
                                          title: const Text('Xóa user?'),
                                          content: Text('Bạn chắc muốn xóa ${u.username}?'),
                                          actions: [
                                            TextButton(
                                              onPressed: () => Navigator.pop(context, false),
                                              child: const Text('Hủy'),
                                            ),
                                            FilledButton(
                                              onPressed: () => Navigator.pop(context, true),
                                              child: const Text('Xóa'),
                                            ),
                                          ],
                                        ),
                                      ) ??
                                      false;
                                  if (ok) await _repo.delete(u.id);
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showChangeMyPasswordDialog(BuildContext context) async {
    final _form = GlobalKey<FormState>();
    final currentCtrl = TextEditingController();
    final nextCtrl = TextEditingController();
    bool loading = false;

    await showDialog(
      context: context,
      barrierDismissible: !loading,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Đổi mật khẩu của tôi'),
          content: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: currentCtrl,
                  decoration: const InputDecoration(labelText: 'Mật khẩu hiện tại'),
                  obscureText: true,
                  validator: (v) => (v != null && v.isNotEmpty) ? null : 'Nhập mật khẩu hiện tại',
                ),
                TextFormField(
                  controller: nextCtrl,
                  decoration: const InputDecoration(labelText: 'Mật khẩu mới (≥ 6 ký tự)'),
                  obscureText: true,
                  validator: (v) => (v != null && v.length >= 6) ? null : 'Tối thiểu 6 ký tự',
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: loading ? null : () => Navigator.pop(ctx),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: loading
                  ? null
                  : () async {
                      if (!_form.currentState!.validate()) return;
                      setState(() => loading = true);
                      try {
                        final user = firebase_auth.FirebaseAuth.instance.currentUser;
                        if (user == null) throw 'Chưa đăng nhập';
                        final cred = firebase_auth.EmailAuthProvider.credential(
                          email: user.email!,
                          password: currentCtrl.text.trim(),
                        );
                        await user.reauthenticateWithCredential(cred);
                        await user.updatePassword(nextCtrl.text.trim());
                        if (context.mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Đã đổi mật khẩu')),
                          );
                        }
                      } catch (e) {
                        setState(() => loading = false);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Lỗi: $e')),
                          );
                        }
                      }
                    },
              child: Text(loading ? 'Đang đổi…' : 'Đổi'),
            ),
          ],
        ),
      ),
    );
  }
}
