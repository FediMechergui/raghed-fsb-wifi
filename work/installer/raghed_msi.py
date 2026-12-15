"""Raghed - Apres les cours, Windows x64 / Python 3.12 standard library only.
Run from the worktree root. Default source and destination are in outputs.
  python work/installer/raghed_msi.py --verify
  python work/installer/raghed_msi.py --check-only
Tests use MSI administrative extraction into a NEW subdirectory under work/installer.
No normal installation, custom action, network call, elevation or EXE execution.
"""
from __future__ import annotations
import argparse
import ctypes
from ctypes import wintypes as W
import hashlib
import json
import os
from pathlib import Path
import shutil
import struct
import subprocess
import sys
import tempfile
import uuid
import warnings
if os.name!='nt' or sys.version_info[:2]!=(3,12) or sys.maxsize<2**32:
    sys.exit('Requires Windows x64 Python 3.12 (msilib).')
with warnings.catch_warnings():
    warnings.simplefilter('ignore',DeprecationWarning)
    import msilib as m
    from msilib import schema,sequence
BASE=Path(__file__).resolve().parent
ROOT=BASE.parents[1]
EXE=ROOT/'outputs'/'Raghed.exe'
MSI=EXE.with_suffix('.msi')
FILENAME='Raghed.exe'
NAME='Raghed - Apres les cours'
UPGRADE='{A47664A9-B174-44B5-9237-CDA17434382D}'
COMPONENT='{F403986C-36E6-43F3-AA4A-9B6659C4459C}'
def digest(p):
    with p.open('rb') as stream:return hashlib.file_digest(stream,'sha256').hexdigest()
def embedded_ico(exe:Path,dest:Path):
    """Read only the first GROUP_ICON from the payload as a data file."""
    k=ctypes.WinDLL('kernel32',use_last_error=True)
    ptr=ctypes.c_void_p
    def bind(name,ret,*args):
        fn=getattr(k,name)
        fn.argtypes=list(args);fn.restype=ret
        return fn
    load=bind('LoadLibraryExW',ptr,W.LPCWSTR,ptr,W.DWORD)
    free=bind('FreeLibrary',W.BOOL,ptr)
    find=bind('FindResourceW',ptr,ptr,ptr,ptr)
    access=bind('LoadResource',ptr,ptr,ptr)
    lock=bind('LockResource',ptr,ptr)
    size=bind('SizeofResource',W.DWORD,ptr,ptr)
    cb_t=ctypes.WINFUNCTYPE(W.BOOL,ptr,ptr,ptr,ctypes.c_ssize_t)
    enum=bind('EnumResourceNamesW',W.BOOL,ptr,ptr,cb_t,ctypes.c_ssize_t)
    h=load(str(exe),None,0x22) # LOAD_LIBRARY_AS_IMAGE_RESOURCE | LOAD_LIBRARY_AS_DATAFILE.
    if not h:return False
    def read_resource(n,t):
        res=find(h,n,t)
        if not res:return None
        raw=lock(access(h,res))
        return ctypes.string_at(raw,size(h,res))if raw else None
    groups=[]
    @cb_t
    def cb(_m,_t,n,_p):
        groups.append(read_resource(n,14))
        return False
    try:
        enum(h,14,cb,0)
        if not groups or not groups[0]:return False
        group=groups[0]
        _,kind,n=struct.unpack_from('<HHH',group)
        if kind!=1 or not 1<=n<=100:return False
        header=bytearray(group[:6]);images=bytearray()
        for i in range(n):
            start=6+i*14
            index=struct.unpack_from('<H',group,start+12)[0]
            data=read_resource(index,3)
            if not data:return False
            header+=group[start:start+8]+struct.pack('<II',len(data),6+n*16+len(images))
            images+=data
        dest.write_bytes(header+images)
        return True
    finally:free(h)
def build(exe:Path,msi:Path,version:str):
    if not (exe.is_file()and exe.suffix.lower()=='.exe') or msi.suffix.lower()!='.msi':
        raise ValueError('Expected an EXE source and an MSI destination.')
    with exe.open('rb')as stream:
        assert stream.read(2)==b'MZ'
        stream.seek(60);header=struct.unpack('<I',stream.read(4))[0]
        stream.seek(header);assert stream.read(6)==b'PE\x00\x00\x64\x86','Expected PE x64'
    sv=tuple(map(int,version.split('.')))
    assert len(sv)==3 and all(0<=a<=b for a,b in zip(sv,(255,255,65535)))
    product='{'+str(uuid.uuid5(uuid.UUID(UPGRADE),version+':'+digest(exe))).upper()+'}'
    with tempfile.TemporaryDirectory(prefix='build-',dir=BASE)as scratch:
        tmp=Path(scratch)
        out=tmp/'Raghed.msi';cab=tmp/'payload.cab';icon=tmp/'signal.ico'
        has_icon=embedded_ico(exe,icon)
        db=m.init_database(str(out),schema,NAME,product,version,'Raghed - Apres les cours')
        si=db.GetSummaryInformation(8)
        si.SetProperty(m.PID_TEMPLATE,'x64;1033')
        si.SetProperty(m.PID_PAGECOUNT,500)
        si.SetProperty(m.PID_WORDCOUNT,10) # compressed + install without elevated privileges
        si.SetProperty(m.PID_COMMENTS,'Installation hors ligne pour le compte utilisateur courant.')
        si.Persist();del si
        def add(table,*rows):m.add_data(db,table,list(rows))
        add('Property',('UpgradeCode',UPGRADE),('INSTALLLEVEL','1'),('LIMITUI','1'),('ARPNOMODIFY','1'),
            ('SecureCustomProperties','OLDERRAGHED;NEWERRAGHED'),
            ('ARPCOMMENTS','Aventure de Raghed sur le campus de Bizerte. Installation locale.'))
        if has_icon:
            add('Icon',('Signal.ico',m.Binary(str(icon))))
            add('Property',('ARPPRODUCTICON','Signal.ico'))
        # By design ALLUSERS is absent. The per-user context also resolves ProgramMenuFolder.
        add('LaunchCondition',('NOT ALLUSERS','Installation individuelle uniquement.'),
            ('VersionNT64','Windows x64 requis.'),
            ('Installed OR NOT NEWERRAGHED','Une version plus recente de Raghed - Apres les cours est deja installee.'))
        add('Upgrade',(UPGRADE,None,version,None,512,None,'OLDERRAGHED'),
            (UPGRADE,version,None,None,2,None,'NEWERRAGHED'))
        add('Directory',('TARGETDIR',None,'SourceDir'),('LocalAppDataFolder','TARGETDIR','.'),
            ('AppsRoot','LocalAppDataFolder','Programs'),('SignalDir','AppsRoot','RAGHED~1|Raghed - Apres les cours'),
            ('ProgramMenuFolder','TARGETDIR','.'))
        add('Feature',('Campus',None,NAME,'Aventure de Raghed sur le campus de Bizerte.',1,1,'SignalDir',0))
        add('Component',('Program',COMPONENT,'SignalDir',260,None,'UserMarker')) # 64-bit, HKCU keypath
        add('FeatureComponents',('Campus','Program'))
        add('Registry',('UserMarker',1,r'Software\Raghed - Apres les cours','InstallPath','[SignalDir]','Program'))
        add('File',('SignalBinary','Program','RAGHED~1.EXE|'+FILENAME,exe.stat().st_size,None,None,512,1))
        add('Shortcut',('SignalMenu','ProgramMenuFolder','RAGHED~1|Raghed - Apres les cours','Program','[#SignalBinary]',None,
            'Aventure de Raghed sur le campus de Bizerte',None,None,None,1,'SignalDir'))
        add('RemoveFile',('EmptyFolder','Program',None,'SignalDir',2))
        # Standard Windows Installer actions only. Remove old product within transaction.
        actions=set(('FindRelatedProducts CostInitialize FileCost CostFinalize InstallValidate InstallInitialize '
            'ProcessComponents UnpublishFeatures RemoveRegistryValues RemoveShortcuts RemoveFiles RemoveFolders '
            'InstallFiles CreateShortcuts WriteRegistryValues RegisterUser RegisterProduct PublishFeatures '
            'PublishProduct InstallFinalize').split())
        add('InstallExecuteSequence',*[q for q in sequence.InstallExecuteSequence if q[0] in actions],
            ('LaunchConditions',None,300),('RemoveExistingProducts','OLDERRAGHED AND NOT Installed',1501))
        add('AdminExecuteSequence',*sequence.AdminExecuteSequence)
        add('AdminUISequence',*[q for q in sequence.AdminUISequence if q[2]>0])
        add('InstallUISequence',('ExecuteAction',None,1300))
        add('ActionText',('InstallFiles','Copie de Raghed - Apres les cours','[1]'),('CreateShortcuts','Ajout au menu Démarrer',None),
            ('RemoveFiles','Suppression des fichiers','[1]'),('RemoveShortcuts','Retrait du menu Démarrer',None))
        m.FCICreate(str(cab),[(str(exe),'SignalBinary')])
        add('Media',(1,1,None,'#payload.cab',None,None))
        m.add_stream(db,'payload.cab',str(cab))
        db.Commit();db.Close();del db
        os.replace(out,msi)
        print('Package',msi,msi.stat().st_size,'bytes, icon:',has_icon,'product:',product,flush=True)
def verify(exe:Path,msi:Path):
    db=m.OpenDatabase(str(msi),m.MSIDBOPEN_READONLY)
    def query(sql):
        v=db.OpenView(sql);v.Execute(None);items=[]
        while True:
            row=v.Fetch()
            if row is None:break
            items.append(tuple(row.GetString(j+1) for j in range(row.GetFieldCount())))
        v.Close()
        return items
    props=dict(query('SELECT Property,Value FROM Property'))
    assert 'ALLUSERS'not in props and props['ProductName']==NAME
    assert db.GetSummaryInformation(0).GetProperty(m.PID_WORDCOUNT)==10
    assert query("SELECT Name FROM _Streams WHERE Name='payload.cab'")
    assert not query("SELECT Action FROM CustomAction")
    assert query('SELECT Directory_,Target FROM Shortcut')==[('ProgramMenuFolder','[#SignalBinary]')]
    assert query('SELECT File FROM File')==[('SignalBinary',)]
    db.Close();del db
    out=Path(tempfile.mkdtemp(prefix='verify-',dir=BASE))
    extracted=out/'image';extracted.mkdir()
    log=out/'admin.log'
    # Administrative image only. No /i, no /x, no application execution.
    cmd=[str(Path(os.environ['SystemRoot'])/'System32'/'msiexec.exe'),'/a',str(msi),'/qn','/norestart',
        'TARGETDIR='+str(extracted),'/L*v',str(log)]
    print('Extracting to',extracted,flush=True)
    result=subprocess.run(cmd,cwd=out,timeout=240)
    if result.returncode!=0:raise SystemExit(f'Administrative extraction failed ({result.returncode}). Check {log}')
    candidates=list(extracted.rglob(FILENAME))
    assert len(candidates)==1 and candidates[0].resolve().is_relative_to(extracted),candidates
    assert digest(candidates[0])==digest(exe),'Extracted payload SHA256 mismatch'
    record=dict(msi=str(msi),msi_sha256=digest(msi),source=str(exe),extracted=str(candidates[0]),exe_sha256=digest(exe),return_code=result.returncode)
    (out/'verified.json').write_text(json.dumps(record,indent=2),encoding='utf8')
    print(json.dumps(record,indent=2))
if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--exe',type=Path,default=EXE)
    parser.add_argument('--msi',type=Path,default=MSI)
    parser.add_argument('--version',default='1.1.0')
    mode=parser.add_mutually_exclusive_group()
    mode.add_argument('--verify',action='store_true')
    mode.add_argument('--check-only',action='store_true')
    args=parser.parse_args()
    exe=args.exe.resolve();msi=args.msi.resolve()
    if not args.check_only:build(exe,msi,args.version)
    if args.verify or args.check_only:verify(exe,msi)

