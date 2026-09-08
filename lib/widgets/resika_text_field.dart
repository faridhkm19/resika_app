import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Komponen input teks kustom dengan efek transisi border dan fokus interaktif
class ResikaTextField extends StatefulWidget {
  const ResikaTextField({
    super.key,
    this.label = '',
    required this.hintText,
    required this.controller,
    this.keyboardType,
    this.obscureText = false,
    this.readOnly = false,
    this.onTap,
    this.onChanged,
    this.maxLines = 1,
    this.inputFormatters,
    this.suffix,
  });

  final String  label;
  final String  hintText;
  final TextEditingController controller;
  final TextInputType?  keyboardType;
  final bool    obscureText;
  final bool    readOnly;
  final VoidCallback?  onTap;
  final ValueChanged<String>? onChanged;
  final int     maxLines;
  final List<TextInputFormatter>? inputFormatters;
  final Widget? suffix;

  @override
  State<ResikaTextField> createState() => _ResikaTextFieldState();
}

class _ResikaTextFieldState extends State<ResikaTextField> {
  late final FocusNode _focusNode;

  // Menentukan status aktif komponen berdasarkan kepemilikan fokus dan isi teks
  bool get _isActive =>
      _focusNode.hasFocus || widget.controller.text.isNotEmpty;

  static const Color _accentColor = Color(0xFF5DA1D2);
  static const Color _labelColor  = Color(0xFF1A1A1A);
  static const Color _hintColor   = Color(0xFFAAAAAA);

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();

    _focusNode.addListener(_onFocusChange);
    widget.controller.addListener(_onTextChange);
  }

  void _onFocusChange() => setState(() {});
  void _onTextChange()  => setState(() {});

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    widget.controller.removeListener(_onTextChange);
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color borderColor =
        _isActive ? _accentColor : Colors.grey.shade300;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label.isNotEmpty) ...[
          Text(
            widget.label,
            style: const TextStyle(
              fontSize  : 13,
              fontWeight: FontWeight.w600,
              color     : _labelColor,
            ),
          ),
          const SizedBox(height: 6),
        ],

        // Kontainer isian input teks utama
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: borderColor,
              width: _isActive ? 1.8 : 1.2,
            ),
            color: Colors.white,
          ),
          child: TextField(
            controller: widget.controller,
            focusNode: _focusNode,
            keyboardType: widget.keyboardType,
            obscureText: widget.obscureText,
            readOnly: widget.readOnly,
            onTap: widget.onTap,
            minLines: 1,
            maxLines: widget.obscureText ? 1 : widget.maxLines,
            style: TextStyle(
              fontSize: 14,
              color: widget.readOnly ? const Color(0xFF555555) : _labelColor,
            ),
            inputFormatters: widget.inputFormatters,
            onChanged      : widget.onChanged,
            decoration: InputDecoration(
              hintText : widget.hintText,
              hintStyle: const TextStyle(fontSize: 14, color: _hintColor),
              suffix   : widget.suffix,
              // Menghapus dekorasi default bawaan TextField
              border        : InputBorder.none,
              enabledBorder : InputBorder.none,
              focusedBorder : InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            ),
          ),
        ),
      ],
    );
  }
}
