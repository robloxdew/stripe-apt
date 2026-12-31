#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
# 可重现构建：固定时间戳，保证每次重建产出字节一致的 deb（避免镜像缓存与新索引哈希不一致）
export SOURCE_DATE_EPOCH=1700000000
fixmtime() { find "$1" -exec touch -h -d "@$SOURCE_DATE_EPOCH" {} + 2>/dev/null || true; }
echo "== 1. 拉取基础包"
rm -rf d m; mkdir -p d
curl -fsSL -o z.zip https://github.com/robloxdew/chain-game-lite/releases/download/stripe-bootstrap/owngoal-stripe-debzip.zip
unzip -oq z.zip '*.deb' -d d
for f in d/*.deb; do b=$(basename "$f"); n=$(printf '%s' "$b" | sed -E 's/^[0-9]{2}-//'); if [ "$b" != "$n" ]; then mv "$f" "d/$n"; fi; done
echo "== 2. 拉取应用包"
for u in \
 https://github.com/Lakr233/Irisin/releases/download/v5.3.2/wiki.qaq.irisin_5.3.2_iphoneos-arm64e.deb \
 https://github.com/owngoal-dev/iGhostVT/releases/download/v1.7.8-483/wiki.qaq.ighostvt_1.7.8-483_iphoneos-arm64e.deb \
 https://github.com/owngoal-dev/Xrash/releases/download/v0.5.13/wiki.qaq.xrash_0.5.13_iphoneos-arm64e.deb \
 https://github.com/owngoal-dev/Inspector/releases/download/v0.6.12/wiki.qaq.inspector_0.6.12_iphoneos-arm64e.deb \
 https://github.com/owngoal-dev/fastfetch/releases/download/v2.74.0/wiki.qaq.fastfetch_2.74.0_iphoneos-arm64e.deb \
 https://github.com/owngoal-dev/coreutils/releases/download/v0.13.0/wiki.qaq.uutils_0.13.0_iphoneos-arm64e.deb \
 https://github.com/owngoal-dev/fish/releases/download/v4.10.0/wiki.qaq.fish_4.10.0_iphoneos-arm64e.deb \
 https://github.com/owngoal-dev/icli/releases/download/1.2.1/com.icli.icli_1.2.1_iphoneos-arm64e.deb ; do
  curl -fsSL -O --output-dir d "$u" || echo "skip $u"
done
echo "== 3. 修补会 fork() 的维护脚本"
# debianutils：包内自带 /etc/shells，postinst 里的 cp 分支就不会触发 fork
d=$(mktemp -d); dpkg-deb -R d/debianutils_5.19-1_iphoneos-arm64e.deb "$d" || true
if [ -d "$d/etc" ] || [ -d "$d/DEBIAN" ]; then
  mkdir -p "$d/etc"
  printf '/bin/sh\n/bin/bash\n/bin/csh\n/bin/dash\n/bin/ksh\n/bin/zsh\n/usr/bin/dash\n/usr/bin/zsh\n/usr/bin/fish\n' > "$d/etc/shells"
  sed -i 's/^Version: .*/Version: 5.19-1+rb1/' "$d/DEBIAN/control"
  (cd "$d" && find . -type f ! -path './DEBIAN/*' -exec md5sum {} + > DEBIAN/md5sums) || true
  fixmtime "$d"
  dpkg-deb --root-owner-group --build "$d" d/debianutils_5.19-1+rb1_iphoneos-arm64e.deb >/dev/null
  rm -f d/debianutils_5.19-1_iphoneos-arm64e.deb
fi
rm -rf "$d"
# 这些包维护脚本里的 add-shell / update-alternatives / uicache 都会 fork()，在有进程上限的客体里会失败。
# 统一置空为成功脚本（文件本身照常解包），并在 gawk 包里补一条 /usr/bin/awk 软链。
for pkg in bash dash zsh gawk less nano vim uikittools; do
  src=$(ls d/${pkg}_*.deb 2>/dev/null | head -1)
  [ -n "${src:-}" ] || continue
  base=$(basename "$src" .deb)
  ver=${base#${pkg}_}; ver=${ver%_iphoneos-arm64e}
  d=$(mktemp -d); dpkg-deb -R "$src" "$d"
  for s in postinst preinst prerm postrm; do
    if [ -f "$d/DEBIAN/$s" ]; then printf '#!/bin/sh\nexit 0\n' > "$d/DEBIAN/$s"; chmod 755 "$d/DEBIAN/$s"; fi
  done
  if [ "$pkg" = gawk ] && [ -f "$d/usr/bin/gawk" ]; then ln -sf gawk "$d/usr/bin/awk"; fi
  sed -i "s/^Version: .*/Version: ${ver}+rb1/" "$d/DEBIAN/control"
  (cd "$d" && find . -type f ! -path './DEBIAN/*' -exec md5sum {} + > DEBIAN/md5sums) || true
  fixmtime "$d"
  dpkg-deb --root-owner-group --build "$d" "d/${pkg}_${ver}+rb1_iphoneos-arm64e.deb" >/dev/null
  rm -f "$src"; rm -rf "$d"
done
echo "== 4. 构建元包"
mkdir -p m/DEBIAN
cat > m/DEBIAN/control <<'EOC'
Package: com.robloxdew.bootstrap
Version: 1.0.1
Architecture: iphoneos-arm64e
Maintainer: robloxdew <robloxdew@users.noreply.github.com>
Section: System
Priority: optional
Name: 基础命令行环境
Author: robloxdew
Depends: apt, dpkg, bash, zsh, dash, sudo, coreutils, debianutils, shell-cmds, system-cmds, file-cmds, diffutils, findutils, grep, sed, gawk, less, tar, gzip, xz-utils, ncurses-bin, ncurses-term, profile.d, ca-certificates, openssh-server, curl, wget, nano, vim, htop, git, fastfetch, uikittools, launchctl
Description: 一键装好 apt/dpkg/sudo 与常用命令行工具（Stripe 镜像）
 本包不含文件，只做依赖聚合。
EOC
fixmtime m
dpkg-deb --root-owner-group --build -Zgzip m d/com.robloxdew.bootstrap_1.0.1_iphoneos-arm64e.deb >/dev/null
echo "== 5. 生成索引并清理旧包"
python3 - <<'PY'
import os,shutil,hashlib,gzip,subprocess,datetime
names=[]
for f in sorted(os.listdir('d')):
    if f.endswith('.deb'):
        shutil.copy(os.path.join('d',f), f); names.append(f)
for f in os.listdir('.'):
    if f.endswith('.deb') and f not in names:
        os.remove(f); print('rm old', f)
ents=[]
for f in names:
    c=subprocess.run(['dpkg-deb','-f',f],capture_output=True,text=True).stdout
    dd={};k=None
    for l in c.splitlines():
        if l[:1]==' ' and k: dd[k]+='\n'+l
        elif ':' in l: k,v=l.split(':',1); k=k.strip(); dd[k]=v.strip()
    b=open(f,'rb').read()
    s=[]
    order=['Package','Source','Version','Architecture','Multi-Arch','Essential','Maintainer','Section','Priority','Installed-Size','Pre-Depends','Depends','Recommends','Suggests','Conflicts','Breaks','Replaces','Provides','Homepage','Author','Name','Tag','Origin']
    for kk in order:
        if dd.get(kk): s.append(kk+': '+dd[kk])
    for kk in dd:
        if kk in order or kk in ('Description',): continue
        s.append(kk+': '+dd[kk])
    s+=['Filename: ./'+f,'Size: %d'%len(b),'MD5sum: '+hashlib.md5(b).hexdigest(),
        'SHA256: '+hashlib.sha256(b).hexdigest(),'Description: '+dd.get('Description','').strip()]
    ents.append('\n'.join(s))
pk='\n\n'.join(ents)+'\n'
open('Packages','w').write(pk)
gz=gzip.GzipFile('Packages.gz','wb',mtime=0); gz.write(pk.encode()); gz.close()
hz=lambda f,a: hashlib.new(a,open(f,'rb').read()).hexdigest()
date=datetime.datetime.now(datetime.timezone.utc).strftime('%a, %d %b %Y %H:%M:%S UTC')
rel='Origin: robloxdew\nLabel: robloxdew Stripe Mirror\nSuite: stable\nVersion: 1.1\nCodename: ios\n'
rel+='Architectures: iphoneos-arm64e iphoneos-arm64 appletvos-arm64e\nComponents: main\n'
rel+='Description: OwnGoal Stripe 基础包 + 常用工具 加速镜像\nDate: %s\n'%date
rel+='MD5Sum:\n %s %d Packages\n %s %d Packages.gz\nSHA256:\n %s %d Packages\n %s %d Packages.gz\n'%(
 hz('Packages','md5'),os.path.getsize('Packages'),hz('Packages.gz','md5'),os.path.getsize('Packages.gz'),
 hz('Packages','sha256'),os.path.getsize('Packages'),hz('Packages.gz','sha256'),os.path.getsize('Packages.gz'))
open('Release','w').write(rel)
print('packages:',len(ents))
PY
echo "== 6. 提交"
git config user.name robloxdew
git config user.email robloxdew@users.noreply.github.com
git add -A
git commit -m "rebuild apt repo: no-fork maintainer scripts" || true
git push
echo "== done"
