import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _generic = 'Something went wrong. Please try again.';
const _offline = 'No internet connection. Check your network and try again.';
const _timeout = 'The request took too long. Please try again.';
const _sessionExpired = 'Your session expired. Please log in again.';
const _forbidden = 'You are not allowed to do this.';

const Map<String, String> _codeMessages = {
  'ACCOUNT_NOT_ACTIVE': 'Your account is not active yet.',
  'LOCATION_REQUIRED': 'Location is required. Turn on GPS and try again.',
  'MOCK_LOCATION':
      'A fake location was detected. Turn off any mock location app and try again.',
  'DEVICE_REQUIRED': 'Please update the app to check in.',
  'DEVICE_MISMATCH':
      'This account is linked to another phone. Ask HR to reset your device.',
  'DEVICE_IN_USE': 'This phone is already linked to another employee.',
  'ALREADY_CHECKED_IN': 'You already checked in today.',
  'NO_CHECK_IN': 'You need to check in before you check out.',
  'ALREADY_CHECKED_OUT': 'You already checked out today.',
  'FORBIDDEN': _forbidden,
  'REASON_REQUIRED': 'A reason is required.',
  'CHECK_IN_REQUIRED': 'A check-in time is required.',
  'NOT_FOUND': 'Record not found.',
  'DATE_MISMATCH': 'The time does not match the attendance day.',
  'INVALID_DATES': 'Please check the dates.',
  'SPANS_TWO_YEARS':
      'A leave request cannot span two years. Split it into two requests.',
  'COMMENT_REQUIRED': 'Please write a comment.',
  'NO_WORKING_DAYS': 'The selected dates have no working days.',
  'INSUFFICIENT_BALANCE': 'Your leave balance is not enough.',
  'OVERLAPPING_REQUEST': 'You already have a leave request on these dates.',
  'INVALID_DECISION': 'Invalid decision.',
  'NOTE_REQUIRED': 'A note is required when rejecting.',
  'CANNOT_DECIDE_OWN_REQUEST': 'You cannot decide on your own request.',
  'NOT_PENDING': 'This request was already handled.',
  'CANNOT_CANCEL': 'This request can no longer be cancelled.',
  'INVALID_RATING': 'Rating must be a number from 1 to 10.',
};

/// Turns any error (Auth, RPC codes, network) into a short, friendly message.
String mapError(Object error) {
  final message = _map(error);
  // In debug, unmapped errors are printed so they can be added above.
  if (message == _generic && kDebugMode) debugPrint('Unmapped error: $error');
  return message;
}

String _map(Object error) {
  // Must come before AuthException (it is a subclass of it).
  if (error is AuthRetryableFetchException) return _offline;
  if (error is AuthException) return _mapAuth(error);
  if (error is PostgrestException) return _mapPostgrest(error);
  if (error is TimeoutException) return _timeout;
  if (_isNetworkError(error)) return _offline;
  return _generic;
}

bool _isNetworkError(Object error) {
  if (error is SocketException) return true;
  // Some network failures arrive wrapped (e.g. http's ClientException),
  // and importing that package just for the type is not worth it.
  final text = error.toString();
  return text.contains('SocketException') ||
      text.contains('ClientException') ||
      text.contains('Failed host lookup') ||
      text.contains('Network is unreachable');
}

String _mapAuth(AuthException e) {
  final code = e.code ?? '';
  final msg = e.message.toLowerCase();

  if (code == 'invalid_credentials' ||
      msg.contains('invalid login credentials')) {
    return 'Invalid email or password.';
  }
  if (code == 'email_not_confirmed' || msg.contains('email not confirmed')) {
    return 'Please confirm your email first.';
  }
  if (code == 'user_already_exists' ||
      code == 'email_exists' ||
      msg.contains('already registered')) {
    return 'This email is already registered.';
  }
  if (code == 'over_request_rate_limit' ||
      code == 'over_email_send_rate_limit' ||
      e.statusCode == '429' ||
      msg.contains('rate limit')) {
    return 'Too many attempts. Try again in a few minutes.';
  }
  if (code == 'weak_password' ||
      (msg.contains('password') && msg.contains('characters'))) {
    return 'Password is too short.';
  }
  if (code == 'same_password' ||
      msg.contains('different from the old password')) {
    return 'Choose a password different from your current one.';
  }
  if (code == 'reauthentication_needed' ||
      msg.contains('reauthentication') ||
      msg.contains('recent login')) {
    return 'Please log out and log in again, then retry.';
  }
  if (code == 'session_expired' ||
      code == 'session_not_found' ||
      code == 'refresh_token_not_found' ||
      msg.contains('jwt expired')) {
    return _sessionExpired;
  }
  return _generic;
}

String _mapPostgrest(PostgrestException e) {
  final text = '${e.message} ${e.details ?? ''}';
  for (final entry in _codeMessages.entries) {
    if (text.contains(entry.key)) return entry.value;
  }
  switch (e.code) {
    case '42501':
      return _forbidden;
    case '23505':
      return 'This value is already used by someone else.';
    case '23503':
      return 'This item is linked to other data, so the action cannot be done.';
    case 'PGRST301':
      return _sessionExpired;
    case 'PGRST116':
      return 'Record not found.';
    case '57014':
      return _timeout;
  }
  if (text.contains('JWT expired')) return _sessionExpired;
  return _generic;
}
