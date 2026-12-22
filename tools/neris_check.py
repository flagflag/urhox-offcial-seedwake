"""Continuous cloth/pose check. Run after tools/neris.py cycle --tag NAME.

Use the actual post-render matrices of the actor from Main.xml. Test triangle
crossings in both directions on exposed garment regions. The sewn areas where
the source is already one surface are intentionally outside these tests.
Pass the optional turn, ride and trail tags after the cycle tag to include
both heading sweeps, paired mounted movement and the moving footfall test.
"""
import json
import re
import struct
import sys
from pathlib import Path

import numpy as np
from numba import njit
from scipy.spatial import cKDTree
from scipy.spatial.transform import Rotation

import horizon
from filmcheck import digest

sys.path.insert(0, str(horizon.ROOT / 'scripts/_proc/atelier'))
from Scan import Scan, surfaces, textures
from Transfer import vertex


def recording(path,extra=0):
    raw=path.read_bytes()
    offset=0
    def uint():
        nonlocal offset
        offset+=4
        return int.from_bytes(raw[offset-4:offset], 'little')
    def word():
        nonlocal offset
        end=raw.index(0,offset)
        name=raw[offset:end].decode()
        offset=end+1
        return name
    count=uint()
    names=[word() for _ in range(count)]
    slots={}
    while offset < len(raw):
        name,index=word(),uint()
        frame=np.frombuffer(raw, '<f4', count=12*count, offset=offset).reshape(count,3,4)
        assert np.isfinite(frame).all() and index==len(slots.setdefault(name,{}))+1
        slots[name][index]=frame
        offset+=count*48
    assert offset==len(raw) and count==119+extra and len(set(names[:119]))==119 and len(set(names[119:]))==extra
    return names,slots


@njit
def skinned(orig,skin,pose):
    p=np.zeros((len(orig),3),np.float32)
    for i in range(len(p)):
        for j in range(4):
            k=skin[i,j]
            for axis in range(3):
                p[i,axis]+=orig[i,j,0]*pose[k,axis,0]+orig[i,j,1]*pose[k,axis,1]+orig[i,j,2]*pose[k,axis,2]+orig[i,j,3]*pose[k,axis,3]
    return p
@njit
def crosses(p,tri,lines):
    # Binary acceleration hierarchy in rest-space order, refitted on CPU
    # to the deformed surface, including the motion of every simulated bone.
    n=1
    while n<len(tri):n*=2
    bounds=np.empty((n*2,6),'f4')
    for i in range(n):
        for a in range(3):
            if i>=len(tri):
                bounds[n+i,a]=99999.
                bounds[n+i,3+a]=-99999.
            else:
                x=p[tri[i,0],a];y=p[tri[i,1],a];z=p[tri[i,2],a]
                bounds[n+i,a]=min(x,y,z)
                bounds[n+i,3+a]=max(x,y,z)
    for i in range(n-1,0,-1):
        for a in range(3):
            bounds[i,a]=min(bounds[2*i,a],bounds[2*i+1,a])
            bounds[i,3+a]=max(bounds[2*i,3+a],bounds[2*i+1,3+a])
    work=np.empty(48,np.int32)
    hits=np.zeros(len(lines),np.int32)
    low=np.empty(3,np.float32)
    high=np.empty(3,np.float32)
    for k in range(len(lines)):
        a,b=lines[k]
        for axis in range(3):
            low[axis]=min(p[a,axis],p[b,axis])
            high[axis]=max(p[a,axis],p[b,axis])
        work[0]=1
        cnt=1
        while cnt>0:
            cnt-=1
            node=work[cnt]
            if low[0]>bounds[node,3] or low[1]>bounds[node,4] or low[2]>bounds[node,5] or high[0]<bounds[node,0] or high[1]<bounds[node,1] or high[2]<bounds[node,2]:continue
            if node<n:
                work[cnt]=node*2
                work[cnt+1]=node*2+1
                cnt+=2
                continue
            i=node-n
            if i>=len(tri):continue
            t,u,v=tri[i]
            if a==t or a==u or a==v or b==t or b==u or b==v:continue
            x,y,z=p[b,0]-p[a,0],p[b,1]-p[a,1],p[b,2]-p[a,2]
            qx,qy,qz=p[a,0]-p[t,0],p[a,1]-p[t,1],p[a,2]-p[t,2]
            ux,uy,uz=p[u,0]-p[t,0],p[u,1]-p[t,1],p[u,2]-p[t,2]
            vx,vy,vz=p[v,0]-p[t,0],p[v,1]-p[t,1],p[v,2]-p[t,2]
            tx,ty,tz=y*vz-z*vy,z*vx-x*vz,x*vy-y*vx
            det=ux*tx+uy*ty+uz*tz
            if abs(det)<1.e-12: continue
            r=(qx*tx+qy*ty+qz*tz)/det
            if r<0 or r>1: continue
            hx,hy,hz=qy*uz-qz*uy,qz*ux-qx*uz,qx*uy-qy*ux
            s=(x*hx+y*hy+z*hz)/det
            if s<0 or s+r>1: continue
            fraction=(vx*hx+vy*hy+vz*hz)/det
            if 0.0001<fraction<.9999:
                hits[k]=i+1
                break
    return hits

def published_mesh(g,names):
    """Read the specific UMD2 layout written by Diver.lua, never a stale Blender cache."""
    buf=(horizon.ROOT/'assets/Models/Neris.mdl').read_bytes()
    at=0
    def read(fmt):
        nonlocal at
        row=struct.unpack_from('<'+fmt,buf,at)
        at+=struct.calcsize('<'+fmt)
        return row

    # One non-morphing, interleaved buffer (stride 72) and one 16-bit index buffer.
    magic,buffers,count,elements=read('4s3I')
    assert (magic,buffers,elements)==(b'UMD2',1,7) and count==34019
    assert read('9I')==(3,0x103,0x506,0x402,0x304,0x604,0x705,0,0)
    vertices=np.frombuffer(buf,dtype=vertex,count=count,offset=at)
    at+=count*vertex.itemsize
    buffers,indices,width=read('3I')
    assert buffers==1 and indices==3*len(g.tri) and width==2
    triangles=np.frombuffer(buf,'<u2',count=indices,offset=at).reshape(-1,3)
    assert triangles.max()<len(vertices)
    at+=indices*width
    counts={}
    assert read('I')==(len(surfaces),)
    for part in surfaces:
        remap,lods,depth,primitive,vb,ib,start,size=read('IIf5I')
        assert (remap,lods,depth,primitive,vb,ib)==(0,1,0.,0,0,0)
        assert size>0 and size%3==0 and start==sum(counts.values())*3
        counts[part]=size//3
    assert sum(counts.values())==len(g.tri)
    assert read('2I')==(0,len(names))  # No morph targets, then the full skeleton.
    rest=np.empty((len(names),3),np.float32)
    inverse=np.empty((len(names),3,4),np.float32)
    for j,name in enumerate(names):
        end=buf.index(b'\0',at)
        assert buf[at:end].decode('utf8')==name
        at=end+1
        parent,*trs=read('I10f')
        assert (j==parent==0 or parent<j) and trs[3:]==[1.,0.,0.,0.,1.,1.,1.]
        rest[j]=trs[:3]
        if j: rest[j]+=rest[parent]
        inverse[j]=np.asarray(read('12f')).reshape(3,4)
        flags,=read('B')
        assert flags==2 and np.isfinite(read('6f')).all()
    assert np.array_equal(inverse[:,:,:3],np.broadcast_to(np.eye(3),inverse[:,:,:3].shape))
    error=float(np.max(abs(rest+inverse[:,:,3])))
    assert error<1.e-6
    scene=(horizon.ROOT/'assets/Scenes/Main.xml').read_text('utf-8-sig')
    materials='Material;'+';'.join('Materials/'+key+'.xml' for key in surfaces)
    assert materials in scene and 'Model;Models/Neris.mdl' in scene
    # Compare every corner including its UV seam and directed winding. A cyclic
    # permutation of triangle corners is allowed, a change of winding is not.
    def winding(corners):
        first=corners.argmin(1)
        ordered=np.take_along_axis(corners,(first[:,None]+np.arange(3))%3,axis=1)
        return ordered[np.lexsort(ordered.T)]
    src=np.column_stack((g.pos,g.uv))
    dst=np.column_stack((vertices['p'],vertices['uv']))
    distance,ref=cKDTree(src).query(dst)
    assert distance.max()<2.e-6
    _,unique=np.unique(src,axis=0,return_inverse=True)
    unique=unique.reshape(-1)
    assert np.array_equal(winding(unique[g.tri]),winding(unique[ref[triangles]]))
    dot=(vertices['n']*g.normal[ref]).sum(1)
    assert dot.min()>.9998
    tangents=vertices['t']
    assert np.allclose(np.linalg.norm(tangents[:,:3],axis=1),1.,atol=1.e-4)
    w=vertices['w']
    assert np.min(w)>=0 and vertices['b'].max()<len(names)
    delta=float(np.max(abs(w.sum(1)-1.)))
    assert delta<1.e-5
    summary=dict(vertices=len(vertices),triangles=len(triangles),bones=len(names),
                 multiple_weights=int(np.sum((w>.0001).sum(1)>1)),
                 min_y=float(vertices['p'][:,1].min()),max_y=float(vertices['p'][:,1].max()),
                 max_position_uv_error=float(distance.max()),min_normal_dot=float(dot.min()),
                 max_weight_sum_error=delta,max_inverse_bind_error_m=error,winding_matches=True,
                 materials=list(counts),binding='Published UMD2 vertices, indices, bone names and inverse bind transforms')
    return vertices,inverse,counts,summary


def published_maps(g,counts):
    """Evaluate the shipped 8-bit texture channels on covered pixels, excluding padding."""
    from PIL import Image
    from Surfaces import atlas,region
    cols=textures/'BaseColor.png'
    with Image.open(cols) as im:
        assert im.mode=='RGBA' and im.getchannel('A').getextrema()==(255,255)
        assert np.array_equal(np.asarray(im)[:,:,:3],g.rgb)
    hashes={f.name:digest(f) for f in (cols,textures/'ORM.png',textures/'Normal.png')}
    with Image.open(textures/'ORM.png') as im:
        orm=np.asarray(im)
    with Image.open(textures/'Normal.png') as im:
        norm=np.asarray(im)
    n=4096
    assert orm.shape==norm.shape==(n,n,4) and orm.dtype==norm.dtype==np.uint8
    ids,w=atlas(g.uv,g.tri,n)
    labels=np.full(ids.shape,255,np.uint8)
    for top in range(0,n,128):
        rows=slice(top,top+128)
        mask=ids[rows]>=0
        uv=w[rows][mask]
        weights=np.column_stack((1.-uv.sum(1),uv))
        corners=g.pos[g.tri[ids[rows][mask]]]
        xyz=np.einsum('ijk,ij->ik',corners,weights)
        labels[rows][mask]=region(xyz,g.rgb[rows][mask].astype('f4'))[0]
    del w,ids
    stats={}
    for i,name in enumerate(surfaces):
        used=labels==i
        values=orm[used]
        rough=np.percentile(values[:,1],[5,50,95])/255.
        stats[name]=dict(pixels=int(used.sum()),triangles=counts[name],
                         roughness_p05_p50_p95=np.round(rough,4).tolist(),
                         metallic_median=round(float(np.median(values[:,2]))/255.,4))
    for key,(low,high) in zip(surfaces,((.48,.58),(.51,.58),(.78,.90),(.28,.38),(.55,.70))):
        assert low<=stats[key]['roughness_p05_p50_p95'][1]<=high
    # M6: the short locks used to reflect like skin, even when the median of
    # the hair slot looked correct. Check the shipped signal on both sides.
    u,v=(g.uv[g.tri].mean(1)*n).astype(int).clip(0,n-1).T
    hair=norm[v,u,2]<128
    x,y,z=g.pos[g.tri].mean(1).T
    cheek=(np.abs(x)<.041)&(y>1.446)&(y<1.56)&(z>.092)
    jaw=(np.abs(x)<.041)&(y>1.408)&(y<1.44)&(z>.055)
    assert not hair[cheek|jaw|(y<1.133)].any() and hair[y>1.661].all()
    hairline=(labels[v,u]==1)&(y>1.55)&(y<1.581)&(z>.094)
    shoulder=(labels[v,u]==1)&(y>1.37)&(y<1.407)&(z>.025)&(z<.07)
    recess=(x>.050)&(x<.059)&(y>1.446)&(y<1.468)&(z>.033)&(z<.051)
    recess&=g.rgb[v,u].max(1)<25
    assert recess.any() and hair[recess].all(), 'Break in the dark lock just below the ear piece'
    for side in (-1,1):
        dist=np.linalg.norm(g.p-[side*.057,1.512,.130],axis=1)
        locks=(dist[g.faces]<.011).all(1)
        assert locks.any() and hair[locks].all(), 'Skin pigment on temple lock'
        part=(x-side*.036)**2+(y-1.574)**2+(z-.136)**2
        inner=(part<.0052**2)&(z>.132)
        assert inner.any() and hair[inner].all(), 'Broken inner edge of forehead lock'
        roots=hairline&(x*side>.041)&(x*side<.063)
        assert roots.any() and hair[roots].all(), 'Break in groom at temple roots'
        turn=shoulder&(x*side>.048)&(x*side<.118)
        assert turn.any() and hair[turn].all(), 'Material seam across the plait at the collar'
    fibre=orm[(labels==1)&(norm[:,:,2]<32)]
    assert np.ptp(np.percentile(fibre[:,1],[5,95]))>38, 'Uniform plastic highlight'
    assert np.corrcoef(fibre[:,0],fibre[:,1])[0,1]<-.45, 'Groom and gloss do not align'
    assert norm[:,:,3][labels==5].max()>200 and np.ptp(norm[:,:,0])>5 and orm[:,:,3][labels==3].max()>170
    pin=orm[(labels==5)&(norm[:,:,3]>192)]
    assert .01<np.mean(pin[:,3]>93)<.25, 'Missing or flooded tide light'
    assert .09<np.mean(pin[:,2]>145)<.75, 'Missing contrast between brass and enamel'
    return stats,hashes


def prepare(n):
    g=Scan()
    g.anatomy()
    a,inverse,counts,summary=published_mesh(g,n)
    error,order=cKDTree(a['p']).query(g.p)
    assert error.max()<1.e-6
    b=a['b'][order].copy()
    w=a['w'][order].copy()
    # Bind rotations were checked to be identity. Read translations directly from
    # the inverse matrices in the player resource, in the runtime's bone order.
    local=g.p[:,None,:]+inverse[b,:,3]
    hom=np.dstack((local,np.ones((*local.shape[:2],1),'f4')))*w[:,:,None]
    y=g.p[:,1]
    locks=(np.array([key.startswith('Plait') for key in n])[b]*w).sum(1)
    braid=(locks>.44)&(y<1.224)
    cloth=g.cape|g.apron|g.back|g.arms
    legs=(y<.872)&~cloth
    torso=(y>1.096)&(y<1.282)&(locks<.075)&~cloth
    # Deliberately omit the sewn seam above the waistband. Compare both
    # moving surfaces to the adjacent body in both directions.
    sets=[('cape',g.cape&(y<1.086),legs),('apron',g.apron,legs),('locks',braid,torso),
          ('hand_head',g.arms&(y<1.106),y>1.389)]
    return g,lambda m:skinned(hom,b,m),surface_pairs(g,sets),a,counts,summary


def surface_pairs(g,sets):
    tests=[]
    for name,A,B in sets:
        for a0,b0 in ((A,B),(B,A)):
            lines=g.edges[a0[g.edges].all(axis=1)]
            tri=g.faces[b0[g.faces].all(axis=1)]
            idx=cKDTree(g.p[tri].mean(axis=1)).indices
            tests.append((name,tri[idx].copy(),lines.copy()))
    return tests


def stance_speed(names,run,speed,moving=False):
    """Ankle velocity during mid-stance: in-place estimate or measured on the trail."""
    # Skip the incoming blend, then measure the central 36 cm of the backward
    # pass. Exclude recovery and toe-off, where the boot rotates about the toe.
    frames=np.stack(list(run.values()))[96 if moving else 18:].astype(float)
    back=frames[:,0,:,:3].transpose(0,2,1)
    if moving:
        root_speed=np.linalg.norm(np.diff(frames[:,0,[0,2],3],axis=0),axis=1)*60.
        assert np.allclose(root_speed,speed,atol=.005), (speed,root_speed.min(),root_speed.max())
    errors=[]
    for side in 'LR':
        ankle=frames[:,names.index('Ankle'+side),:,3]
        delta=ankle-frames[:,0,:,3]
        local=np.einsum('nij,nj->ni',back,delta)
        midpoint=(local[:-1]+local[1:])*.5
        dz=np.diff(local[:,2])
        support=(abs(midpoint[:,2])<.18)&(midpoint[:,1]<.15)&(dz<0.)
        assert support.any(), ('missing mid-stance',side,speed)
        if moving:
            errors.extend(60.*np.linalg.norm(np.diff(ankle[:,[0,2]],axis=0)[support],axis=1))
        else:
            errors.extend(abs(speed+60.*dz[support]))
    return dict(speed_m_s=speed,samples=len(errors),mean_error_m_s=round(float(np.mean(errors)),5),
                peak_error_m_s=round(float(max(errors)),5))


@njit
def measure_edges(p, edges, base, minimum, maximum):
    for i,(a,b) in enumerate(edges):
        dx=p[a,0]-p[b,0]
        dy=p[a,1]-p[b,1]
        dz=p[a,2]-p[b,2]
        ratio=(dx*dx+dy*dy+dz*dz)**.5/base[i]
        minimum[i]=min(minimum[i],ratio)
        maximum[i]=max(maximum[i],ratio)


class Strain:
    """Localise distortion over the whole cycle. Folds naturally shorten
    some edges. The ratios locate outliers for review, not clipping tests."""
    def __init__(self,g,a):
        self.g=g
        edges=g.edges
        base=np.linalg.norm(g.p[edges[:,0]]-g.p[edges[:,1]],axis=1)
        assert np.min(base)>0.
        self.edges=edges
        self.base=base
        self.minimum=np.ones_like(self.base)
        self.maximum=np.ones_like(self.base)
        distance,points=cKDTree(g.p).query(a['p'])
        assert np.max(distance)<1.e-6
        full=np.zeros((len(points),119),np.float32)
        for j in range(4):
            np.add.at(full,(np.arange(len(points)),a['b'][:,j]),a['w'][:,j])
        _,order=np.unique(points,return_index=True)
        assert len(order)==len(g.p)
        self.extra=len(points)-len(order)
        self.gap=float(np.max(abs(full-full[order][points])))
        assert self.gap<1.e-6

    def observe(self,p):
        measure_edges(p,self.edges,self.base,self.minimum,self.maximum)

    def report(self):
        g=self.g
        x,y,z=g.p.T
        ax=abs(x)
        zones={
            'armpit':(ax>.082)&(ax<.240)&(y>1.177)&(y<1.349)&(z<.101)&~g.cape,
            'elbow':g.arms&(y>1.057)&(y<1.198),
            'fingers':g.arms&(y<.947)&(ax>.39),
            'hip':(ax<.195)&(y>.766)&(y<.970)&~(g.cape|g.apron|g.back),
            'knee':(y>.40)&(y<.56)&g.separate,
            'collar':(y>1.362)&(y<1.46)&(ax<.089)&(z>-.035),
            'braids':(ax<.122)&(z>.094)&(y<1.349)&(y>1.126),
            'face':(y>1.439)&(y<1.599)&(ax<.075)&(z>.088),
            'whole':np.ones(len(y),bool),
        }
        rows={}
        for name,region in zones.items():
            valid=region[self.edges].all(axis=1)&(self.base>=.004)
            hi,lo=self.maximum[valid],self.minimum[valid]
            delta=(hi-1.)*self.base[valid]*1000.
            rows[name]=dict(edges=len(hi),length_ratio_p01_min=round(float(np.percentile(lo,1)),4),
                            length_ratio_p99_max=round(float(np.percentile(hi,99)),4),
                            peak_extension_mm=round(float(delta.max()),3),
                            more_than_double=int((hi>2).sum()))
        return dict(method='Per-edge extrema over the 18 motions. Regions use A-pose coordinates in metres. Statistics cover edges >= 4 mm, excluding very short bevels. Not a collision threshold.',
                    all_edges=len(self.edges),duplicate_positions=self.extra,max_weight_gap=self.gap,zones=rows)


def check_heading(tag, names, skin, tests):
    """Catch axial twists invisible to point-only tests at arbitrary headings."""
    assert re.fullmatch('[A-Za-z0-9]+',tag)
    notes=(horizon.CACHE/(tag+'.txt')).read_text('utf-8')
    horizon.check_capture_log(horizon.CACHE/(tag+'.log'),notes)
    n,shots=recording(horizon.CACHE/(tag+'.joints'))
    assert n==names and set(shots)=={'Bearing','Track'}
    result={'sitting':tag}
    for card,run in shots.items():
        assert list(run)==list(range(1,301))
        m=np.array(list(run.values()))[:,:,:,:3]
        root=m[:,0]
        angle=np.degrees(np.unwrap(np.arctan2(root[:,0,2],root[:,2,2])))
        sweep=float(angle[-1]-angle[0])
        assert abs(sweep-360.)<.1
        def relative(a,b):
            r=m[:,names.index(a)].transpose(0,2,1)@m[:,names.index(b)]
            return round(float(np.degrees(Rotation.from_matrix(r).magnitude()).max()),3)
        pairs={}
        for k,x,y in [('ankle','Shin','Ankle'),('wrist','Fore','Hand'),('knee','Thigh','Shin')]:
            pairs[k]=[relative(x+v,y+v) for v in 'LR']
        assert max(pairs['ankle'])<55 and max(pairs['wrist'])<85 and max(pairs['knee'])<55, pairs
        for i,pose in run.items():
            p=skin(pose)
            for group,tri,lines in tests:
                assert not crosses(p,tri,lines).any(), (card,i,group)
        result[card]=dict(frames=len(run),sweep_degrees=round(sweep,2),max_relative_deg_LR=pairs,
                          crossing_frames=0)
    print('VH/TURN',result)
    return result


def mount_model():
    """Read the Strider's UMD2 bind matrices, including the articulated armour."""
    model=horizon.ROOT/'assets/Models/Strider.mdl'
    buf=model.read_bytes()
    magic,buffers,count,elements=struct.unpack_from('<4s3I',buf)
    assert (magic,buffers,elements)==(b'UMD2',1,7)
    assert struct.unpack_from('<9I',buf,16)==(3,0x103,0x506,0x402,0x304,0x604,0x705,0,0)
    vs=np.frombuffer(buf,dtype=vertex,count=count,offset=52)
    at=52+count*vertex.itemsize
    buffers,size,w=struct.unpack_from('<3I',buf,at)
    assert buffers==1 and w in (2,4)
    tris=np.frombuffer(buf,dtype='<u'+str(w),count=size,offset=at+12).reshape(-1,3).astype('i4')
    at+=12+size*w
    sections,=struct.unpack_from('<I',buf,at)
    at+=4
    for i in range(sections):
        assert struct.unpack_from('<6I',buf,at)==(0,1,0,0,0,0)
        at+=32
    morph,n=struct.unpack_from('<2I',buf,at)
    at+=8
    assert morph==0 and int(vs['b'].max())<n
    bones=[]
    inverse=np.empty((n,3,4),'f4')
    for j in range(n):
        k=buf.index(b'\0',at)
        bones.append(buf[at:k].decode('utf8'))
        at=k+1+44
        inverse[j]=np.frombuffer(buf,'<f4',count=12,offset=at).reshape(3,4)
        at+=48
        flags=buf[at]
        assert 0<=flags<=3
        at+=1+(4 if flags&1 else 0)+(24 if flags&2 else 0)
    assert bones[0]=='Hull' and 'Saddle' in bones
    assert np.allclose(inverse[:,:,:3]@inverse[:,:,:3].transpose(0,2,1),np.eye(3),atol=2.e-6)
    assert np.all(vs['w'][:,0]==1.)
    links=vs['b'][:,0]
    anchor=-np.einsum("nji,nj->ni",inverse[:,:,:3],inverse[:,:,3])
    local=np.einsum("nij,nj->ni",inverse[links,:,:3],vs['p'])+inverse[links,:,3]
    return bones,vs['p'],links,local,tris,anchor


def ride_checks(g,vertices,tris):
    """Bidirectional, in hull space. Keep the active boot tread and rigid controls."""
    outfit=g.cape|g.back|g.apron
    # Test all lower-body surfaces and the full skirts. Hands deliberately
    # surround the controls, and are tested against their contact axes below.
    body=~(outfit|g.arms)&(g.p[:,1]<1.24)
    incl=outfit|body
    def ordered(points,tri):
        return tri[cKDTree(points[tri].mean(1),leafsize=4).indices].copy()
    mt=ordered(vertices,tris)
    me=np.unique(np.sort(np.vstack((tris[:,[0,1]],tris[:,[1,2]],tris[:,[2,0]])),axis=1),axis=0)
    ht=ordered(g.p,g.faces[incl[g.faces].all(1)])
    he=g.edges[incl[g.edges].all(1)]
    count=len(g.p)
    he=he.astype('i4')
    ht=ht.astype('i4')
    mt+=count
    me+=count
    te=outfit[he].any(1)
    tt=outfit[ht].any(1)
    def measure(p,v):
        pts=np.concatenate((p,v))
        a=crosses(pts,mt,he)
        b=crosses(pts,ht,me)
        touched=np.unique(np.r_[te[a>0],tt[b[b>0]-1]])
        return (int(False in touched),int(True in touched))
    return measure


def riding(tag,names,g,skin,seated):
    """Compare the stationary animation and moving gameplay with the delivery MDLs."""
    assert re.fullmatch('[A-Za-z0-9]+',tag)
    cache=horizon.CACHE
    notes=(cache/(tag+'.txt')).read_text('utf-8')
    horizon.check_capture_log(cache/(tag+'.log'),notes)
    log=re.search(r'VH/RIDING frames=(\d+) peak=([\d.]+) dismounted=true',notes)
    bones,vertices,links,local,tris,anchor=mount_model()
    recorded,views=recording(cache/(tag+'.joints'),len(bones))
    assert recorded==names+bones
    route=views['Saddle']
    assert log and int(log[1])==len(route) and float(log[2])>16.
    assert 'mount VH/PILOT Saddle' in notes and 'dismount VH/PILOT Ground' in notes
    offset=anchor[bones.index('Saddle')]-anchor[0]-np.array([0,.873,0],'f4')
    measure=ride_checks(g,vertices,tris)
    result=dict(sitting=tag,peak_m_s=float(log[2]),dismounted=True,
                mount_sha256=digest(horizon.ROOT/'assets/Models/Strider.mdl'),
                sample='Every presentation on the express route while riding. 119 rider + 23 mount world matrices. Also check the complete in-place Saddle cycle against the stationary hull.',
                coverage='Bidirectional lower body and garments vs Strider triangles. Chest, head and arms excluded. Test grip sockets inside the hand controls and lowest boot vertices above the flat step. Distances in mm.',
                triangles=len(tris),handle_radius_mm=14.6)
    fixed=vertices-anchor[0]
    # Mount motion is rigid per bone. Ground the stationary check in the
    # rest-mesh Hull only. Include moving legs, neck and armour on the live run.
    hull=tris[(links[tris]==0).all(1)]
    idle=ride_checks(g,vertices,hull)
    for label,sequence in [('stationary',seated),('moving',route)]:
        points=[]
        height=[]
        errors=[]
        checks=[]
        for index,m in sequence.items():
            if label=='moving':
                h=m[len(names)]
                rt=h[:,:3].T
                pose=rt[None,:,:]@m
                pose[:,:,3]=np.einsum('ij,nj->ni',rt,m[:,:,3]-h[:,3])
                animal=pose[len(names):]
                shape=np.einsum('nij,nj->ni',animal[links,:,:3],local)+animal[links,:,3]
            else:
                pose=m[0,:,:3].T[None,:,:]@m
                pose[:,:,3]+=offset-pose[0,:,3]
                shape=fixed
            errors.append(np.linalg.norm(pose[0,:,3]-offset))
            p=skin(pose[:len(names)])
            checks.append((measure if label=='moving' else idle)(p,shape))
            grip=[]
            gap=[]
            for sign,side in [(-1,'L'),(1,'R')]:
                foot=p[(g.p[:,0]*sign>0)&(g.p[:,1]<.12)]
                toe=foot[foot[:,1].argmin()]
                assert abs(toe[0]*sign-.559)<.086 and abs(toe[2]-.037)<.13
                gap.append(toe[1]+.082)
                grip.append(pose[names.index('Grip'+side),:,3])
            points.append(grip)
            height.append(gap)
        onset,tail=np.sum(checks,axis=0).tolist()
        axes=np.array([[-.061,.75,.658],[.061,.75,.658]])
        axes/=np.linalg.norm(axes,axis=1)[:,None]
        delta=np.array(points)-np.array([[-.215,.808,.448],[.215,.808,.448]])
        radial=np.linalg.norm(np.cross(delta,axes),axis=2)
        longitudinal=(delta*axes).sum(axis=2)
        travel=np.linalg.norm(np.ptp(points,axis=0),axis=1)
        def mm(a):
            return np.round(np.asarray(a,dtype=float)*1000.,4).tolist()
        result[label]=dict(frames=len(sequence),lower_body_crossing_frames=onset,
                garment_crossing_frames=tail,root_error_max_mm=mm(max(errors)),
                step_gap_min_max_mm=mm([np.min(height),np.max(height)]),
                grip_radius_max_lr_mm=mm(radial.max(0)),grip_motion_bounds_lr_mm=mm(travel))
        print('VH/RIDING',label,result[label],flush=True)
        assert not (onset or tail) and max(errors)<.00025
        assert np.min(height)>0. and np.max(height)<.001
        assert radial.max()<.0146 and abs(longitudinal).max()<.058 and travel.max()<.0015
    return result


def check_trail(tag,names,skin,tests,speeds):
    assert re.fullmatch('[A-Za-z0-9]+',tag)
    cache=horizon.CACHE
    horizon.check_capture_log(cache/(tag+'.log'),(cache/(tag+'.txt')).read_text('utf-8'))
    bones,shots=recording(cache/(tag+'.joints'))
    assert bones==names and set(shots)==set(speeds)
    result={}
    for clip,run in shots.items():
        assert len(run)==246
        stats=stance_speed(names,run,speeds[clip],moving=True)
        assert stats['mean_error_m_s']<.15, (clip,stats)
        for index in range(97,247):
            p=skin(run[index])
            for group,tri,lines in tests:
                assert not crosses(p,tri,lines).any(), (clip,index,group)
        result[clip]=stats
        print('VH/TRAIL',clip,stats,flush=True)
    return dict(sitting=tag,frames_per_gait=150,crossing_frames=0,mid_stance_planar_speed=result)


def check(tag,heading=None,ride=None,trail=None):
    assert re.fullmatch('[A-Za-z0-9]+',tag)
    cache=horizon.CACHE
    notes=(cache/(tag+'.txt')).read_text('utf-8')
    horizon.check_capture_log(cache/(tag+'.log'), notes)
    names,shots=recording(cache/(tag+'.joints'))
    source=horizon.ROOT/'assets'
    clips={f.stem[6:]:digest(f) for f in (source/'Animations').glob('Neris_*.ani')}
    assert len(shots)==18 and set(shots)==set(clips)
    frames=sum(len(fr) for fr in shots.values())
    contact=re.search(r'VH/CONTACT frames=(\d+) linked=(\d+) left_mm=([\d.]+) right_mm=([\d.]+) ik_mm=([\d.]+)',notes)
    assert int(contact[1])==frames and int(contact[2])>0
    errors=list(map(float,contact.groups()[2:]))
    # Recompute the support-arm target from the agreed pitch/yaw exercise
    # in HeroStudy. Compare only the settled portion of the Draw state.
    reach=[]
    for index,m in shots['Draw'].items():
        if index<42:
            continue
        sweep=np.sin(max(0.,(index-85)/89.)*np.pi*2)
        q=Rotation.from_euler('YXZ',[sweep*11.,sweep*(72. if sweep>0. else 54.),0.],degrees=True)
        offset=q.apply([.083,.095,.423])
        target=m[names.index('ArmL'),:,3]+m[0,:,:3]@offset
        reach.append(np.linalg.norm(target-m[names.index('HandL'),:,3]))
    assert len(reach)>89
    g,skin,tests,vertices,counts,summary=prepare(names)
    surface,hashes=published_maps(g,counts)
    strain=Strain(g,vertices)
    speeds={'Walk':1.7,'Jog':4.3,'Sprint':7.6,'Sneak':1.72}
    stance={name:stance_speed(names,shots[name],speed) for name,speed in speeds.items()}
    y=g.p[:,1]
    swing=surface_pairs(g,[('forearm_outfit',g.arms&(y<1.11),~g.arms&(y>.56)&(y<1.365))])
    rows=[]
    for pose,run in shots.items():
        checks=tests+swing if pose in speeds else tests
        collisions={group:0 for group,_,_ in checks}
        bottom=float('inf')
        for frame,m in run.items():
            p=skin(m)
            strain.observe(p)
            bottom=min(bottom,float(p[g.cape,1].min()-m[0,1,3]))
            hits=set()
            for group,tri,lines in checks:
                if crosses(p,tri,lines).any():
                    hits.add(group)
            for group in hits:
                collisions[group]+=1
        rows.append(dict(clip=pose,frames=len(run),crossing_frames=collisions,
                         min_cape_y_relative_to_actor_m=round(bottom,5)))
        print('VH/POSE',pose,len(run),collisions,round(bottom,4),flush=True)
    positions=np.stack([m[:,:,3] for run in shots.values() for m in run.values()])
    segments=[]
    for side in 'LR':
        root=[names.index('Sash'+side+str(k)) for k in range(6)]
        segments.extend(np.linalg.norm(np.diff(positions[:,root,:],axis=1),axis=2).ravel())
    cfg=digest(horizon.ROOT/'.project/engine.json')
    result=dict(sitting=tag,runtime=str(horizon.verify()),engine_sha256=cfg,frames=frames,
                source_sha256=digest(horizon.ROOT/'.cache/tripo/Neris_Tripo_H35.glb'),
                model_sha256=digest(source/'Models/Neris.mdl'),animation_sha256=clips,
                scan=summary,surface=surface,texture_sha256=hashes,
                channels='RGBA8 texture bytes on occupied UVs. ORM.g = roughness, ORM.b = metallic.',
                sampling='PostRenderUpdate, fixed 60 Hz, in-place cycles and incoming blends',
                coverage='Bilateral edge vs triangle tests on free cape vs legs, front panel vs legs, free braid tips vs torso and glove/forearm vs head. Also forearm/glove vs outfit for the four gaits. Excludes the sewn seams.',
                mid_stance=stance,
                visible_prop_frames=int(contact[2]),max_attachment_error_mm=errors[:2],
                max_ik_reported_mm=errors[2],max_draw_target_error_mm=round(max(reach)*1000.,5),
                front_chain_min_max_mm=[round(float(f(segments))*1000.,4) for f in (np.min,np.max)],
                strain=strain.report(),clips=rows)
    if heading:
        result['turns']=check_heading(heading,names,skin,tests)
    if ride:
        result['riding']=riding(ride,names,g,skin,shots['Saddle'])
    if trail:
        result['trail']=check_trail(trail,names,skin,tests+swing,speeds)
    result['ik_sha256']=digest(horizon.ROOT/'scripts/Game/Pose.lua')
    out=cache/(tag+'-motion.json')
    out.write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf8')
    print(out, frames, 'frames. Max contact errors (mm)',errors,result['max_draw_target_error_mm'])
    assert max(errors)<.25 and max(reach)<.00025
    assert max(segments)<.046 and min(segments)>.044
    assert all(not any(row['crossing_frames'].values()) for row in rows)
    assert all(row['mean_error_m_s']<.15 for row in stance.values()), stance
    return result


if __name__=='__main__':
    check(*sys.argv[1:])
