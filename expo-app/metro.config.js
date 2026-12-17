const { getDefaultConfig } = require('expo/metro-config');
const config = getDefaultConfig(__dirname);
// oyun dosyalari (html, .gjs=js, svg, mp3, woff2...) uygulamaya varlik olarak paketlenir
for (const e of ['html', 'gjs', 'svg', 'mp3', 'woff2', 'webp']) if (!config.resolver.assetExts.includes(e)) config.resolver.assetExts.push(e);
config.resolver.sourceExts = config.resolver.sourceExts.filter(e => e !== 'svg');
module.exports = config;
