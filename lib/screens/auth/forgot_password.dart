import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth.dart';
import '../../services/api.dart';
import '../../routes/routes.dart';
import 'dart:convert';

class ForgotPassword extends StatefulWidget {
  const ForgotPassword({Key? key}) : super(key: key);

  @override
  State<ForgotPassword> createState() => _ForgotPasswordState();
}

class _ForgotPasswordState extends State<ForgotPassword> with TickerProviderStateMixin {
  final _userController = TextEditingController();
  final _answerControllers = <TextEditingController>[];
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  late AnimationController _fadeController;
  late AnimationController _slideController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  int _currentStep = 1;
  bool _isLoading = false;
  bool _showNewPassword = true;
  bool _showConfirmPassword = true;
  List<Map<String, dynamic>> _securityQuestions = [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeIn),
    );
    _slideAnimation = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.easeOut),
    );
    _fadeController.forward();
    _slideController.forward();
  }

  @override
  void dispose() {
    _userController.dispose();
    for (var controller in _answerControllers) {
      controller.dispose();
    }
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    _fadeController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  Future<void> _fetchSecurityQuestions() async {
    if (_userController.text.isEmpty) {
      _showError('Please enter your username');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await Api.get(
        '/Login/forgotPassword/securityQuestions/${_userController.text}',
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List;
        setState(() {
          _securityQuestions = List<Map<String, dynamic>>.from(data);
          _answerControllers.clear();
          for (int i = 0; i < _securityQuestions.length; i++) {
            _answerControllers.add(TextEditingController());
          }
          _currentStep = 2;
          _isLoading = false;
        });
        _showSuccess('Security questions loaded successfully');
      } else {
        _showError('No security questions found for this username');
        setState(() => _isLoading = false);
      }
    } catch (e) {
      _showError('Error fetching security questions: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _verifySecurityAnswers() async {
    if (_answerControllers.any((controller) => controller.text.isEmpty)) {
      _showError('Please answer all security questions');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final payload = {
        'userName': _userController.text,
        'securityAnswer1': _answerControllers[0].text,
        'securityAnswer2': _answerControllers[1].text,
      };

      final response = await Api.post(
        '/Login/forgotPassword/verifySecurityAnswers',
        payload,
      );

      if (response.statusCode == 200) {
        setState(() {
          _currentStep = 3;
          _isLoading = false;
        });
        _showSuccess('Security answers verified successfully');
      } else {
        _showError('Security answers are incorrect');
        setState(() => _isLoading = false);
      }
    } catch (e) {
      _showError('Error verifying answers: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _resetPassword() async {
    if (_newPasswordController.text.isEmpty || _confirmPasswordController.text.isEmpty) {
      _showError('Please fill all password fields');
      return;
    }

    if (_newPasswordController.text != _confirmPasswordController.text) {
      _showError('Passwords do not match');
      return;
    }

    if (_newPasswordController.text.length < 8) {
      _showError('Password must be at least 8 characters long');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final payload = {
        'userName': _userController.text.toLowerCase(),
        'newPassword': _newPasswordController.text,
        'securityAnswersVerified': true,
      };

      final response = await Api.post(
        '/Login/forgotPassword/setNewPassword',
        payload,
      );

      if (response.statusCode == 200) {
        _showSuccess('Password reset successfully');
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) {
            Navigator.of(context).pushReplacementNamed(Routes.login);
          }
        });
      } else {
        _showError('Error resetting password');
        setState(() => _isLoading = false);
      }
    } catch (e) {
      _showError('Error: $e');
      setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: Consumer<Auth>(
        builder: (context, auth, _) {
          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  colorScheme.primary,
                  colorScheme.primary.withOpacity(0.6),
                  colorScheme.secondary.withOpacity(0.4),
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  top: -100,
                  right: -100,
                  child: Container(
                    width: 300,
                    height: 300,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.1),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -50,
                  left: -50,
                  child: Container(
                    width: 250,
                    height: 250,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.08),
                    ),
                  ),
                ),
                Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: SlideTransition(
                        position: _slideAnimation,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ScaleTransition(
                              scale: Tween<double>(begin: 0.8, end: 1.0).animate(
                                CurvedAnimation(parent: _fadeController, curve: Curves.elasticOut),
                              ),
                              child: Container(
                                width: 100,
                                height: 100,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      colorScheme.surface,
                                      colorScheme.surface.withOpacity(0.9),
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.3),
                                      blurRadius: 20,
                                      offset: const Offset(0, 10),
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  Icons.lock_reset,
                                  size: 60,
                                  color: colorScheme.primary,
                                ),
                              ),
                            ),
                            const SizedBox(height: 32),
                            Text(
                              'Reset Password',
                              style: textTheme.headlineLarge?.copyWith(
                                color: colorScheme.surface,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _getStepSubtitle(),
                              style: textTheme.bodyMedium?.copyWith(
                                color: colorScheme.surface.withOpacity(0.85),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 48),
                            _buildStepIndicator(colorScheme),
                            const SizedBox(height: 32),
                            _buildCurrentStep(colorScheme, textTheme),
                            const SizedBox(height: 24),
                            TextButton(
                              onPressed: () => Navigator.of(context).pushReplacementNamed(Routes.login),
                              child: Text(
                                'Back to Login',
                                style: TextStyle(
                                  color: colorScheme.surface,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _getStepSubtitle() {
    switch (_currentStep) {
      case 1:
        return 'Enter your username to get started';
      case 2:
        return 'Answer your security questions';
      case 3:
        return 'Set your new password';
      default:
        return '';
    }
  }

  Widget _buildStepIndicator(ColorScheme colorScheme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildStepCircle(1, colorScheme),
        Container(
          width: 40,
          height: 2,
          color: _currentStep >= 2 ? colorScheme.surface : colorScheme.surface.withOpacity(0.3),
        ),
        _buildStepCircle(2, colorScheme),
        Container(
          width: 40,
          height: 2,
          color: _currentStep >= 3 ? colorScheme.surface : colorScheme.surface.withOpacity(0.3),
        ),
        _buildStepCircle(3, colorScheme),
      ],
    );
  }

  Widget _buildStepCircle(int step, ColorScheme colorScheme) {
    final isActive = _currentStep >= step;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isActive ? colorScheme.surface : colorScheme.surface.withOpacity(0.3),
      ),
      child: Center(
        child: Text(
          step.toString(),
          style: TextStyle(
            color: isActive ? colorScheme.primary : colorScheme.primary.withOpacity(0.5),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentStep(ColorScheme colorScheme, TextTheme textTheme) {
    switch (_currentStep) {
      case 1:
        return _buildStep1(colorScheme, textTheme);
      case 2:
        return _buildStep2(colorScheme, textTheme);
      case 3:
        return _buildStep3(colorScheme, textTheme);
      default:
        return const SizedBox();
    }
  }

  Widget _buildStep1(ColorScheme colorScheme, TextTheme textTheme) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                colorScheme.surface,
                colorScheme.surface.withOpacity(0.98),
              ],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              children: [
                _buildModernTextField(
                  controller: _userController,
                  label: 'Username',
                  hint: 'Enter your username',
                  icon: Icons.person_outline,
                  colorScheme: colorScheme,
                ),
                const SizedBox(height: 28),
                _buildModernButton(
                  onPressed: _isLoading ? null : _fetchSecurityQuestions,
                  isLoading: _isLoading,
                  label: 'Continue',
                  colorScheme: colorScheme,
                  textTheme: textTheme,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStep2(ColorScheme colorScheme, TextTheme textTheme) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                colorScheme.surface,
                colorScheme.surface.withOpacity(0.98),
              ],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              children: [
                ..._securityQuestions.asMap().entries.map((entry) {
                  int index = entry.key;
                  Map<String, dynamic> question = entry.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: _buildModernTextField(
                      controller: _answerControllers[index],
                      label: 'Question ${index + 1}',
                      hint: question['question'] ?? 'Answer',
                      icon: Icons.help_outline,
                      colorScheme: colorScheme,
                    ),
                  );
                }).toList(),
                const SizedBox(height: 28),
                _buildModernButton(
                  onPressed: _isLoading ? null : _verifySecurityAnswers,
                  isLoading: _isLoading,
                  label: 'Verify Answers',
                  colorScheme: colorScheme,
                  textTheme: textTheme,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStep3(ColorScheme colorScheme, TextTheme textTheme) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                colorScheme.surface,
                colorScheme.surface.withOpacity(0.98),
              ],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              children: [
                _buildPasswordField(
                  controller: _newPasswordController,
                  label: 'New Password',
                  hint: 'Enter new password',
                  showPassword: _showNewPassword,
                  onToggle: () => setState(() => _showNewPassword = !_showNewPassword),
                  colorScheme: colorScheme,
                ),
                const SizedBox(height: 20),
                _buildPasswordField(
                  controller: _confirmPasswordController,
                  label: 'Confirm Password',
                  hint: 'Confirm new password',
                  showPassword: _showConfirmPassword,
                  onToggle: () => setState(() => _showConfirmPassword = !_showConfirmPassword),
                  colorScheme: colorScheme,
                ),
                const SizedBox(height: 28),
                _buildModernButton(
                  onPressed: _isLoading ? null : _resetPassword,
                  isLoading: _isLoading,
                  label: 'Reset Password',
                  colorScheme: colorScheme,
                  textTheme: textTheme,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModernTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required ColorScheme colorScheme,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
              letterSpacing: 0.3,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: colorScheme.primary.withOpacity(0.08),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: TextFormField(
            controller: controller,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(
                color: colorScheme.outline.withOpacity(0.6),
                fontWeight: FontWeight.w400,
              ),
              prefixIcon: Padding(
                padding: const EdgeInsets.only(left: 16, right: 12),
                child: Icon(icon, color: colorScheme.primary, size: 22),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: colorScheme.outline.withOpacity(0.2),
                  width: 1.5,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: colorScheme.primary, width: 2),
              ),
              filled: true,
              fillColor: colorScheme.surface,
              contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
            ),
            style: TextStyle(color: colorScheme.onSurface, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required bool showPassword,
    required VoidCallback onToggle,
    required ColorScheme colorScheme,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
              letterSpacing: 0.3,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: colorScheme.primary.withOpacity(0.08),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: TextFormField(
            controller: controller,
            obscureText: showPassword,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(
                color: colorScheme.outline.withOpacity(0.6),
                fontWeight: FontWeight.w400,
              ),
              prefixIcon: Padding(
                padding: const EdgeInsets.only(left: 16, right: 12),
                child: Icon(Icons.lock_outline, color: colorScheme.primary, size: 22),
              ),
              suffixIcon: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: IconButton(
                  icon: Icon(
                    showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    color: colorScheme.primary,
                    size: 22,
                  ),
                  onPressed: onToggle,
                ),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: colorScheme.outline.withOpacity(0.2),
                  width: 1.5,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: colorScheme.primary, width: 2),
              ),
              filled: true,
              fillColor: colorScheme.surface,
              contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
            ),
            style: TextStyle(color: colorScheme.onSurface, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }

  Widget _buildModernButton({
    required VoidCallback? onPressed,
    required bool isLoading,
    required String label,
    required ColorScheme colorScheme,
    required TextTheme textTheme,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: double.infinity,
            height: 56,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: onPressed == null
                    ? [
                        colorScheme.primary.withOpacity(0.5),
                        colorScheme.primary.withOpacity(0.4),
                      ]
                    : [
                        colorScheme.primary,
                        colorScheme.primary.withOpacity(0.85),
                      ],
              ),
            ),
            child: Center(
              child: isLoading
                  ? SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(colorScheme.onPrimary),
                        strokeWidth: 2.5,
                      ),
                    )
                  : Text(
                      label,
                      style: textTheme.labelLarge?.copyWith(
                        color: colorScheme.onPrimary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        fontSize: 16,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
