const fs = require('fs');
let c = fs.readFileSync('C:\\Users\\Admin\\Pictures\\CCC181\\sb_frontend\\lib\\theme\\clay_theme_backup.dart', 'utf8');

// Replace blush color
c = c.replace(
  'static const Color blush = Color\\(0xFFF7F3EB\\);',
  'static const Color blush = Color\\(0xFFFFFFFF\\);'
);

// Replace scaffoldBackgroundColor
c = c.replace(
  'scaffoldBackgroundColor: ClayColors.blush,',
  'scaffoldBackgroundColor: Colors.white,'
);

// Replace appBar backgroundColor
c = c.replace(
  'backgroundColor: ClayColors.blush,',
  'backgroundColor: Colors.white,'
);

// Update comments about blush canvas
c = c.replace(
  'Rich blush scaffold canvas \\(#F2DCE6\\) so white clay cards pop.',
  'Pure white scaffold canvas so clay cards pop.'
);

fs.writeFileSync('C:\\Users\\Admin\\Pictures\\CCC181\\sb_frontend\\lib\\theme\\clay_theme_backup.dart', c);
console.log('Updated clay_theme_backup.dart');