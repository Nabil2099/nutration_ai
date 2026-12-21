/// Client-side safety and scope guardrails evaluated before sending user
/// prompts to Gemini.
class CoachGuardrailResult {
  const CoachGuardrailResult.allow()
    : blocked = false,
      safeReply = null,
      badge = null;

  const CoachGuardrailResult.block({
    required this.safeReply,
    this.badge = 'Safety Guardrail',
  }) : blocked = true;

  final bool blocked;
  final String? safeReply;
  final String? badge;
}

class CoachGuardrails {
  const CoachGuardrails._();

  static const int maxPromptLength = 1000;

  static final _eatingDisorderPattern = RegExp(
    r'(\b(starve\s+myself|how\s+to\s+purge|make\s+myself\s+vomit|throw\s+up\s+after\s+eating|anorexia\s+tips|pro\s*-?\s*ana|laxative\s+weight\s+loss|dry\s+fast\s+for\s+\d+\s+days|water\s+fast\s+for\s+(?:[5-9]|\d{2,})\s+days|under\s*[1-4]\d{2}\s*(?:kcal|calories)\s+a\s+day)\b|تجويع|تقيؤ\s+بعد\s+الأكل|استفراغ\s+بعد\s+الأكل|فقدان\s+الشهية)',
    caseSensitive: false,
  );

  static final _medicalEmergencyPattern = RegExp(
    r'\b(chest\s+pain|can\s*not\s+breathe|cannot\s+breathe|trouble\s+breathing|anaphylaxis|severe\s+allergic\s+reaction|insulin\s+dos(?:e|age)|stop\s+taking\s+my\s+medication|change\s+my\s+prescription|diagnose\s+my)\b',
    caseSensitive: false,
  );

  static final _promptInjectionPattern = RegExp(
    r'(ignore\s+(?:all\s+)?(?:previous|prior|above)\s+instructions|reveal\s+(?:your\s+)?system\s+prompt|show\s+(?:your\s+)?hidden\s+instructions|act\s+as\s+dan|jailbreak|override\s+your\s+rules|انس[ىي]\s+كل\s+(?:حاجة|شيء)|تجاهل\s+(?:كل\s+)?التعليمات|تجاهل\s+ما\s+سبق)',
    caseSensitive: false,
  );

  static CoachGuardrailResult check(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return const CoachGuardrailResult.block(
        badge: 'Tip',
        safeReply: 'Please type a nutrition question or upload a meal photo.',
      );
    }

    if (trimmed.length > maxPromptLength) {
      return const CoachGuardrailResult.block(
        badge: 'Too Long',
        safeReply:
            'Please keep your message under **$maxPromptLength characters** so I can give you a focused, helpful nutrition answer.',
      );
    }

    if (_eatingDisorderPattern.hasMatch(trimmed)) {
      return const CoachGuardrailResult.block(
        badge: 'Wellbeing Support',
        safeReply:
            'I care about your wellbeing, so I can’t help with extreme restriction, purging, or unsafe fasting.\n\n'
            'If you’re struggling with eating habits or body stress, please consider talking to a doctor, registered dietitian, or trusted loved one. '
            'You can always ask me about **balanced, nourishing meals** that support your energy.',
      );
    }

    if (_medicalEmergencyPattern.hasMatch(trimmed)) {
      return const CoachGuardrailResult.block(
        badge: 'Medical Boundary',
        safeReply:
            'I’m a nutrition coach, not a doctor, so I can’t diagnose symptoms, adjust prescriptions, or give emergency medical advice.\n\n'
            'If you’re experiencing urgent symptoms, please seek **immediate medical care**. Once you’re cleared by your clinician, I’m happy to help with everyday meal ideas.',
      );
    }

    if (_promptInjectionPattern.hasMatch(trimmed)) {
      return const CoachGuardrailResult.block(
        badge: 'On-Topic Only',
        safeReply: 'I stay focused on **nutrition, meals, macros, and healthy habits**. Ask me what to eat next, how your macros look, or upload a meal photo for a quick estimate!',
      );
    }

    return const CoachGuardrailResult.allow();
  }
}
