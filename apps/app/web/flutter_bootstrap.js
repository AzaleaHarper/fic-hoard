{{flutter_js}}
{{flutter_build_config}}
// Fonts for writing the app has no font of its own for come from this server (the fonts
// directory beside the app, filled by tool/web-fonts.ts), not from Google's.
_flutter.loader.load({ config: { fontFallbackBaseUrl: 'fonts/' } });
// What the page shows while the app loads goes when the app has drawn itself.
window.addEventListener('flutter-first-frame', () => document.getElementById('starting')?.remove());
