import 'package:intl/intl.dart';

extension DateTimeExtension on DateTime {
  String toFormattedString() {
    return DateFormat('MMM dd, yyyy hh:mm a').format(this);
  }

  String toDateOnly() {
    return DateFormat('MMM dd, yyyy').format(this);
  }

  String toTimeOnly() {
    return DateFormat('hh:mm a').format(this);
  }
}

extension DoubleExtension on double {
  String toCurrency() {
    return '₹${toStringAsFixed(2)}';
  }

  String toPercentage() {
    return '${(this * 100).toStringAsFixed(2)}%';
  }
}

extension StringExtension on String {
  String capitalize() {
    if (isEmpty) return this;
    return this[0].toUpperCase() + substring(1).toLowerCase();
  }

  String toTitleCase() {
    return split(' ')
        .map((word) => word.capitalize())
        .join(' ');
  }
}
