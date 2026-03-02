import 'package:flutter/material.dart';

class TeamIdentity {
  const TeamIdentity({
    required this.name,
    required this.logoUrl,
    this.palette = const [Color(0xFF0F1A2B), Color(0xFF22365A)],
  });

  final String name;
  final String logoUrl;
  final List<Color> palette;
}
