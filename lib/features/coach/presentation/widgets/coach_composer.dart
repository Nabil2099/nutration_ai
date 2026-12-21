import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class CoachComposer extends StatelessWidget {
  const CoachComposer({
    super.key,
    required this.controller,
    required this.sending,
    required this.onSend,
    this.onAttachPhoto,
  });

  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;
  final VoidCallback? onAttachPhoto;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(6, 5, 6, 5),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(26),
      border: Border.all(color: AppColors.border),
      boxShadow: const [
        BoxShadow(
          color: Color(0x160A5438),
          blurRadius: 18,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 1),
          child: onAttachPhoto != null
              ? IconButton(
                  onPressed: sending ? null : onAttachPhoto,
                  tooltip: 'Attach meal photo',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 21,
                    color: AppColors.primary,
                  ),
                )
              : const Padding(
                  padding: EdgeInsets.all(10),
                  child: Icon(
                    Icons.auto_awesome_outlined,
                    size: 20,
                    color: AppColors.primary,
                  ),
                ),
        ),
        Expanded(
          child: TextField(
            controller: controller,
            enabled: !sending,
            minLines: 1,
            maxLines: 5,
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => onSend(),
            maxLength: 1000,
            buildCounter: (
              _, {
              required currentLength,
              required isFocused,
              maxLength,
            }) => null,
            decoration: const InputDecoration(
              hintText: 'Ask about meals, macros, or tips…',
              hintStyle: TextStyle(
                fontSize: 13.5,
                color: AppColors.textSecondary,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              filled: false,
              isDense: true,
              contentPadding: EdgeInsets.symmetric(vertical: 11),
            ),
          ),
        ),
        const SizedBox(width: 4),
        Padding(
          padding: const EdgeInsets.only(bottom: 1),
          child: IconButton.filled(
            onPressed: sending ? null : onSend,
            tooltip: 'Send message',
            style: IconButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size(42, 42),
            ),
            icon: sending
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.arrow_upward_rounded, size: 20),
          ),
        ),
      ],
    ),
  );
}
