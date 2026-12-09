import 'package:flutter/material.dart';

import 'common.dart';

enum FieldKind {
  text,
  integer,
  decimal,
  password,
  email,
  date,
  time,
  dropdown,
  switchBox,
}

class Opt {
  final dynamic value;
  final String label;

  const Opt(this.value, this.label);
}

class FieldSpec {
  final String key;
  final String label;
  final FieldKind kind;
  final dynamic initial;
  final bool required;
  final List<Opt> options;
  final int? min;
  final int? max;
  final int? minLength;
  final String? hint;
  final bool enabled;
  final bool endOfDay;
  final int maxLines;

  const FieldSpec(
    this.key,
    this.label, {
    this.kind = FieldKind.text,
    this.initial,
    this.required = true,
    this.options = const [],
    this.min,
    this.max,
    this.minLength,
    this.hint,
    this.enabled = true,
    this.endOfDay = false,
    this.maxLines = 1,
  });
}

/// Web: Dialog rộng ở giữa màn hình.
/// Mobile: BottomSheet như giao diện cũ.
Future<Map<String, dynamic>?> showFormSheet(
  BuildContext context, {
  required String title,
  required List<FieldSpec> fields,
  String submitText = 'Lưu',
  String? note,
  String? Function(Map<String, dynamic> values)? validate,
}) {
  final width = MediaQuery.sizeOf(context).width;

  final form = _FormSheet(
    title: title,
    fields: fields,
    submitText: submitText,
    note: note,
    validate: validate,
  );

  if (width >= 700) {
    return showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(24),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 680,
            maxHeight: MediaQuery.sizeOf(context).height * .9,
          ),
          child: form,
        ),
      ),
    );
  }

  return showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => form,
  );
}

class _FormSheet extends StatefulWidget {
  final String title;
  final List<FieldSpec> fields;
  final String submitText;
  final String? note;
  final String? Function(Map<String, dynamic> values)? validate;

  const _FormSheet({
    required this.title,
    required this.fields,
    required this.submitText,
    this.note,
    this.validate,
  });

  @override
  State<_FormSheet> createState() => _FormSheetState();
}

class _FormSheetState extends State<_FormSheet> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, dynamic> _values = {};
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, bool> _hidden = {};

  String? _error;

  bool _isTextual(FieldKind kind) {
    return kind == FieldKind.text ||
        kind == FieldKind.integer ||
        kind == FieldKind.decimal ||
        kind == FieldKind.password ||
        kind == FieldKind.email;
  }

  @override
  void initState() {
    super.initState();

    for (final field in widget.fields) {
      _values[field.key] = field.initial;

      if (_isTextual(field.kind)) {
        _controllers[field.key] = TextEditingController(
          text: field.initial?.toString() ?? '',
        );
      }

      if (field.kind == FieldKind.password) {
        _hidden[field.key] = true;
      }
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String _formatTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildTextField(FieldSpec field) {
    final isPassword = field.kind == FieldKind.password;

    TextInputType keyboardType = TextInputType.text;

    if (field.kind == FieldKind.email) {
      keyboardType = TextInputType.emailAddress;
    } else if (field.kind == FieldKind.integer) {
      keyboardType = TextInputType.number;
    } else if (field.kind == FieldKind.decimal) {
      keyboardType = const TextInputType.numberWithOptions(decimal: true);
    } else if (field.maxLines > 1) {
      keyboardType = TextInputType.multiline;
    }

    return TextFormField(
      controller: _controllers[field.key],
      enabled: field.enabled,
      maxLines: isPassword ? 1 : field.maxLines,
      obscureText: isPassword && (_hidden[field.key] ?? true),
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: field.required ? '${field.label} *' : field.label,
        hintText: field.hint,
        border: const OutlineInputBorder(),
        suffixIcon: isPassword
            ? IconButton(
                tooltip: 'Hiện/ẩn mật khẩu',
                icon: Icon(
                  (_hidden[field.key] ?? true)
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () {
                  setState(() {
                    _hidden[field.key] = !(_hidden[field.key] ?? true);
                  });
                },
              )
            : null,
      ),
      validator: (raw) {
        final value = (raw ?? '').trim();

        if (value.isEmpty) {
          return field.required ? 'Không được để trống' : null;
        }

        if (field.kind == FieldKind.email &&
            !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)) {
          return 'Email không hợp lệ';
        }

        if (field.minLength != null && value.length < field.minLength!) {
          return 'Tối thiểu ${field.minLength} ký tự';
        }

        if (field.kind == FieldKind.integer) {
          final number = int.tryParse(value);

          if (number == null) return 'Phải là số nguyên';
          if (field.min != null && number < field.min!) {
            return 'Giá trị tối thiểu ${field.min}';
          }
          if (field.max != null && number > field.max!) {
            return 'Giá trị tối đa ${field.max}';
          }
        }

        if (field.kind == FieldKind.decimal) {
          final number = double.tryParse(value.replaceAll(',', '.'));

          if (number == null || !number.isFinite) return 'Phải là số hữu hạn';
          if (field.min != null && number < field.min!) {
            return 'Giá trị tối thiểu ${field.min}';
          }
          if (field.max != null && number > field.max!) {
            return 'Giá trị tối đa ${field.max}';
          }
        }

        return null;
      },
    );
  }

  Widget _buildDateField(FieldSpec field) {
    return FormField<DateTime>(
      initialValue: _values[field.key] as DateTime?,
      validator: (value) {
        return field.required && value == null ? 'Vui lòng chọn ngày' : null;
      },
      builder: (state) {
        return InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: !field.enabled
              ? null
              : () async {
                  final now = DateTime.now();
                  final current = state.value;

                  final picked = await showDatePicker(
                    context: context,
                    initialDate: current ?? now,
                    firstDate: DateTime(1950),
                    lastDate: DateTime(2100),
                  );

                  if (picked == null || !mounted) return;

                  final value = field.endOfDay
                      ? DateTime(
                          picked.year,
                          picked.month,
                          picked.day,
                          23,
                          59,
                          59,
                        )
                      : DateTime(picked.year, picked.month, picked.day);

                  _values[field.key] = value;
                  state.didChange(value);

                  setState(() => _error = null);
                },
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: field.required ? '${field.label} *' : field.label,
              border: const OutlineInputBorder(),
              errorText: state.errorText,
              suffixIcon: const Icon(Icons.calendar_today_outlined),
            ),
            child: Text(
              state.value == null ? 'Chọn ngày' : fmtDate(state.value!),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTimeField(FieldSpec field) {
    return FormField<String>(
      initialValue: _values[field.key] as String?,
      validator: (value) {
        return field.required && (value == null || value.isEmpty)
            ? 'Vui lòng chọn giờ'
            : null;
      },
      builder: (state) {
        return InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: !field.enabled
              ? null
              : () async {
                  var initial = const TimeOfDay(hour: 7, minute: 0);
                  final current = state.value;

                  if (current != null && current.length >= 5) {
                    initial = TimeOfDay(
                      hour: int.tryParse(current.substring(0, 2)) ?? 7,
                      minute: int.tryParse(current.substring(3, 5)) ?? 0,
                    );
                  }

                  final picked = await showTimePicker(
                    context: context,
                    initialTime: initial,
                  );

                  if (picked == null || !mounted) return;

                  final value = _formatTime(picked);
                  _values[field.key] = value;
                  state.didChange(value);

                  setState(() => _error = null);
                },
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: field.required ? '${field.label} *' : field.label,
              border: const OutlineInputBorder(),
              errorText: state.errorText,
              suffixIcon: const Icon(Icons.access_time),
            ),
            child: Text(
              state.value == null || state.value!.isEmpty
                  ? 'Chọn giờ'
                  : state.value!,
            ),
          ),
        );
      },
    );
  }

  Widget _buildDropdown(FieldSpec field) {
    final validInitial = field.options.any(
      (option) => option.value == _values[field.key],
    );

    return DropdownButtonFormField<dynamic>(
      value: validInitial ? _values[field.key] : null,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: field.required ? '${field.label} *' : field.label,
        border: const OutlineInputBorder(),
      ),
      items: [
        for (final option in field.options)
          DropdownMenuItem<dynamic>(
            value: option.value,
            child: Text(
              option.label,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
      ],
      onChanged: field.enabled
          ? (value) {
              setState(() {
                _values[field.key] = value;
                _error = null;
              });
            }
          : null,
      validator: (value) {
        return field.required && value == null ? 'Vui lòng chọn' : null;
      },
    );
  }

  Widget _buildSwitch(FieldSpec field) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(field.label),
      value: _values[field.key] == true,
      onChanged: field.enabled
          ? (value) {
              setState(() {
                _values[field.key] = value;
                _error = null;
              });
            }
          : null,
    );
  }

  Widget _buildField(FieldSpec field) {
    switch (field.kind) {
      case FieldKind.text:
      case FieldKind.email:
      case FieldKind.password:
      case FieldKind.integer:
      case FieldKind.decimal:
        return _buildTextField(field);

      case FieldKind.date:
        return _buildDateField(field);

      case FieldKind.time:
        return _buildTimeField(field);

      case FieldKind.dropdown:
        return _buildDropdown(field);

      case FieldKind.switchBox:
        return _buildSwitch(field);
    }
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final output = <String, dynamic>{};

    for (final field in widget.fields) {
      switch (field.kind) {
        case FieldKind.text:
        case FieldKind.email:
        case FieldKind.password:
          output[field.key] = _controllers[field.key]!.text.trim();

        case FieldKind.integer:
          final value = _controllers[field.key]!.text.trim();
          output[field.key] = value.isEmpty ? null : int.parse(value);

        case FieldKind.decimal:
          final value = _controllers[field.key]!.text.trim();
          output[field.key] = value.isEmpty
              ? null
              : double.parse(value.replaceAll(',', '.'));

        case FieldKind.date:
        case FieldKind.time:
        case FieldKind.dropdown:
          output[field.key] = _values[field.key];

        case FieldKind.switchBox:
          output[field.key] = _values[field.key] == true;
      }
    }

    final validationError = widget.validate?.call(output);

    if (validationError != null) {
      setState(() => _error = validationError);
      return;
    }

    Navigator.of(context).pop(output);
  }

  @override
  Widget build(BuildContext context) {
    final isDialog = MediaQuery.sizeOf(context).width >= 700;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        isDialog ? 28 : 16,
        isDialog ? 24 : 8,
        isDialog ? 28 : 16,
        (isDialog ? 24 : 16) + (isDialog ? 0 : bottomInset),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (isDialog)
                  IconButton(
                    tooltip: 'Đóng',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
              ],
            ),
            if (widget.note != null) ...[
              const SizedBox(height: 6),
              Text(
                widget.note!,
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: 20),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final field in widget.fields) ...[
                      _buildField(field),
                      const SizedBox(height: 14),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 4),
                      Text(_error!, style: TextStyle(color: colors.error)),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Huỷ'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.check),
                    label: Text(widget.submitText),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
