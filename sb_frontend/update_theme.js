const fs = require('fs');
let c = fs.readFileSync('C:\\Users\\Admin\\Pictures\\CCC181\\sb_frontend\\lib\\theme\\clay_theme.dart', 'utf8');

// Replace the blush color definition
c = c.replace(
  'Warm dirty white / cream canvas behind every clay screen (#F7F3EB).',
  'Pure white canvas behind every clay screen.'
);
c = c.replace(
  'static const Color blush = Color(0xFFF7F3EB);',
  'static const Color blush = Color(0xFFFFFFFF);'
);

// Replace scaffoldBackgroundColor line
c = c.replace(
  'scaffoldBackgroundColor: ClayColors.blush,',
  'scaffoldBackgroundColor: Colors.white,'
);

// Replace appBar backgroundColor line  
c = c.replace(
  'backgroundColor: ClayColors.blush,',
  'backgroundColor: Colors.white,'
);

// Also update the comment about blush scaffold canvas
c = c.replace(
  'Rich blush scaffold canvas (#F2DCE6) so white clay cards pop.',
  'Pure white scaffold canvas so clay cards pop.'
);

fs.writeFileSync('C:\\Users\\Admin\\Pictures\\CCC181\\sb_frontend\\lib\\theme\\clay_theme.dart', c);
console.log('Updated clay_theme.dart');