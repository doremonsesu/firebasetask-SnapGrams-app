import 'package:firebasetask/screens/home_page.dart';
import 'package:firebasetask/screens/register_page.dart';
import 'package:flutter/material.dart';
import 'auth_service.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    final bool isSmallScreen = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      body: Center(
        child: isSmallScreen
            ? const SingleChildScrollView(
                // Thêm SingleChildScrollView
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [_Logo(), _FormContent()],
                ),
              )
            : Container(
                padding: const EdgeInsets.all(32.0),
                constraints: const BoxConstraints(maxWidth: 800),
                child: const Row(
                  children: [
                    Expanded(child: _Logo()),
                    Expanded(child: Center(child: _FormContent())),
                  ],
                ),
              ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    final bool isSmallScreen = MediaQuery.of(context).size.width < 600;
    return Image.asset(
      'assets/image/my_logo.jpg',
      width: isSmallScreen ? 400 : 200,
    );
  }
}

class _FormContent extends StatefulWidget {
  const _FormContent();

  @override
  State<_FormContent> createState() => __FormContentState();
}

class __FormContentState extends State<_FormContent> {
  final AuthService _authService = AuthService();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  bool isEmailError = false;
  bool isPasswordError = false;
  bool _isPasswordVisible = false;
  bool _rememberMe = false;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 300),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildTextField(
                emailController, 'Email', Icons.email_outlined, isEmailError),
            _gap(),
            _buildPasswordField(passwordController, isPasswordError),
            _gap(),
            _buildRememberMeCheckbox(),
            _gap(),
            _buildSignInButton(context), // Truyền context vào đây
            _gap(),
            _buildRegisterRow(),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label,
      IconData icon, bool isError) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: 'Enter your $label',
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(),
        errorText: isError ? 'Invalid $label' : null,
      ),
      validator: (value) {
        if (value == null || value.isEmpty) return 'Please enter some text';
        if (label == 'Email' &&
            !RegExp(r"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$")
                .hasMatch(value)) {
          return 'Please enter a valid email';
        }
        return null;
      },
    );
  }

  Widget _buildPasswordField(TextEditingController controller, bool isError) {
    return TextFormField(
      controller: controller,
      obscureText: !_isPasswordVisible,
      decoration: InputDecoration(
        labelText: 'Password',
        hintText: 'Enter your password',
        prefixIcon: const Icon(Icons.lock_outline_rounded),
        border: const OutlineInputBorder(),
        suffixIcon: IconButton(
          icon: Icon(
              _isPasswordVisible ? Icons.visibility_off : Icons.visibility),
          onPressed: () =>
              setState(() => _isPasswordVisible = !_isPasswordVisible),
        ),
        errorText: isError ? 'Invalid password' : null,
      ),
      validator: (value) {
        if (value == null || value.isEmpty) return 'Please enter some text';
        if (value.length < 6) return 'Password must be at least 6 characters';
        return null;
      },
    );
  }

  Widget _buildRememberMeCheckbox() {
    return CheckboxListTile(
      value: _rememberMe,
      onChanged: (value) => setState(() => _rememberMe = value ?? false),
      title: const Text('Remember me'),
      controlAffinity: ListTileControlAffinity.leading,
      dense: true,
    );
  }

  Widget _buildSignInButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        child: const Text('Sign in',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        onPressed: () async {
          // Đặt lại lỗi trước khi kiểm tra
          setState(() {
            isEmailError = false;
            isPasswordError = false;
          });

          if (_formKey.currentState?.validate() ?? false) {
            // Xác thực đăng nhập
            var user = await _authService.signIn(
                emailController.text, passwordController.text);

            if (user == null) {
              // Đăng nhập thất bại
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Đăng nhập không thành công!')),
              );
            } else {
              // Đăng nhập thành công
              Navigator.pushReplacement(
                  context, MaterialPageRoute(builder: (context) => HomePage()));
            }
          }
        },
      ),
    );
  }

  Widget _buildRegisterRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text("Bạn chưa có tài khoản? "),
        TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => RegisterPage()),
          ),
          child: const Text("Đăng ký",
              style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }

  Widget _gap() => const SizedBox(height: 16);
}
