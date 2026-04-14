import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../services/api.dart';

class Auth extends ChangeNotifier {
  bool _isLoggedIn = false;
  String _user = '';
  String _token = '';
  int _userId = 0;
  String? _error;
  bool _isLoading = false;

  bool get isLoggedIn => _isLoggedIn;
  String get user => _user;
  String get token => _token;
  int get userId => _userId;
  String? get error => _error;
  bool get isLoading => _isLoading;

  Auth() {
    _checkLogin();
  }

  Future<void> _checkLogin() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('authToken');
      final user = prefs.getString('user');
      final userId = prefs.getInt('userId');

      if (token != null && token.isNotEmpty && user != null && user.isNotEmpty) {
        _isLoggedIn = true;
        _user = user;
        _token = token;
        _userId = userId ?? 0;
        print('Session restored: user=$user, userId=$_userId, token=${token.substring(0, 20)}...');
      } else {
        _isLoggedIn = false;
        _user = '';
        _token = '';
        _userId = 0;
        print('No valid session found');
      }
      notifyListeners();
    } catch (e) {
      print('Error checking login: $e');
      _isLoggedIn = false;
      notifyListeners();
    }
  }

  Future<bool> login(String user, String pass) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      if (user.isEmpty || pass.isEmpty) {
        _error = 'Username and password required';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final response = await Api.post(
        '/Login/login',
        {
          'userName': user,
          'password': pass,
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        if (data['token'] != null) {
          final prefs = await SharedPreferences.getInstance();
          
          // Save all auth data
          await prefs.setString('authToken', data['token']);
          await prefs.setString('user', user);
          await prefs.setBool('isLoggedIn', true);
          if (data['userId'] != null) {
            await prefs.setInt('userId', data['userId']);
            _userId = data['userId'];
          }
          
          // Update state
          _user = user;
          _token = data['token'];
          _isLoggedIn = true;
          _error = null;
          _isLoading = false;
          
          print('Login successful: user=$user, userId=$_userId, token=${data['token'].substring(0, 20)}...');
          notifyListeners();
          return true;
        }
      } else if (response.statusCode == 401) {
        _error = 'Invalid username or password';
      } else {
        _error = 'Login failed: ${response.statusCode}';
      }

      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Error: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    try {
      _isLoading = true;
      notifyListeners();

      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('authToken');
      await prefs.remove('user');
      await prefs.remove('isLoggedIn');
      await prefs.remove('userId');

      _isLoggedIn = false;
      _user = '';
      _token = '';
      _userId = 0;
      _error = null;
      _isLoading = false;
      
      print('Logout successful');
      notifyListeners();
    } catch (e) {
      print('Error logout: $e');
      _isLoading = false;
      notifyListeners();
    }
  }
}
