const fs = require('fs');
let c = fs.readFileSync('C:\\Users\\Admin\\Pictures\\CCC181\\sb_frontend\\lib\\screens\\student\\passenger_info_screen.dart', 'utf8');

// Replace boxShadow: ClayShadows.cardShadow with boxShadow: [ClayShadows.cardShadow]
c = c.replace(
  /boxShadow: ClayShadows\.cardShadow/g,
  'boxShadow: [ClayShadows.cardShadow]'
);

fs.writeFileSync('C:\\Users\\Admin\\Pictures\\CCC181\\sb_frontend\\lib\\screens\\student\\passenger_info_screen.dart', c);
console.log('Fixed boxShadow in passenger_info_screen.dart');