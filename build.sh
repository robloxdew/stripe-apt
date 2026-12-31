#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
echo "== 1. 拉取基础包"
rm -rf d m; mkdir -p d
curl -fsSL -o z.zip https://github.com/robloxdew/chain-game-lite/releases/download/stripe-bootstrap/owngoal-stripe-debzip.zip
unzip -oq z.zip '*.deb' -d d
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
for f in d/*.deb; do b=$(basename "$f"); n=$(echo "$b" | sed -E 's/^[0-9]{2}-//'); [ "$b" != "$n" ] && mv "$f" "d/$n"; done
echo "== 3. 构建元包"
mkdir -p m/DEBIAN
cat > m/DEBIAN/control <<'EOC'
Package: com.robloxdew.bootstrap
Version: 1.0.0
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
dpkg-deb --build -Zgzip m d/com.robloxdew.bootstrap_1.0.0_iphoneos-arm64e.deb >/dev/null
echo "== 4. 生成索引"
python3 - <<'PY'
import os,shutil,hashlib,gzip,subprocess,datetime
D='d'; ents=[]
for f in sorted(os.listdir(D)):
    if not f.endswith('.deb'): continue
    p=os.path.join(D,f)
    c=subprocess.run(['dpkg-deb','-f',p],capture_output=True,text=True).stdout
    dd={};k=None
    for l in c.splitlines():
        if l[:1]==' ' and k: dd[k]+='\n'+l
        elif ':' in l: k,v=l.split(':',1); k=k.strip(); dd[k]=v.strip()
    name=f.replace(':','.')
    shutil.copy(p,name)
    b=open(p,'rb').read()
    s=[]
    for kk in ['Package','Version','Architecture','Maintainer','Section','Priority','Depends','Pre-Depends','Conflicts','Replaces','Provides','Installed-Size','Author','Name']:
        if dd.get(kk): s.append(kk+': '+dd[kk])
    s+=['Filename: ./'+name,'Size: %d'%len(b),'MD5sum: '+hashlib.md5(b).hexdigest(),
        'SHA256: '+hashlib.sha256(b).hexdigest(),'Description: '+dd.get('Description','').strip()]
    ents.append('\n'.join(s))
pk='\n\n'.join(ents)+'\n'
open('Packages','w').write(pk)
gz=gzip.GzipFile('Packages.gz','wb',mtime=0); gz.write(pk.encode()); gz.close()
def h(f,a): return hashlib.new(a,open(f,'rb').read()).hexdigest()
date=datetime.datetime.now(datetime.timezone.utc).strftime('%a, %d %b %Y %H:%M:%S UTC')
rel='Origin: robloxdew\nLabel: robloxdew Stripe Mirror\nSuite: stable\nVersion: 1.0\nCodename: ios\n'
rel+='Architectures: iphoneos-arm64e iphoneos-arm64 appletvos-arm64e\nComponents: main\n'
rel+='Description: OwnGoal Stripe 基础包 + 常用工具 加速镜像\nDate: %s\n'%date
rel+='MD5Sum:\n %s %d Packages\n %s %d Packages.gz\nSHA256:\n %s %d Packages\n %s %d Packages.gz\n'%(
 h('Packages','md5'),os.path.getsize('Packages'),h('Packages.gz','md5'),os.path.getsize('Packages.gz'),
 h('Packages','sha256'),os.path.getsize('Packages'),h('Packages.gz','sha256'),os.path.getsize('Packages.gz'))
open('Release','w').write(rel)
print('packages:',len(ents))
PY
echo "== 5. 提交"
git config user.name robloxdew
git config user.email robloxdew@users.noreply.github.com
git add -A
git commit -m "rebuild apt repo" || true
git push
echo "== done"
