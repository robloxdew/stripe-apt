#!/usr/bin/env python3
"""镜像 Procursus 1900 main 组件的包，并把 Architecture 改成 iphoneos-arm64e。

用法: mirror.py <Packages 索引> <输出目录> <仓库 base url> [体积上限 MB]
"""
import os, sys, re, io, gzip, tarfile, subprocess, hashlib
from concurrent.futures import ThreadPoolExecutor

NEWARCH = 'iphoneos-arm64e'
MAGIC = b'!<arch>\n'
idx_path, outdir, base = sys.argv[1], sys.argv[2], sys.argv[3].rstrip('/')
limit_mb = float(sys.argv[4]) if len(sys.argv) > 4 else 4.0
# 超过体积上限但很关键的包，强制纳入
FORCE = {'perl', 'python3', 'libglib2.0-0', 'org.coolstar.sileo', 'mobilesubstrate',
         'org.coolstar.libhooker', 'bootstrap', 'ruby3.1', 'libicu69'}

# ---- ar / control 处理 -------------------------------------------------
def read_ar(b):
    assert b[:8] == MAGIC, 'not ar'
    i, members = 8, []
    while i + 60 <= len(b):
        hdr = b[i:i + 60]
        size = int(hdr[48:58].decode().strip())
        members.append([hdr[0:16].decode().strip().rstrip('/'), b[i + 60:i + 60 + size]])
        i += 60 + size + (size & 1)
    return members

def pack_ar(members):
    out = [MAGIC]
    for name, data in members:
        hdr = (name[:15].encode() + b'/').ljust(16, b' ')
        hdr += b'0'.ljust(12, b' ') + b'0'.ljust(6, b' ') + b'0'.ljust(6, b' ')
        hdr += b'100644'.ljust(8, b' ') + str(len(data)).encode().ljust(10, b' ') + b'`\n'
        out += [hdr, data, b'\n' if len(data) & 1 else b'']
    return b''.join(out)

def decompress(raw, name):
    if name.endswith('.tar.gz'):
        return gzip.decompress(raw)
    if name.endswith('.tar.xz'):
        import lzma
        return lzma.decompress(raw)
    if name.endswith('.tar.zst'):
        try:
            import zstandard as zstd
            return zstd.ZstdDecompressor().decompress(raw, max_output_size=1 << 31)
        except ImportError:
            return subprocess.run(['zstd', '-dc'], input=raw, capture_output=True, check=True).stdout
    return raw

def relabel(raw_deb):
    members = read_ar(raw_deb)
    new, hit = [], False
    for name, data in members:
        if name.startswith('control.tar'):
            tf = tarfile.open(fileobj=io.BytesIO(decompress(data, name)))
            buf = io.BytesIO()
            out = tarfile.open(fileobj=buf, mode='w', format=tarfile.GNU_FORMAT)
            for m in tf.getmembers():
                m.mtime = 1700000000
                if m.name in ('./control', 'control'):
                    c = b'\n'.join(b'Architecture: ' + NEWARCH.encode() if l.startswith(b'Architecture:')
                                   else l for l in tf.extractfile(m).read().split(b'\n'))
                    m.size = len(c)
                    out.addfile(m, io.BytesIO(c))
                else:
                    out.addfile(m, tf.extractfile(m) if m.isfile() else None)
            out.close()
            new.append(['control.tar.gz', gzip.compress(buf.getvalue(), mtime=0)])
            hit = True
        else:
            new.append([name, data])
    if not hit:
        raise RuntimeError('no control.tar member')
    return pack_ar(new)

# ---- 解析索引 ---------------------------------------------------------
def parse(text):
    ents = []
    for blk in re.split(r'\n\s*\n', text):
        d = {}
        for line in blk.split('\n'):
            if line.startswith(' ') or ':' not in line:
                continue
            k, v = line.split(':', 1)
            d[k.strip()] = v.strip()
        if d.get('Package'):
            ents.append(d)
    return ents

def newer(a, b):
    return subprocess.run(['dpkg', '--compare-versions', a, 'gt', b], capture_output=True).returncode == 0

def main():
    ents = parse(open(idx_path, encoding='utf-8', errors='replace').read())
    ents = [e for e in ents if int(e.get('Size', '0')) <= limit_mb * 1048576 or e['Package'] in FORCE]
    # 同名多版本留最高版本
    best = {}
    for e in ents:
        k = e['Package']
        if k not in best or newer(e['Version'], best[k]['Version']):
            best[k] = e
    # 跳过我们自己的 bundle 已经提供的同名包
    have = set()
    for f in os.listdir(outdir):
        if f.endswith('.deb'):
            r = subprocess.run(['dpkg-deb', '-f', os.path.join(outdir, f), 'Package'],
                               capture_output=True, text=True)
            if r.returncode == 0:
                have.add(r.stdout.strip())
    todo = []
    for e in best.values():
        if e['Package'] in have:
            continue
        fn = os.path.basename(e['Filename'])
        if e.get('Architecture') == NEWARCH:
            e['_out'] = fn
        else:
            e['_out'] = re.sub(r'_(iphoneos-arm64|iphoneos-arm|appletvos-arm64)\.deb$',
                               '_' + NEWARCH + '.deb', fn)
        if os.path.exists(os.path.join('pool', e['_out'])):
            continue
        todo.append(e)
    print('镜像候选 %d 个，本次需下载 %d 个' % (len(best), len(todo)))

    ok = fail = 0
    def work(e):
        nonlocal ok, fail
        url = base + '/' + e['Filename']
        dst = os.path.join(outdir, e['_out'])
        try:
            raw = None
            for attempt in range(4):
                r = subprocess.run(['curl', '-fsSL', '--retry', '3', '--retry-delay', '2',
                                    '--max-time', '180', url], capture_output=True)
                if r.returncode == 0 and r.stdout:
                    raw = r.stdout
                    break
                import time; time.sleep(2 + attempt * 2)
            if raw is None:
                raise RuntimeError('curl failed after retries')
            if e.get('Architecture') != NEWARCH:
                raw = relabel(raw)
            open(dst, 'wb').write(raw)
            ok += 1
        except Exception as ex:
            fail += 1
            print('FAIL', e['Package'], ex)

    with ThreadPoolExecutor(max_workers=8) as ex:
        list(ex.map(work, todo))
    print('下载成功 %d，失败 %d' % (ok, fail))

if __name__ == '__main__':
    main()
