const fs = require('fs');

const path = process.argv[2];
if (!path) {
  console.error('Usage: node tools/patch_manifest.js <AndroidManifest.xml>');
  process.exit(2);
}
let xml = fs.readFileSync(path, 'utf8');
if (xml.includes('android.permission.INTERNET')) {
  console.log('INTERNET permission already present, nothing changed.');
  process.exit(0);
}
const i = xml.indexOf('<application');
if (i < 0) {
  console.error('No <application> tag found, nothing changed.');
  process.exit(1);
}
const eol = xml.includes('\r\n') ? '\r\n' : '\n';
xml = xml.slice(0, i) +
  '<uses-permission android:name="android.permission.INTERNET" />' + eol + '    ' +
  xml.slice(i);
fs.writeFileSync(path, xml);
console.log('Added INTERNET permission to ' + path);
