import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../data/booking_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/bus_loading_overlay.dart';

/// Passwordless student login: First Name + Last Name + ID Number.
///
/// The store calls `POST /students/login`, so an existing Student ID paired
/// with a different name shows the backend's error instead of signing in
/// locally. On success the session is persisted by [BookingStore].
class StudentLoginScreen extends StatefulWidget {
  final String? message;
  final String? initialFirstName;
  final String? initialLastName;
  final String? initialId;

  /// Legacy combined display name. Only used when first/last are not supplied.
  final String? initialName;

  /// When false the screen is being shown as the app's root route (startup
  /// gate) and must not pop itself on success; the gate rebuilds in place.
  final bool popOnSuccess;

  const StudentLoginScreen({
    super.key,
    this.message,
    this.initialFirstName,
    this.initialLastName,
    this.initialName,
    this.initialId,
    this.popOnSuccess = true,
  });

  @override
  State<StudentLoginScreen> createState() => _StudentLoginScreenState();
}

class _StudentLoginScreenState extends State<StudentLoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _idController = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    var first = widget.initialFirstName ?? '';
    var last = widget.initialLastName ?? '';
    if (first.isEmpty && last.isEmpty && widget.initialName != null) {
      final parts = BookingStore.splitStudentName(widget.initialName!);
      first = parts[0];
      last = parts[1];
    }
    _firstNameController.text = first;
    _lastNameController.text = last;
    _idController.text = widget.initialId ?? '';
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _idController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (_formKey.currentState?.validate() != true) {
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    final store = Provider.of<BookingStore>(context, listen: false);
    final error = await runWithBusLoading<String?>(
      context,
      action: () => store.signIn(
        _firstNameController.text,
        _lastNameController.text,
        _idController.text,
      ),
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _submitting = false;
      _error = error;
    });
    if (error == null) {
      if (widget.popOnSuccess) {
        Navigator.pop(context, true);
      }
    }
  }

  String? _validateFirstName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your First Name.';
    }
    return null;
  }

  String? _validateLastName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your Last Name.';
    }
    return null;
  }

  /// Strict student ID format: two digits, a dash, and five digits
  /// (e.g. 24-68943) after trimming outer whitespace.
  String? _validateStudentId(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your ID Number.';
    }
    if (!BookingStore.isValidStudentId(value)) {
      return 'Invalid ID number';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Student Log In')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Log in with your First Name, Last Name, and ID Number to book a trip.',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.text,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 8),
            if (widget.message != null && widget.message!.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.bg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  widget.message!,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    key: const Key('student_login_first_name'),
                    controller: _firstNameController,
                    decoration: const InputDecoration(
                      labelText: 'First Name',
                      border: OutlineInputBorder(),
                    ),
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.givenName],
                    textInputAction: TextInputAction.next,
                    validator: _validateFirstName,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const Key('student_login_last_name'),
                    controller: _lastNameController,
                    decoration: const InputDecoration(
                      labelText: 'Last Name',
                      border: OutlineInputBorder(),
                    ),
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.familyName],
                    textInputAction: TextInputAction.next,
                    validator: _validateLastName,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const Key('student_login_id'),
                    controller: _idController,
                    decoration: const InputDecoration(
                      labelText: 'ID Number',
                      border: OutlineInputBorder(),
                    ),
                    textCapitalization: TextCapitalization.characters,
                    autocorrect: false,
                    textInputAction: TextInputAction.done,
                    inputFormatters: [_StudentIdInputFormatter()],
                    validator: _validateStudentId,
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 8),
                  if (_error != null)
                    Text(
                      _error!,
                      style: const TextStyle(
                        color: AppColors.bad,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _submitting ? null : _submit,
                      child: _submitting
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Log In'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Center(
              child: Text(
                'Your booking will be tied to this Name and ID Number.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Inserts the student ID dash as soon as the first two digits are typed.
///
/// Malformed input (letters, extra dashes, etc.) is deliberately left in the
/// field so [StudentLoginScreen]'s validator can show "Invalid ID number"
/// instead of silently repairing the value.
class _StudentIdInputFormatter extends TextInputFormatter {
  static final RegExp _nonDigit = RegExp(r'[^\d]');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;

    // Already formatted, malformed, or too short: leave it for validation.
    if (text.contains('-') || _nonDigit.hasMatch(text) || text.length < 2) {
      return newValue;
    }

    // Don't put back a dash the user just backspaced.
    if (oldValue.text == '$text-') {
      return newValue;
    }

    final formatted = '${text.substring(0, 2)}-${text.substring(2)}';
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
