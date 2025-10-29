import 'dart:convert';
import 'dart:typed_data';
import 'package:bcrypt/bcrypt.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/user_model.dart';
import '../services/user_repo.dart';
import '../services/auth_service.dart';
import 'package:provider/provider.dart';

class UserFormPage extends StatefulWidget {
  final AppUser? user;
  const UserFormPage({super.key, this.user});

  @override
  State<UserFormPage> createState() => _UserFormPageState();
}

class _UserFormPageState extends State<UserFormPage> {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  Uint8List? _imageBytes;
  bool _loading = false;

  // Màu sắc theo mockup
  final _gradTop = const Color(0xFFFFF3E0);   // kem nhạt
  final _gradBottom = const Color(0xFFF6C88F); // vàng cam
  final _panel = const Color(0xFFD79D6B);     // nâu nhạt
  final _fieldFill = const Color(0xFFF1E0D0); // kem cho textfield
  final _button = const Color(0xFFB44215);    // cam nâu
  final _hint = const Color(0xFFCA6C50);      // hint text hơi cam

  @override
  void initState() {
    super.initState();
    final u = widget.user;
    if (u != null) {
      _username.text = u.username;
      _email.text = u.email;

      if (u.imageData.isNotEmpty) {
        try {
          _imageBytes = base64Decode(u.imageData);
        } catch (e) {
          // ignore lỗi decode
        }
      }
    }
  }

  Future<void> _pickImage() async {
    final x = await ImagePicker()
        .pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (x == null) return;
    final bytes = await x.readAsBytes();
    if (!mounted) return;
    setState(() => _imageBytes = bytes);
  }

  InputDecoration _decoration(String label) => InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: _hint),
        filled: true,
        fillColor: _fieldFill,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide.none,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final repo = UserRepo();
    final auth = context.read<AuthService>(); // giữ nguyên để không phá context

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.black87,
        
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [_gradTop, _gradBottom],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              // Panel bo tròn lớn phía dưới
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  height: MediaQuery.of(context).size.height * 0.78,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: _panel,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(32),
                      topRight: Radius.circular(32),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 88, 16, 16),
                    child: Form(
                      key: _form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _username,
                            decoration: _decoration('Username'),
                            validator: (v) =>
                                v != null && v.isNotEmpty ? null : 'Bắt buộc',
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _email,
                            decoration: _decoration('Email'),
                            validator: (v) =>
                                v != null && v.contains('@') ? null : 'Email sai',
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _password,
                            obscureText: true,
                            decoration: _decoration(widget.user == null
                                ? 'Password'
                                : 'Password (để trống nếu không đổi)'),
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            height: 50,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _button,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(26),
                                ),
                                elevation: 0,
                              ),
                              onPressed: _loading
                                  ? null
                                  : () async {
                                      if (!_form.currentState!.validate()) return;
                                      setState(() => _loading = true);
                                      try {
                                        final id = widget.user?.id ??
                                            _email.text.trim();

                                        String hashed =
                                            widget.user?.password ?? '******';
                                        if (_password.text.isNotEmpty) {
                                          hashed = BCrypt.hashpw(
                                              _password.text.trim(),
                                              BCrypt.gensalt());
                                        }

                                        final imageData = _imageBytes != null
                                            ? base64Encode(_imageBytes!)
                                            : (widget.user?.imageData ?? '');

                                        final user = AppUser(
                                          id: id,
                                          username: _username.text.trim(),
                                          email: _email.text.trim(),
                                          imageData: imageData,
                                          password: hashed,
                                        );

                                        if (widget.user == null) {
                                          await repo.create(user);
                                        } else {
                                          await repo.update(user);
                                        }

                                        if (mounted) Navigator.pop(context);
                                      } catch (e) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text('Lỗi: $e')),
                                        );
                                      } finally {
                                        if (mounted) {
                                          setState(() => _loading = false);
                                        }
                                      }
                                    },
                              child: Text(
                                _loading ? 'Đang lưu...' : 'Lưu',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Avatar nổi ở giữa, có bóng
              Positioned(
                top: 28,
                child: GestureDetector(
                  onTap: _pickImage,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.15),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: CircleAvatar(
                      radius: 100,
                      backgroundColor: Colors.white,
                      backgroundImage:
                          _imageBytes != null ? MemoryImage(_imageBytes!) : null,
                      child: _imageBytes == null
                          ? Icon(Icons.image_outlined,
                              size: 80, color: Colors.black87)
                          : null,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
