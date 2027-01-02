import 'package:flutter/material.dart';

class AppCategoryColors {
  static const MaterialColor liquidity = Colors.amber;
  static const MaterialColor savings = Colors.blue;
  static const MaterialColor investment = Colors.purple;
  static const MaterialColor realEstate = Colors.indigo;

  static Color getColorForType(String type) {
    switch (type.toLowerCase()) {
      case 'liquidity':
      case 'cash':
        return liquidity;
      case 'savings':
        return savings;
      case 'investment':
      case 'investments':
        return investment;
      case 'real_estate':
      case 'realestate':
        return realEstate;
      default:
        return Colors.blue;
    }
  }

  static Color getColorForCategoryName(String categoryName) {
    final nameLower = categoryName.toLowerCase();
    if (nameLower.contains('liquidity') ||
        nameLower.contains('liquidité') ||
        nameLower.contains('courant')) {
      return liquidity;
    }
    if (nameLower.contains('saving') ||
        nameLower.contains('épargne') ||
        nameLower.contains('livret')) {
      return savings;
    }
    if (nameLower.contains('investment') ||
        nameLower.contains('investissement') ||
        nameLower.contains('pea') ||
        nameLower.contains('bourse') ||
        nameLower.contains('crypto') ||
        nameLower.contains('assurance')) {
      return investment;
    }
    if (nameLower.contains('real') ||
        nameLower.contains('immobilier') ||
        nameLower.contains('realestate')) {
      return realEstate;
    }
    return liquidity;
  }
}
