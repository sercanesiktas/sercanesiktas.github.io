// react-native'in istedigi NDK surumunu yazar (yerel.bat okur).
const fs = require('fs');
let v = '27.1.12297006';
try { const m = fs.readFileSync('node_modules/react-native/gradle/libs.versions.toml', 'utf8').match(/ndkVersion\s*=\s*"([^"]+)"/); if (m) v = m[1]; } catch (e) {}
console.log(v);
