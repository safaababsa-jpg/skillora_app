import 'package:flutter/material.dart';
import 'package:skillora_app/core/l10n/app_strings.dart';

typedef FieldValidator = String? Function(String?);

/// قواعد التحقق من الحقول (رسائل الخطأ تتبدل حسب اللغة)
class Validators {
  Validators._();

  static final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  // رقم جزائري: 05/06/07 + 8 أرقام، أو +213
  static final _phoneRe = RegExp(r'^(\+213|0)?[567]\d{8}$');

  static bool _isEmail(String v) => _emailRe.hasMatch(v.trim());
  static bool _isPhone(String v) =>
      _phoneRe.hasMatch(v.replaceAll(RegExp(r'[\s-]'), ''));

  static FieldValidator required(BuildContext c) => (v) =>
      (v == null || v.trim().isEmpty) ? c.tr('errRequired') : null;

  static FieldValidator email(BuildContext c) => (v) {
        if (v == null || v.trim().isEmpty) return c.tr('errRequired');
        return _isEmail(v) ? null : c.tr('errEmail');
      };

  static FieldValidator phone(BuildContext c) => (v) {
        if (v == null || v.trim().isEmpty) return c.tr('errRequired');
        return _isPhone(v) ? null : c.tr('errPhone');
      };

  static FieldValidator emailOrPhone(BuildContext c) => (v) {
        if (v == null || v.trim().isEmpty) return c.tr('errRequired');
        return (_isEmail(v) || _isPhone(v)) ? null : c.tr('errEmailOrPhone');
      };

  static FieldValidator password(BuildContext c) => (v) {
        if (v == null || v.isEmpty) return c.tr('errRequired');
        return v.length >= 8 ? null : c.tr('errPasswordShort');
      };

  static FieldValidator match(BuildContext c, TextEditingController other) =>
      (v) {
        if (v == null || v.isEmpty) return c.tr('errRequired');
        return v == other.text ? null : c.tr('errPasswordMatch');
      };
}