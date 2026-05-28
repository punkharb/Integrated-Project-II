import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Chat-surface color palette.
///
/// Figma uses a distinct palette for Chat Detail / Chats List that is
/// deliberately darker and more neutral than the core feed/posts palette.
/// Keep these tokens scoped to chat widgets only — do not bleed into shared
/// widgets.
class ChatColors {
  ChatColors._();

  // Bubbles
  static const Color outgoingBubble = Color(0xFF032416);
  static const Color outgoingText = Color(0xFFFFFFFF);
  static const Color incomingBubble = Color(0xFFE5E2D8);
  static const Color incomingText = Color(0xFF1C1C15);

  // Cards / input
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color cardBorder = Color(0xFFC1C8C2);
  static const Color inputBg = Color(0xFFF4EFE2);
  static const Color inputBorder = Color(0xFFC1C8C2);
  static const Color iconBg = Color(0xFFF1EEE3);

  // Text
  static const Color text = Color(0xFF1C1C15);
  static const Color muted = Color(0xFF727973);
  static const Color label = Color(0xFF424843);

  // Accents
  static const Color rating = Color(0xFF984627);
  static const Color sendButton = Color(0xFF032416);

  // Date separator
  static const Color dateSeparatorBg = Color(0xFFEBE8DD);
  static const Color dateSeparatorText = Color(0xFF727973);

  // Shadows (chat-specific)
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x0D032416), // rgba(3,36,22,0.05)
      offset: Offset(0, 4),
      blurRadius: 10,
    ),
  ];
}

/// Chat-surface typography. Uses Plus Jakarta Sans (Google Fonts).
class ChatTypography {
  ChatTypography._();

  // Bubble body
  static TextStyle get bubbleBody => GoogleFonts.plusJakartaSans(
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w400,
    color: ChatColors.text,
  );

  static TextStyle get bubbleBodyOnDark => GoogleFonts.plusJakartaSans(
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w400,
    color: ChatColors.outgoingText,
  );

  // Header name
  static TextStyle get headerName => GoogleFonts.plusJakartaSans(
    fontSize: 14,
    height: 20 / 14,
    letterSpacing: 0.14,
    fontWeight: FontWeight.w600,
    color: ChatColors.text,
  );

  // Item card title
  static TextStyle get cardTitle => GoogleFonts.plusJakartaSans(
    fontSize: 14,
    height: 20 / 14,
    letterSpacing: 0.14,
    fontWeight: FontWeight.w600,
    color: ChatColors.text,
  );

  // Item card price
  static TextStyle get cardPrice => GoogleFonts.plusJakartaSans(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w700,
    color: ChatColors.label,
  );

  // Timestamp + small bold
  static TextStyle get timestamp => GoogleFonts.plusJakartaSans(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w700,
    color: ChatColors.muted,
  );

  // Date separator (UPPERCASE tracking)
  static TextStyle get dateSeparator => GoogleFonts.plusJakartaSans(
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 0.6,
    fontWeight: FontWeight.w700,
    color: ChatColors.dateSeparatorText,
  );

  // Input placeholder
  static TextStyle get inputPlaceholder => GoogleFonts.plusJakartaSans(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: ChatColors.muted,
  );

  // Rating accent (e.g. 4.9)
  static TextStyle get rating => GoogleFonts.plusJakartaSans(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w700,
    color: ChatColors.rating,
  );

  // Action button (e.g. "View")
  static TextStyle get cardAction => GoogleFonts.plusJakartaSans(
    fontSize: 14,
    height: 20 / 14,
    letterSpacing: 0.14,
    fontWeight: FontWeight.w600,
    color: ChatColors.outgoingBubble,
  );
}
