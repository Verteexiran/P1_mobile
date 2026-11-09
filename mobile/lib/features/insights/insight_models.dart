import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/design_system/tokens.dart';

/// Data model for the featured insight.
class InsightFeatured {
  final IconData iconData;
  final String persianHeading;
  final String explanation;
  final String metricValue;
  final String metricLabel;

  InsightFeatured({
    required this.iconData,
    required this.persianHeading,
    required this.explanation,
    required this.metricValue,
    required this.metricLabel,
  });
}

/// Data model for a secondary insight card.
class InsightCard {
  final IconData iconData;
  final String title;
  final String description;
  final String measurement;
  final String actionLabel;

  InsightCard({
    required this.iconData,
    required this.title,
    required this.description,
    required this.measurement,
    required this.actionLabel,
  });
}