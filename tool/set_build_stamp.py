#!/usr/bin/env python3
"""Siapkan stempel build untuk aplikasi web.

Yang dilakukan:
1. `web/version.json` diberi/ diperbarui field `buildStamp` (mis.
   `1.0.15-a1b2c3d4`). Field ini dibaca aplikasi dari server saat start.
2. Salinan `web/version.json` ditulis ke `assets/version.json` -> file ini ikut
   terbawa ke dalam bundle Flutter, jadi representsi bundle yang SEDANG
   BERJALAN.
3. `web/index.html` diberi cache-buster `flutter_bootstrap.js?v=<stempel>`.
4. Bila folder hasil build diberikan, `flutter_bootstrap.js` di dalamnya diberi
   cache-buster `main.dart.js?v=<stempel>`.

Stempel dihitung dari isi kode (`lib/**/*.dart` + `pubspec.yaml`), jadi build
dari kode yang sama memakai stempel yang sama (cache tidak dipecah tanpa
sebab) dan kode yang berubah otomatis memakai stempel baru.

Pakai:
    python -I tool/set_build_stamp.py                 # stempel dari isi kode
    python -I tool/set_build_stamp.py 20261122-2330  # stempel manual
    python -I tool/set_build_stamp.py build/web-prod # sekaligus tempel build
"""
import datetime
import hashlib
import json
import pathlib
import re
import shutil
import sys

root = pathlib.Path(__file__).resolve().parent.parent


def stempel_kode():
    """Hash isi kode: `lib/**/*.dart` (urut) + `pubspec.yaml`."""
    bagian = []
    for berkas in sorted((root / 'lib').rglob('*.dart')):
        bagian.append(berkas.relative_to(root).as_posix().encode('utf-8'))
        bagian.append(berkas.read_bytes())
    pubspec = root / 'pubspec.yaml'
    if pubspec.is_file():
        bagian.append(b'pubspec.yaml')
        bagian.append(pubspec.read_bytes())
    return hashlib.sha256(b''.join(bagian)).hexdigest()[:8]


def stempel_default():
    versi = json.loads((root / 'web' / 'version.json').read_text(encoding='utf-8'))
    return f"{versi.get('version', '0.0.0')}-{stempel_kode()}"


def tempel_index(stempel):
    berkas = root / 'web' / 'index.html'
    if not berkas.is_file():
        return False
    isi = berkas.read_text(encoding='utf-8')
    baru = re.sub(r'(flutter_bootstrap\.js\?v=)[^"\']+', rf'\g<1>{stempel}', isi)
    if baru != isi:
        berkas.write_text(baru, encoding='utf-8', newline='\n')
    return True


def tempel_build(folder, stempel):
    berkas = pathlib.Path(folder) / 'flutter_bootstrap.js'
    if not berkas.is_file():
        return False
    isi = berkas.read_text(encoding='utf-8')
    baru = re.sub(r'("mainJsPath"\s*:\s*"main\.dart\.js)(?:\?v=[^"]*)?', rf'\g<1>?v={stempel}', isi)
    if baru != isi:
        berkas.write_text(baru, encoding='utf-8', newline='\n')
    index = pathlib.Path(folder) / 'index.html'
    if index.is_file():
        isi_index = index.read_text(encoding='utf-8')
        baru_index = re.sub(r'(flutter_bootstrap\.js\?v=)[^"\']+', rf'\g<1>{stempel}', isi_index)
        if baru_index != isi_index:
            index.write_text(baru_index, encoding='utf-8', newline='\n')
    versi_build = pathlib.Path(folder) / 'version.json'
    if versi_build.is_file():
        shutil.copyfile(versi, versi_build)
    return True


stempel = None
folder_build = None
for arg in sys.argv[1:]:
    kandidat = pathlib.Path(arg)
    if kandidat.is_dir() and (kandidat / 'flutter_bootstrap.js').is_file():
        folder_build = kandidat
    else:
        stempel = arg
if stempel is None:
    stempel = stempel_default()

versi = root / 'web' / 'version.json'
data = json.loads(versi.read_text(encoding='utf-8'))
data['buildStamp'] = stempel
data['buildDate'] = datetime.date.today().isoformat()
versi.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n', encoding='utf-8', newline='\n')

tujuan = root / 'assets' / 'version.json'
tujuan.parent.mkdir(parents=True, exist_ok=True)
shutil.copyfile(versi, tujuan)

tempel_index(stempel)
if folder_build is not None:
    tempel_build(folder_build, stempel)

print('buildStamp =', stempel)
print('ditulis   :', versi, 'dan', tujuan)
print('index.html: flutter_bootstrap.js?v=' + stempel)
if folder_build is not None:
    print('build     :', folder_build / 'flutter_bootstrap.js', '-> main.dart.js?v=' + stempel)
