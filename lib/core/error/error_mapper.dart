import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

const _generic = 'Something went wrong. Please try again.';
const _offline = 'No internet connection. Check your network and try again.';

/// Backend exception codes (raised by the SQL functions) -> user messages.
const Map<String, String> _codeMessages = {
  'ACCOUNT_NOT_ACTIVE': 'Your account is not active yet.',
  'LOCATION_REQUIRED': 'Location is required. Turn on GPS and try again.',
  'ALREADY_CHECKED_IN': 'You already checked in today.',
  'NO_CHECK_IN': 'You need to check in before you check out.',
  'ALREADY_CHECKED_OUT': 'You already checked out today.',
  'FORBIDDEN': 'You are not allowed to do this.',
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
  if (error is AuthRetryableFetchException || error is SocketException) {
    return _offline;
  }
  if (error is AuthException) return _mapAuth(error);
  if (error is PostgrestException) return _mapPostgrest(error);
  return _generic;
}

String _mapAuth(AuthException e) {
  final msg = e.message.toLowerCase();

  if (msg.contains('invalid login credentials')) {
    return 'Invalid email or password.';
  }
  if (msg.contains('email not confirmed')) {
    return 'Please confirm your email first.';
  }
  if (msg.contains('already registered')) {
    return 'This email is already registered.';
  }
  if (msg.contains('rate limit') || e.statusCode == '429') {
    return 'Too many attempts. Try again in a few minutes.';
  }
  if (msg.contains('password') && msg.contains('characters')) {
    return 'Password is too short.';
  }
  if (msg.contains('different from the old password')) {
    return 'Choose a password different from your current one.';
  }
  if (msg.contains('reauthentication') || msg.contains('recent login')) {
    return 'Please log out and log in again, then retry.';
  }
  return _generic;
}

String _mapPostgrest(PostgrestException e) {
  final text = '${e.message} ${e.details ?? ''}';
  for (final entry in _codeMessages.entries) {
    if (text.contains(entry.key)) return entry.value;
  }
  if (e.code == '42501') return 'You are not allowed to do this.';
  if (e.code == '23505') return 'This value is already used by someone else.';
  return _generic;
}
