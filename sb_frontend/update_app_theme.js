const fs = require('fs');
let c = fs.readFileSync('C:\\Users\\Admin\\Pictures\\CCC181\\sb_frontend\\lib\\theme\\app_theme.dart', 'utf8');

// Change bg color from #FFFDF1F7 to #FFFFFF
c = c.replace(
  'static const bg = Color\\(0xFFFDF1F7\\);',
  'static const bg = Color\\(0xFFFFFFFF\\);'
);

// Change scaffoldBackgroundColor
c = c.replace(
  'scaffoldBackgroundColor: AppColors.bg,',
  'scaffoldBackgroundColor: Colors.white,'
);

fs.writeFileSync('C:\\Users\\Admin\\Pictures\\CCC181\\sb_frontend\\lib\\theme\\app_theme.dart', c);
console.log('Updated app_theme.dart');