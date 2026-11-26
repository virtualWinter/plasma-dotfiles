#!/usr/bin/env python3
"""Capture and restore this Plasma 6 desktop's selected settings."""
import argparse, configparser, json, os, re, shutil, subprocess, tarfile, tempfile
from pathlib import Path
from datetime import datetime
R=Path(__file__).resolve().parent; H=Path.home(); C=Path(os.getenv('XDG_CONFIG_HOME') or H/'.config'); D=Path(os.getenv('XDG_DATA_HOME') or H/'.local/share'); F=R/'files'; A=R/'packs'
layout='plasma-org.kde.plasma.desktop-appletsrc'
assets=['color-schemes','konsole','icons/apple-logo.svg','icons/appgrid-launchpad.png']+[f'plasma/desktoptheme/{n}' for n in ('Utterly-Round','Utterly-Round-Solid','Utterly-Round-Solid-Slim')]+[f'aurorae/themes/Utterly-Round-{n}' for n in ('Light','Dark','Light-Solid','Dark-Solid')]+[f'plasma/plasmoids/{n}' for n in ('Plasma.AppBay','Plasma.Flex.Hub','com.github.edmogeor.kppleMenu')]
icons=['BigSur-black','BigSur-black-dark','WhiteSur-cursors']
def cp(src,dst):
 dst.parent.mkdir(parents=True,exist_ok=True)
 if src.is_dir(): shutil.copytree(src,dst,symlinks=True,ignore=shutil.ignore_patterns('*.original','icon-theme.cache','.git','__pycache__'))
 else: shutil.copy2(src,dst)
def settings():
 out=[]
 for file,groups in {'kdeglobals':['Colors:','ColorEffects:','General','Icons','WM','KDE'],'kwinrc':['org.kde.kdecoration2'],'plasmarc':['Theme'],'kcminputrc':['Mouse'],'konsolerc':['Desktop Entry']}.items():
  c=configparser.RawConfigParser(strict=False);c.optionxform=str;c.read(C/file)
  for g in c.sections():
   if not any(g==p or p.endswith(':') and g.startswith(p) for p in groups):continue
   for k,v in c[g].items():
    if g=='Mouse' and k not in ('cursorTheme','cursorSize') or file=='konsolerc' and k!='DefaultProfile' or file=='kdeglobals' and g=='General' and k not in ('ColorScheme','font','fixed','menuFont','smallestReadableFont','toolBarFont'):continue
    out.append([file,[g],k,v])
 # Only panel geometry/behavior, no monitor UUIDs or shell migration state.
 c=configparser.RawConfigParser(strict=False);c.optionxform=str;c.read(C/'plasmashellrc')
 for g in c.sections():
  if re.fullmatch(r'PlasmaViews\]\[Panel \d+(?:\]\[Defaults)?',g):
   for k,v in c[g].items():out.append(['plasmashellrc',g.split(']['),k,v])
 return out
def capture():
 # Stage before replacing snapshot so missing source files do not erase it.
 with tempfile.TemporaryDirectory(dir=R) as td:
  t=Path(td);f=t/'files';a=t/'packs';a.mkdir()
  for rel in assets:
   if rel in ('color-schemes','konsole'):
    for src in (D/rel).iterdir():
     if src.suffix in ('.colors','.colorscheme','.profile'):cp(src,f/'data'/rel/src.name)
   else:cp(D/rel,f/'data'/rel)
  for src in (C/'Kvantum').glob('Utterly-*'):cp(src,f/'config/Kvantum'/src.name)
  for rel in ['Kvantum/kvantum.kvconfig','opencode/themes/we10xos-dark.json','opencode/themes/materia-dark.json']:cp(C/rel,f/'config'/rel)
  (f/'cli-theme.json').write_text(json.dumps(json.loads((C/'opencode/cli.json').read_text())['theme'],indent=2)+'\n');(f/'settings.json').write_text(json.dumps(settings(),indent=2)+'\n')
  text=(C/layout).read_text().replace(D.as_uri(),'@@DATA_URI@@').replace(str(D),'@@DATA@@');text=re.sub(r'^(knownApps|recentApps|launchCounts|screenMapping|itemsOnDisabledScreens|ItemGeometries[^=]*)=.*\n','',text,flags=re.M);text=re.sub(r'^activityId=.+$', 'activityId=@@ACTIVITY@@',text,flags=re.M);(f/layout).write_text(text)
  for n in icons:
   src=D/'icons'/n
   if not src.exists():src=H/'.icons'/n
   def portable(m):
    if m.name.endswith('icon-theme.cache'):return None
    if m.issym() and m.linkname.startswith('/'):
     if '/'+n+'/' not in m.linkname:raise ValueError(m.linkname)
     m.linkname=os.path.relpath(n+'/'+m.linkname.split('/'+n+'/',1)[1],os.path.dirname(m.name))
    m.uid=m.gid=m.mtime=0;m.uname=m.gname='';return m
   with tarfile.open(a/(n+'.tar.xz'),'w:xz',preset=2) as tar:tar.add(src,arcname=n,filter=portable)
  for src,dst in [(f,F),(a,A)]:
   if dst.exists():shutil.rmtree(dst)
   shutil.move(src,dst)
def install(dry):
 if not shutil.which('kwriteconfig6'):raise SystemExit('Install KDE Plasma 6 first.')
 sources=[(p,C/p.relative_to(F/'config')) for p in (F/'config').rglob('*') if p.is_file()]+[(p,D/p.relative_to(F/'data')) for p in (F/'data').rglob('*') if p.is_file() or p.is_symlink()];prefs=json.loads((F/'settings.json').read_text());text=(F/layout).read_text().replace('@@DATA_URI@@',D.as_uri()).replace('@@DATA@@',str(D));cli=C/'opencode/cli.json';cfg=json.loads(cli.read_text()) if cli.exists() else {'$schema':'https://opencode.ai/v2/cli.json'};cfg['theme']=json.loads((F/'cli-theme.json').read_text());print(f'{len(sources)} asset files; {len(icons)} icon/cursor packs; Plasma panel layout and appearance settings.')
 if dry:return
 if subprocess.run(['pgrep','-u',str(os.getuid()),'-x','plasmashell'],stdout=subprocess.DEVNULL).returncode==0:raise SystemExit('Log out of Plasma and run install from a text console so Plasma cannot overwrite the restored layout.')
 activity=next(iter(re.findall(r'^activityId=(\S+)$',(C/layout).read_text() if (C/layout).exists() else '',re.M)),None)
 if not activity:raise SystemExit('Log into Plasma once, then log out, to initialize the destination activity.')
 b=Path(tempfile.mkdtemp(prefix='plasma-restore-'+datetime.now().strftime('%Y%m%d')+'-',dir=H));print('Backup:',b,flush=True)
 def backup(p,root,group):
  if p.exists() or p.is_symlink():
   target=b/group/p.relative_to(root);target.parent.mkdir(parents=True,exist_ok=True)
   if p.is_dir() and not p.is_symlink():shutil.copytree(p,target,symlinks=True)
   else:shutil.copy2(p,target,follow_symlinks=False)
 for p in {C/layout,cli}|{C/file for file,_,_,_ in prefs}:backup(p,C,'config')
 for src,dst in sources:
  root,group=(C,'config') if (F/'config') in src.parents else (D,'data');backup(dst,root,group);dst.parent.mkdir(parents=True,exist_ok=True);dst.unlink(missing_ok=True);shutil.copy2(src,dst,follow_symlinks=False)
 for n in icons:
  parent=D/'icons';dst=parent/n;backup(dst,D,'data');parent.mkdir(parents=True,exist_ok=True)
  with tempfile.TemporaryDirectory(dir=parent) as td:
   with tarfile.open(A/(n+'.tar.xz')) as tar:tar.extractall(td,filter='data')
   if dst.is_symlink():dst.unlink()
   elif dst.exists():shutil.rmtree(dst)
   shutil.move(Path(td)/n,dst)
 cli.parent.mkdir(parents=True,exist_ok=True);cli.write_text(json.dumps(cfg,indent=2)+'\n');(C/layout).write_text(text.replace('@@ACTIVITY@@',activity))
 for file,groups,k,v in prefs:subprocess.run(['kwriteconfig6','--file',str(C/file),*[arg for g in groups for arg in ('--group',g)],'--key',k,'--',v],check=True)
 print('Restore complete. Log in to Plasma.')
p=argparse.ArgumentParser();p.add_argument('action',choices=['capture','install']);p.add_argument('--dry-run',action='store_true');args=p.parse_args();capture() if args.action=='capture' else install(args.dry_run)
