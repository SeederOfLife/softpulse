#!/usr/bin/env bash
# Rebuild the static website (site/) that Vercel serves, from web/soft-pulse.html
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p site/fonts && cp android/assets/fonts/* site/fonts/
python3 tools/build_index.py web/soft-pulse.html site/index.html
# home-screen / full-screen web app tags (website only)
python3 - <<'PY'
p='site/index.html'; s=open(p).read()
tags=('<link rel="manifest" href="manifest.webmanifest">'
      '<link rel="apple-touch-icon" href="apple-touch-icon.png">'
      '<link rel="icon" type="image/png" sizes="192x192" href="icon-192.png">'
      '<meta name="apple-mobile-web-app-capable" content="yes">'
      '<meta name="mobile-web-app-capable" content="yes">'
      '<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">'
      '<meta name="apple-mobile-web-app-title" content="Soft Pulse">'
      '<meta name="theme-color" content="#1c1b19">')
if 'rel="manifest"' not in s: s=s.replace('<meta name="color-scheme" content="light dark">','<meta name="color-scheme" content="light dark">'+tags,1)
assert 'rel="manifest"' in s
open(p,'w').write(s)
PY
# offline: a service worker keeps a copy of the app so it opens again without internet
python3 - <<'PY'
import hashlib, os
p='site/index.html'; s=open(p).read()
reg=('<script>if("serviceWorker" in navigator&&(location.protocol==="https:"||location.hostname==="localhost"))'
     'addEventListener("load",function(){navigator.serviceWorker.register("sw.js").catch(function(){});});</script>')
if 'serviceWorker.register' not in s: s=s.replace('</head>',reg+'</head>',1)
assert 'serviceWorker.register' in s
open(p,'w').write(s)
files=['./','manifest.webmanifest','icon-192.png','icon-512.png','apple-touch-icon.png']+['fonts/'+f for f in sorted(os.listdir('site/fonts'))]
h=hashlib.sha256()
for f in ['index.html']+files[1:]: h.update(open('site/'+f,'rb').read())
sw=open('tools/sw.template.js').read().replace('__VER__',h.hexdigest()[:12]).replace('__FILES__',repr(files).replace("'",'"'))
open('site/sw.js','w').write(sw)
PY
# the newest app version, read by the app's update check
python3 - <<'PY'
import glob, json, os, re
apks=sorted(glob.glob('site/SoftPulse-*.apk'))
if apks:
    f=os.path.basename(apks[-1]); v=re.search(r'SoftPulse-([\d.]+)\.apk',f).group(1)
    json.dump({"version":v,"apk":f},open('site/version.json','w'))
PY
echo "site/index.html updated"
