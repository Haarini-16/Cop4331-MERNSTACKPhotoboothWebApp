import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

//same api the website uses
const String apiUrl = 'https://cop4331group4.com/api';

//same cloudinary setup as frontend/src/utils/CloudinaryUtil.js
const String cloudName = 'whxfv8tk';
const String uploadPreset = 'photobooth_preset';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Photobooth',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const LoginPage(),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _loginController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  String _errorMessage = '';
  bool _isLoading = false;

  Future<void> _login() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });
    try {
      final response = await http.post(
        Uri.parse('$apiUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': _loginController.text,
          'password': _passwordController.text,
        }),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        //api sends back {token, user}
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => StripsPage(
                token: data['token'],
                userId: data['user']['_id'],
                firstName: data['user']['firstName'] ?? '',
                lastName: data['user']['lastName'] ?? '',
              ),
            ),
          );
        }
      } else {
        setState(() {
          _errorMessage = data['error'] ?? 'Login failed. Please try again.';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Network error. Please check your connection.';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Login',
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),
              TextField(
                controller: _loginController,
                decoration: const InputDecoration(
                  labelText: 'Username',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isLoading ? null : _login,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator()
                    : const Text('Login', style: TextStyle(fontSize: 16)),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const RegisterPage()),
                  );
                },
                child: const Text("Don't have an account? Register"),
              ),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const ForgotPasswordPage()),
                  );
                },
                child: const Text('Forgot Password?'),
              ),
              const SizedBox(height: 16),
              if (_errorMessage.isNotEmpty)
                Text(
                  _errorMessage,
                  style: const TextStyle(color: Colors.red, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _loginController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _loginController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  String _errorMessage = '';
  String _successMessage = '';
  bool _isLoading = false;

  Future<void> _register() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
      _successMessage = '';
    });
    try {
      final response = await http.post(
        Uri.parse('$apiUrl/users'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'firstName': _firstNameController.text,
          'lastName': _lastNameController.text,
          'username': _loginController.text,
          'email': _emailController.text,
          'password': _passwordController.text,
        }),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 201) {
        //no token yet, they have to click the email link first
        setState(() {
          _successMessage = 'Account created! Check your email to verify, then log in.';
        });
      } else {
        setState(() {
          _errorMessage = data['error'] ?? 'Register failed. Please try again.';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Network error. Please check your connection.';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Widget _field(TextEditingController controller, String label, {bool hide = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        obscureText: hide,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _field(_firstNameController, 'First Name'),
            _field(_lastNameController, 'Last Name'),
            _field(_loginController, 'Username'),
            _field(_emailController, 'Email'),
            _field(_passwordController, 'Password', hide: true),
            ElevatedButton(
              onPressed: _isLoading ? null : _register,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isLoading
                  ? const CircularProgressIndicator()
                  : const Text('Register', style: TextStyle(fontSize: 16)),
            ),
            const SizedBox(height: 16),
            if (_errorMessage.isNotEmpty)
              Text(_errorMessage, style: const TextStyle(color: Colors.red), textAlign: TextAlign.center),
            if (_successMessage.isNotEmpty)
              Text(_successMessage, style: const TextStyle(color: Colors.green), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _loginController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  String _errorMessage = '';
  String _successMessage = '';
  bool _isLoading = false;
  bool _codeSent = false;

  //step 1: email them a reset code
  Future<void> _sendCode() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
      _successMessage = '';
    });
    try {
      final response = await http.post(
        Uri.parse('$apiUrl/auth/forgot-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': _emailController.text}),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        setState(() {
          _codeSent = true;
          _successMessage = 'Password reset code sent to your email.';
        });
      } else {
        setState(() {
          _errorMessage = data['error'] ?? 'Password reset request failed.';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Network error. Please check your connection.';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  //step 2: code from the email + new password
  Future<void> _resetPassword() async {
    //same rule as the website
    if (_passwordController.text.length < 5) {
      setState(() {
        _errorMessage = 'Password must be at least 5 characters.';
        _successMessage = '';
      });
      return;
    }
    setState(() {
      _isLoading = true;
      _errorMessage = '';
      _successMessage = '';
    });
    try {
      final response = await http.post(
        Uri.parse('$apiUrl/auth/reset-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'code': _codeController.text,
          'password': _passwordController.text,
        }),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        setState(() {
          _successMessage = 'Password has been reset, you can log in now!';
        });
      } else {
        setState(() {
          _errorMessage = data['error'] ?? 'Failed to reset password.';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Network error. Please check your connection.';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Widget _field(TextEditingController controller, String label, {bool hide = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        obscureText: hide,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Forgot Password')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!_codeSent) ...[
              const Text('Enter your account email and we will send you a reset code.'),
              const SizedBox(height: 16),
              _field(_emailController, 'Email'),
              ElevatedButton(
                onPressed: _isLoading ? null : _sendCode,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator()
                    : const Text('Send Code', style: TextStyle(fontSize: 16)),
              ),
            ] else ...[
              const Text('Enter the code sent to your email and your new password.'),
              const SizedBox(height: 16),
              _field(_codeController, 'Reset Code'),
              _field(_passwordController, 'New Password', hide: true),
              ElevatedButton(
                onPressed: _isLoading ? null : _resetPassword,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator()
                    : const Text('Reset Password', style: TextStyle(fontSize: 16)),
              ),
            ],
            const SizedBox(height: 16),
            if (_errorMessage.isNotEmpty)
              Text(_errorMessage, style: const TextStyle(color: Colors.red), textAlign: TextAlign.center),
            if (_successMessage.isNotEmpty)
              Text(_successMessage, style: const TextStyle(color: Colors.green), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}

class StripsPage extends StatefulWidget {
  final String token;
  final String userId;
  final String firstName;
  final String lastName;

  const StripsPage({
    super.key,
    required this.token,
    required this.userId,
    required this.firstName,
    required this.lastName,
  });

  @override
  State<StripsPage> createState() => _StripsPageState();
}

class _StripsPageState extends State<StripsPage> {
  //each strip is {_id, imageUrl, layoutDimensions, createdAt}
  List<dynamic> _strips = [];
  String _message = '';
  bool _isLoading = false;

  //every strip call needs the login token
  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${widget.token}',
      };

  @override
  void initState() {
    super.initState();
    //show their gallery right away like the website
    _loadStrips();
  }

  Future<void> _loadStrips() async {
    setState(() {
      _isLoading = true;
      _message = '';
    });
    try {
      final response = await http.get(
        Uri.parse('$apiUrl/users/${widget.userId}/photobooths'),
        headers: _headers,
      );
      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        setState(() {
          //newest first
          _strips = data.reversed.toList();
          if (_strips.isEmpty) _message = 'No strips yet. Make one!';
        });
      } else {
        setState(() {
          _message = 'Could not load strips.';
        });
      }
    } catch (e) {
      setState(() {
        _message = 'Network error. Please check your connection.';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _emailStrip(String id) async {
    //the email takes a couple seconds
    setState(() {
      _message = 'Sending...';
    });
    try {
      final response = await http.post(
        Uri.parse('$apiUrl/photobooths/$id/email'),
        headers: _headers,
      );
      if (response.statusCode == 200) {
        setState(() {
          _message = 'Strip sent to your email!';
        });
      } else {
        setState(() {
          _message = jsonDecode(response.body)['error'] ?? 'Failed to send email.';
        });
      }
    } catch (e) {
      setState(() {
        _message = 'Network error. Please check your connection.';
      });
    }
  }

  Future<void> _deleteStrip(String id) async {
    try {
      final response = await http.delete(
        Uri.parse('$apiUrl/photobooths/$id'),
        headers: _headers,
      );
      //204 means it worked, no body comes back
      if (response.statusCode == 204) {
        setState(() {
          _strips.removeWhere((s) => s['_id'] == id);
          _message = 'Strip deleted.';
        });
      } else {
        setState(() {
          _message = jsonDecode(response.body)['error'] ?? 'Failed to delete strip.';
        });
      }
    } catch (e) {
      setState(() {
        _message = 'Network error. Please check your connection.';
      });
    }
  }

  Future<void> _openStudio() async {
    final saved = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StudioPage(token: widget.token, userId: widget.userId),
      ),
    );
    await _loadStrips();
    if (saved == true && mounted) {
      setState(() {
        _message = 'Strip saved!';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        //accounts made on the website have no first/last name
        title: Text(widget.firstName.isEmpty ? 'My Gallery' : 'Welcome, ${widget.firstName} ${widget.lastName}'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isLoading ? null : _loadStrips,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const LoginPage()),
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton.icon(
              onPressed: _openStudio,
              icon: const Icon(Icons.photo_camera),
              label: const Text('Make a Strip'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
            const SizedBox(height: 8),
            if (_isLoading) const Center(child: CircularProgressIndicator()),
            if (_message.isNotEmpty) Text(_message, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                itemCount: _strips.length,
                itemBuilder: (context, index) {
                  final strip = _strips[index];
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Column(
                        children: [
                          Image.network(
                            strip['imageUrl'].toString(),
                            height: 300,
                            //old test strips were just text urls
                            errorBuilder: (context, error, stack) => const Icon(Icons.broken_image, size: 64),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton.icon(
                                onPressed: () => _emailStrip(strip['_id']),
                                icon: const Icon(Icons.email),
                                label: const Text('Email'),
                              ),
                              TextButton.icon(
                                onPressed: () => _deleteStrip(strip['_id']),
                                icon: const Icon(Icons.delete, color: Colors.red),
                                label: const Text('Delete', style: TextStyle(color: Colors.red)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StudioPage extends StatefulWidget {
  final String token;
  final String userId;

  const StudioPage({super.key, required this.token, required this.userId});

  @override
  State<StudioPage> createState() => _StudioPageState();
}

class _StudioPageState extends State<StudioPage> {
  final ImagePicker _picker = ImagePicker();
  //lets us turn the strip on screen into a png
  final GlobalKey _stripKey = GlobalKey();
  List<XFile> _photos = [];
  String _errorMessage = '';
  bool _isSaving = false;

  Future<void> _pickPhotos() async {
    //up to 3 photos like the website
    final picked = await _picker.pickMultiImage(limit: 3);
    if (picked.isEmpty) return;
    setState(() {
      _photos = picked.take(3).toList();
      _errorMessage = '';
    });
  }

  Future<void> _saveStrip() async {
    if (_photos.isEmpty) {
      setState(() {
        _errorMessage = 'Pick at least one photo first.';
      });
      return;
    }
    setState(() {
      _isSaving = true;
      _errorMessage = '';
    });
    try {
      //200x600 strip at 3x = 600x1800 png, same size as the website's
      final boundary = _stripKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);

      //upload to cloudinary like the website does
      final upload = http.MultipartRequest(
        'POST',
        Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload'),
      );
      upload.fields['upload_preset'] = uploadPreset;
      upload.files.add(http.MultipartFile.fromBytes('file', png!.buffer.asUint8List(), filename: 'strip.png'));
      final uploadResponse = await http.Response.fromStream(await upload.send());
      if (uploadResponse.statusCode != 200) {
        setState(() {
          _errorMessage = 'Upload failed. Please try again.';
        });
        return;
      }
      final imageUrl = jsonDecode(uploadResponse.body)['secure_url'];

      //then save the link to our api
      final response = await http.post(
        Uri.parse('$apiUrl/users/${widget.userId}/photobooths'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
        body: jsonEncode({
          'imageUrl': imageUrl,
          'layoutDimensions': '${image.width}x${image.height}',
        }),
      );
      if (response.statusCode == 201) {
        //back to the gallery, it reloads and shows the new strip
        if (mounted) Navigator.pop(context, true);
      } else {
        setState(() {
          _errorMessage = jsonDecode(response.body)['error'] ?? 'Failed to save strip.';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Network error. Please check your connection.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Photobooth Studio')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const Text('Pick up to 3 photos for your strip.'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isSaving ? null : _pickPhotos,
                    icon: const Icon(Icons.photo_library),
                    label: Text('Photos (${_photos.length}/3)'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveStrip,
                    child: _isSaving
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Save Strip'),
                  ),
                ),
              ],
            ),
            if (_errorMessage.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(_errorMessage, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 16),
            //the strip itself: 3 slots stacked on white
            RepaintBoundary(
              key: _stripKey,
              child: Container(
                width: 200,
                height: 600,
                color: Colors.white,
                padding: const EdgeInsets.all(10),
                child: Column(
                  children: [
                    for (int i = 0; i < 3; i++)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: i < _photos.length
                              ? Image.file(File(_photos[i].path), width: double.infinity, fit: BoxFit.cover)
                              : Container(color: Colors.grey[200]),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
