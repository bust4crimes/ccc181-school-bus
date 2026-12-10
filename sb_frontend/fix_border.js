const fs = require('fs');
let c = fs.readFileSync('C:\\Users\\Admin\\Pictures\\CCC181\\sb_frontend\\lib\\screens\\student\\student_login_screen.dart', 'utf8');

// Replace the three InputDecoration sections with borders
// First name InputDecoration
c = c.replace(
  /enabledBorder: InputBorder\\.none,/g,
  'enabledBorder: Border.all(color: Color(0x4D4A2A3B), width: 1.2),'
);
// Focused border first name
c = c.replace(
  /focusedBorder: InputBorder\\.none,/g,
  'focusedBorder: Border.all(color: Color(0x4D4A2A3B), width: 1.2),'
);
// Error border first name
c = c.replace(
  /errorBorder: InputBorder\\.none,/g,
  'errorBorder: Border.all(color: Color(0x4D4A2A3B), width: 1.2),'
);
// Focused error border first name
c = c.replace(
  /focusedErrorBorder: InputBorder\\.none,/g,
  'focusedErrorBorder: Border.all(color: Color(0x4D4A2A3B), width: 1.2),'
);

// Last name InputDecoration
c = c.replace(
  /enabledBorder: InputBorder\\.none,/g,
  'enabledBorder: Border.all(color: Color(0x4D4A2A3B), width: 1.2),'
);
// ... etc for each section

fs.writeFileSync('C:\\Users\\Admin\\Pictures\\CCC181\\sb_frontend\\lib\\screens\\student\\student_login_screen.dart', c);
console.log('Fixed borders in student_login_screen.dart');