const fs = require('fs');
let c = fs.readFileSync('C:\\Users\\Admin\\Pictures\\CCC181\\sb_frontend\\lib\\screens\\student\\booking_confirmation_screen.dart', 'utf8');

// Add boxShadow to ClayCard
// Find the ClayCard widget and add boxShadow
const clayCardStart = c.indexOf('ClayCard(');
if (clayCardStart >= 0) {
  // Find the opening paren and add boxShadow after it
  let insertPos = clayCardStart + 'ClayCard('.length;
  // Check if there's already a boxShadow
  const afterParen = c.substring(insertPos, insertPos + 200);
  if (!afterParen.includes('boxShadow')) {
    // Insert boxShadow after the opening parenthesis
    const newContent = c.substring(0, insertPos) + ',\n      boxShadow: ClayShadows.cardShadow,\n    ' + c.substring(insertPos);
    fs.writeFileSync('C:\\Users\\Admin\\Pictures\\CCC181\\sb_frontend\\lib\\screens\\student\\booking_confirmation_screen.dart', newContent);
    console.log('Added boxShadow to ClayCard');
  } else {
    console.log('boxShadow already exists');
  }
} else {
  console.log('ClayCard not found');
}