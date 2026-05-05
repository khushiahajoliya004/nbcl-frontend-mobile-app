class Validators {
  static String? validateEmail(String? value) {
    if (value?.isEmpty ?? true) {
      return 'Email is required';
    }
    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value!)) {
      return 'Enter a valid email';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    if (value?.isEmpty ?? true) {
      return 'Password is required';
    }
    if (value!.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  static String? validateRequired(String? value, String fieldName) {
    if (value?.isEmpty ?? true) {
      return '$fieldName is required';
    }
    return null;
  }

  static String? validatePhone(String? value) {
    if (value?.isEmpty ?? true) {
      return null;
    }
    if (!RegExp(r'^[0-9]{10,}$').hasMatch(value!)) {
      return 'Enter a valid phone number';
    }
    return null;
  }

  static String? validateQuantity(String? value) {
    if (value?.isEmpty ?? true) {
      return 'Quantity is required';
    }
    final quantity = int.tryParse(value!);
    if (quantity == null || quantity <= 0) {
      return 'Enter a valid quantity';
    }
    return null;
  }
}
