"""Capture and replay Neris' shader-driven mantle on the baked actor.

The standard study records final bone matrices. The mantle also moves in
bind space. This optional local QA entry samples the two actual instance
parameters without changing the study, gameplay, or the render settings.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import struct

import numpy as np

import horizon
import pipeline
import neris_check as ck

# The generated entry lives only as long as this run. Main owns the events.
OBSERVER = r'''
local opt = require "Game.Options"
local tag = assert(opt.prefix or opt.riding)
assert(tag:match("^%w+$"))
local wind = File(opt.root.."/.cache/verdant/"..tag..".billow",FILE_WRITE)
assert(wind:IsOpen())
local function trace(name,n,h)
    local pos = h.actor.worldPosition
    wind:WriteLine(string.format("%s %d %.9g %.9g %.9g %.9g %.9g",
        name,n,h.ripple,h.wake,pos.x,pos.y,pos.z))
end
if opt.study then
    local Study = require "_proc.HeroStudy"
    local sample = Study.sample
    function Study:sample()
        local previous = self.recorded
        sample(self)
        if self.recorded > previous then
            trace(self.card[1],self.age,self.hero)
        end
    end
else
    assert(opt.riding and opt.route=="express")
    local Session = require "Game.Session"
    local after = Session.after
    local riding = 0
    function Session:after(dt)
        after(self,dt)
        if self.player.riding and not self.exiting then
            riding = riding+1
            trace("Saddle",riding,self.hero)
        end
    end
end
require "main"
local close = Stop
function Stop()
    wind:Close()
    close()
end
'''

CACHE = horizon.CACHE
MODES = ("cycle", "turn", "trail", "light", "ride")


def local_tag(tag):
    if not re.fullmatch('[A-Za-z0-9]{2,64}',tag):
        raise ValueError("Expected a fresh alphanumeric capture name")
    return CACHE / tag


def shader_id():
    shader = horizon.ROOT / 'assets/Shaders/BLGL/Neris.shader'
    # Keep the uniforms and drape helper in the fingerprint, not fragment-only helpers.
    code = shader.read_text('utf8')
    end = code.index('\n}\n\n', code.index('void vertex()')) + 4
    return hashlib.sha256(code[:end].encode()).hexdigest()


def capture(tag, mode, width):
    path = local_tag(tag)
    horizon.verify()
    if mode not in MODES or width % 16 or width <= 0:
        raise ValueError((mode,width))
    if mode == 'ride' and width != 1920:
        raise ValueError('Use the standard 1080p gameplay entry for riding')
    CACHE.mkdir(exist_ok=True,parents=True)
    if CACHE.resolve()!=CACHE or any(CACHE.glob(tag+'.*')) or any(CACHE.glob(tag+'_*')) or any(CACHE.glob(tag+'-*')):
        raise FileExistsError(tag)
    source = pipeline.source_key()
    prefix = path.as_posix()
    if mode == 'ride':
        args = ['-vh-route=express','-vh-riding='+tag,'-vh-hud','-vh-proof='+prefix]
    else:
        args = ['-vh-study='+mode,'-vh-prefix='+tag,'-vh-clean','-vh-camera=1']
    entry = path.with_suffix('.lua')
    code = OBSERVER.encode('utf8')
    with entry.open('xb') as stream:
        stream.write(code)
    try:
        assert entry.read_bytes()==code
        horizon.run(entry.relative_to(horizon.ROOT).as_posix(),tag,args,width,width*9//16,limit=300,fit_client=True)
    finally:
        if entry.is_file() and entry.resolve()==entry and entry.read_bytes()==code:
            entry.unlink()
    assert source==pipeline.source_key(), 'Project changed during capture'
    notes = path.with_suffix('.txt').read_text('utf8')
    horizon.check_capture_log(path.with_suffix('.log'),notes)
    assert 'VH/EXIT after final present' in notes
    assert re.search(rf"^VH/VIEW {width}(?:\.0)?x{width*9//16}(?:\.0)?$",notes,re.M)
    receipt = re.search(r'VH/(RIDING|CONTACT) frames=(\d+)',notes)
    samples = path.with_suffix('.billow').read_text('utf8').splitlines()
    assert receipt and int(receipt[2])==len(samples)>0,(receipt,len(samples))
    assert path.with_suffix('.joints').stat().st_size>119*48*len(samples)
    if mode=='ride':
        assert 'dismounted=true' in notes and (CACHE/(tag+'_4.png')).is_file()
    else:
        shots = re.findall(r'VH/STUDY (\w+) VH/NERIS',notes)
        assert 'VH/ALBUM complete='+str(len(shots)) in notes and len(shots)==len(set(shots))>0
        for label in shots:
            with (CACHE/(tag+'_'+label+'.png')).open('rb') as f:
                assert struct.unpack('>II',f.read(24)[16:24])==(width,width*9//16)
    print('VH/DRAPE',tag,mode,len(samples),'samples',source)



def pairs(tag):
    """Require the wind record to match the name, index and actor root of every pose."""
    path = local_tag(tag)
    raw = path.with_suffix('.joints').read_bytes()
    count = int.from_bytes(raw[:4],'little')
    assert count in (119,142)
    *ids, frames = raw[4:].split(b'\0',count)
    names = [word.decode() for word in ids]
    assert names[0]=='Root'
    data = []
    pos = 0
    errors = []
    for line in path.with_suffix('.billow').read_text('utf8').splitlines():
        pose, age, angle, wake, x, y, z = line.split()
        end = frames.index(b'\0',pos)
        assert pose==frames[pos:end].decode() and int(age)==struct.unpack_from('<I',frames,end+1)[0]
        mat = np.frombuffer(frames, '<f4', count=count*12, offset=end+5).reshape(count,3,4)
        assert np.isfinite(mat).all()
        errors.append(float(np.linalg.norm(mat[0,:,3]-np.array([x,y,z],np.float32))))
        pos = end+5+count*48
        data.append((pose,int(age),mat,np.float32(angle),np.float32(wake)))
    assert data and len(frames)==pos and max(errors)<.0001, (tag,len(data),len(frames)-pos,max(errors))
    return names,data,max(errors)*1000


def wind_skin(g,vertices):
    """Evaluate the bind-space offsets from Neris.shader before bone rotation."""
    if shader_id()!='5c518a89c76037c07b8954f6cdff5faf19a79bbdf989e6c4e052012c83bf6fc3':
        raise ValueError('Recheck the mantle formula against the new vertex shader')
    index=ck.cKDTree(g.p).query(vertices['p'])[1]
    assert np.array_equal(g.cape[index], (vertices['c'][:,1]>25)&(vertices['p'][:,1]<1.25))
    order=ck.cKDTree(vertices['p']).query(g.p[g.cape])[1]
    weights=vertices['w'][order]
    bones=vertices['b'][order]
    x,y=vertices['p'][order,:2].T
    d=1.25-y
    u=x/(.168+.206*d)
    def smoothstep(a,b,s):
        f=np.clip((s-a)/(b-a),0.,1.)
        return f*f*(3.-2.*f)
    softness=smoothstep(.012,.21,d)*(.47+.45*smoothstep(.56,.92,y))

    def deform(mat,phase,wake):
        wave=np.sin(11.*d-phase+2.4*u)
        stem=10.7*u+.98*np.sin(5.6*d+1.68*u)+(.48+1.08*wake)*wave*d
        ridge=np.cos(stem)+.22*np.sin(1.51*stem+4.5*d)
        roll=(.006+.038*wake)*d*(wave+.31*np.sin(16.*d-1.23*phase-3.*u))
        dx=-softness*(.05-.017*wake+.025*d*wave)*x
        dz=-softness*(.009+(.009+.006*d)*ridge+roll)
        dx=np.floor(dx*16384.+.5)/16384.
        dz=np.floor(dz*16384.+.5)/16384.
        rotation=np.einsum('ij,ijab->iab',weights,mat[bones,:,:3])
        return rotation[:,:,0]*dx[:,None]+rotation[:,:,2]*dz[:,None]
    return deform


def inspect_frames(tag):
    names,frames,root_mm=pairs(tag)
    g,skin,tests,v,_,_=ck.prepare(names[:119])
    drape=wind_skin(g,v)
    # All free vs leg edges, and arms below the sewn shoulder vs both sides.
    checks=[test for test in tests if test[0]=='cape']
    checks+=ck.surface_pairs(g,[('forearm',g.arms&(g.p[:,1]<1.11),g.cape)])
    checks+=ck.surface_pairs(g,[('self',g.cape,g.cape)])[:1]
    # Both gloves include the small webs between the scanned finger tips
    # and the rolled cuff. Test every non-adjacent edge against the same hand.
    for side,sign in [('left',-1.),('right',1.)]:
        hand=(g.p[:,0]*sign>.306)&(g.p[:,1]<1.041)
        checks+=ck.surface_pairs(g,[(side+'_hand',hand,hand)])[:1]
    if len(names)>119:
        bones,animal,links,rest,tris,_=ck.mount_model()
        assert bones==names[119:]
        aboard=ck.ride_checks(g,animal,tris)
    results={}
    for name,index,mat,phase,wake in frames:
        # Bring both meshes close to the origin for millimetre measurements.
        pose=mat.copy()
        pose[:,:,3]-=mat[0,:,3]
        shift=drape(pose[:119],phase,wake)
        p=skin(pose[:119])
        p[g.cape]+=shift
        assert np.isfinite(p).all()
        active={k for k,t,e in checks if ck.crosses(p,t,e).any()}
        if len(names)>119:
            mount=pose[119:]
            surface=np.einsum('nij,nj->ni',mount[links,:,:3],rest)+mount[links,:,3]
            body,outfit=aboard(p,surface)
            if body:
                active.add('rider_mount')
            if outfit:
                active.add('cloth_mount')
        group=results.setdefault(name,dict(frames=0,peak_mm=0.,contacts={}))
        group['frames']+=1
        group['peak_mm']=max(group['peak_mm'],round(float(np.linalg.norm(shift,axis=1).max())*1000,3))
        for k in sorted(active):
            entry=group['contacts'].setdefault(k,dict(count=0,first=index))
            entry['count']+=1
            entry['last']=index
    path=local_tag(tag)
    return dict(tag=tag,frames=len(frames),max_origin_error_mm=round(root_mm,5),
                matrices_sha256=ck.digest(path.with_suffix('.joints')),
                parameters_sha256=ck.digest(path.with_suffix('.billow')),
                vertex_sha256=shader_id(),poses=results)


def check(tags):
    assert tags and len(set(tags))==len(tags)
    data=[inspect_frames(tag) for tag in tags]
    result=dict(method='CPU replay of the vertex displacement, recorded billow and joint transforms. Edges vs triangles, in both directions. No pixel or GPU readback implied.',
                coverage='Loose mantle below 1.086 m vs legs, mantle vs arms below 1.11 m, non-neighbouring triangles within the mantle and within each gloved hand including wrist (side*x > .306, y < 1.041). Mounted route also tests lower body and clothing against mount. Distances in metres in bind pose. No extrapolation to other inputs.',
                total=sum(s['frames'] for s in data),runs=data)
    for label in ['cape','forearm','self','rider_mount','cloth_mount','left_hand','right_hand']:
        count=sum(q['contacts'].get(label,{}).get('count',0) for s in data for q in s['poses'].values())
        result[label+'_frames']=count
    return result


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    commands=parser.add_subparsers(dest='action',required=True)
    shoot=commands.add_parser('capture')
    shoot.add_argument('tag')
    shoot.add_argument('mode',choices=MODES)
    shoot.add_argument('--width',type=int,default=1920)
    commands.add_parser('check').add_argument('tags',nargs='+')
    opts=parser.parse_args()
    if opts.action=='capture':
        capture(opts.tag,opts.mode,opts.width)
    else:
        print(json.dumps(check(opts.tags),indent=2))
