"""Fit the 4-way blend to the costume in representative articulated positions.

All samples come from the same local animation generator. The GLB bind pose,
seams, UVs and skeletal transforms are never moved by this solve.
"""
import numpy as np
from numba import njit
from Motion import pose, e
from Scan import ease

def library(skeleton):
    local={key:(parent,rest-skeleton[parent][1] if parent else rest)
           for key,(parent,rest) in skeleton.items()}
    frames=[]
    for mode,cuts in (('Breathe',1),('Walk',4),('Jog',6),('Sprint',8),('Stalk',2),('Sneak',6),
        ('Slide',3),('Saddle',4),('Draw',2),('Resonate',3),('Swim',12),('Hit',2),
        ('Tread',3),('Leap',4),('Splice',3),('Land',2),('Inspect',2)):
        for i in range(cuts):
            # Fit the deeper, unbraced saddle posture to cover the transition
            # from the ground and retain full range when the stirrups engage.
            seq=pose(local,mode,(i+.34)/cuts,unbraced=mode=='Saddle' and i%2==0)
            # Free chains can swing during an arm lift or a stride.
            swing=np.sin(len(frames)*2.21)
            # KawaiiPhysics also turns the five cape pivots sideways on
            # impact. A pitch-only library makes adjacent chains appear
            # interchangeable and lets the cloth shear across the shoulders.
            for j in range(5):
                knot=f'M{j}_0'
                offset,rotation=seq[knot]
                flare=np.sin(j*1.7+i*2.09)
                seq[knot]=offset,rotation*e(7.*flare,16.*flare,27.*swing+9.*flare)
            if mode=='Draw':
                # The live neck counter-rotates relative to the chest.
                off,q=seq['Neck']
                seq['Neck']=off,q*e((-1)**i*15.,-12.)
            for side,polarity in (('L',-1),('R',1)):
                knot='Plait'+side+'0'
                pitch=-24. if mode=='Slide' and i==0 else -8.*swing
                seq[knot]=local[knot][1],e(pitch,0.,4.*polarity*swing)
                for level in (1,3):
                    knot='Plait'+side+str(level)
                    seq[knot]=local[knot][1],e(-6.*(1.+swing),0.,polarity*6.*np.cos(len(frames)))
            skin={}
            for key,(parent,xyz) in local.items():
                pp,q=skin[parent] if parent else (np.zeros(3),np.eye(3))
                translation,delta=seq.get(key,(xyz,None))
                skin[key]=(pp+q@translation,q@delta.as_matrix() if delta is not None else q)
            frames.append([np.column_stack([q,pp-q@skeleton[key][1]]) for key,(pp,q) in skin.items()])
    return np.array(frames,dtype=np.float32)

@njit
def project(U,W,V,T,reference,edge,length,area,step,pin,loops):
    # Accelerated projected gradient in the simplex of up to four existing
    # influences. The same weights are used in every trial posture.
    n,_,m,_=V.shape
    places=np.empty_like(reference)
    error=np.empty_like(reference)
    trials=np.zeros(4)
    for rep in range(loops):
        for j in range(n):
            for t in range(m):
                for k in range(3):
                    x=T[j,t,k]
                    for b in range(4):
                        x+=V[j,b,t,k]*U[j,b]
                    places[j,t,k]=x
                    error[j,t,k]=(x-reference[j,t,k])*pin[j]
        for h in range(len(edge)):
            i,j=edge[h]
            rest=length[h]
            for t in range(m):
                v=0.
                for k in range(3):
                    d=places[i,t,k]-places[j,t,k]
                    v+=d*d
                r=rest/max(1.e-7,v**.5)
                if r<.958:
                    gain=(1.-1.04384*r)*min(9.,.41+7.9*max(0.,1./r-1.22)+191.*max(0.,v**.5-rest-.007))
                elif r>1.08:gain=(.728+max(0.,.53-1./r)*10.)*(1.-.925926*r)
                else:continue
                gain*=area[h]
                for k in range(3):
                    f=gain*(places[i,t,k]-places[j,t,k])
                    error[i,t,k]+=f
                    error[j,t,k]-=f
        beta=min(.961,rep/(rep+3.))
        for j in range(n):
            if step[j]==0.:continue
            total=0.
            for b in range(4):
                dx=0.
                for t in range(m):
                    for k in range(3):
                        dx+=V[j,b,t,k]*error[j,t,k]
                trials[b]=U[j,b]-dx*step[j]
                total+=trials[b]
            off=(total-1.)/4.
            for h in range(3):
                cnt=0
                total=0.
                for b in range(4):
                    if trials[b]>off:
                        cnt+=1
                        total+=trials[b]
                off=(total-1.)/cnt
            for b in range(4):
                v=max(0.,trials[b]-off)
                U[j,b]=v+beta*(v-W[j,b])
                W[j,b]=v

def collars(g,skeleton,idx,vals):
    """Clasp and braids are sewn to the chest, never to the sleeve."""
    x,y,z=g.p.T
    ax=abs(x)
    names=list(skeleton)
    w=np.zeros((len(x),len(names)),np.float32)
    for k in range(4):w[np.arange(len(x)),idx[:,k]]=vals[:,k]
    join=ease(.021,.101,z)*ease(.19,.111,ax)*ease(1.414,1.348,y)*ease(1.1,1.179,y)
    for side in 'LR':
        for start in ['Clavicle','Arm']:
            i=names.index(start+side)
            part=w[:,i]*join
            w[:,i]-=part
            w[:,names.index('Chest')]+=part
    # The metal belt carries the top of the front tab and is fixed to the hip.
    seam=ease(.074,.132,z)*ease(.172,.109,ax)*ease(.833,.89,y)*ease(1.013,.976,y)
    for side in 'LR':
        i=names.index('Thigh'+side)
        part=w[:,i]*seam
        w[:,i]-=part
        w[:,names.index('Pelvis')]+=part
    # The braid geometry and cloth are continuous just below the metal band.
    # Smooth the influence across that weld, not into a neighbouring fingertip.
    nbr=g.neighbours()
    fraction=.62*ease(.08,.121,z)*ease(1.337,1.254,y)*ease(1.108,1.169,y)*ease(.17,.117,ax)
    fraction[g.braid_ends]=0.
    for _ in range(12):
        w+=(nbr@w-w)*fraction[:,None]
    idx=np.argsort(-w,axis=1,kind='stable')[:,:4]
    vals=np.take_along_axis(w,idx,axis=1)
    vals[vals<.0006]=0.
    vals/=vals.sum(axis=1,keepdims=True)
    return idx,vals


@njit
def stress(w,V,T,edge,length):
    n,_,m,_=V.shape
    p=T.copy()
    for b in range(4):
        for j in range(n):
            for t in range(m):
                for k in range(3):
                    p[j,t,k]+=w[j,b]*V[j,b,t,k]
    # Extremal change over the motion library, in relative and metric units.
    score=np.ones(len(edge))
    for k,(a,b) in enumerate(edge):
        L=length[k]
        maxlen=L
        minlen=L
        for t in range(m):
            d=0.
            for i in range(3):
                d+=(p[a,t,i]-p[b,t,i])**2
            l=d**.5
            maxlen=max(maxlen,l)
            minlen=min(minlen,l)
        ratio=maxlen/max(.003,L)
        score[k]+=min(9.,(max(0.,.30-minlen/max(.003,L))*11.)**2+(max(0.,ratio-1.6)*3.4)**2+max(0.,(maxlen-L-.018)*115.)**2)
    return score

def fit_hands(g,rig,idx,weights):
    """Keep narrow finger webs and the rolled edge of each glove from folding.

    Use the same motion library as the whole-body fit. Each new variable is a
    blend of existing influences. We never move a vertex of the A-pose or add
    bones, even at a UV seam. This runs once during authoring.
    """
    from scipy.spatial import cKDTree
    from scipy.sparse import bsr_matrix

    def simplex(u):
        # Project the four influences onto nonnegative weights summing to one.
        ordered=np.sort(u)[:,::-1]
        bias=np.max((np.cumsum(ordered,axis=1)-1.)/np.arange(1,5),axis=1,keepdims=True)
        return np.maximum(0.,u-bias)

    for side in (-1,1):
        hand=(side*g.p[:,0]>.306)&(g.p[:,1]<1.041)
        p=g.p[hand]
        count=len(p)
        local=np.full(len(hand),-1,np.int32)
        local[hand]=np.arange(count)
        faces=local[g.faces[hand[g.faces].all(1)]]
        edges=local[g.edges[hand[g.edges].all(1)]]
        # Also pair the two faces of a thin web, even where the artist's
        # triangulation runs along the lip and never crosses it.
        close=cKDTree(p).query_pairs(.011,output_type='ndarray')
        edges=np.unique(np.r_[edges,close],axis=0)
        left,right=edges.T
        offset=p[left]-p[right]
        length=np.linalg.norm(offset,axis=1)
        gain=(.006/np.maximum(.002,length))**1.6
        bones=idx[hand]
        w=weights[hand]
        strongest=np.argmax(w,axis=1)
        primary=bones[np.arange(count),strongest]
        bones=np.where(w>0.,bones,primary[:,None])

        # Fit each deformed edge to the turn of the surrounding knuckles.
        samples=rig[:,bones].transpose(1,2,0,3,4).astype(float)
        rotation=samples[...,:3]
        points=np.einsum('nktij,nj->nkti',rotation,p)+samples[...,3]
        basis=np.einsum('nktij,nk->ntij',rotation,w)
        target=np.einsum('ntij,nj->nti',basis[left]+basis[right],offset)
        target*=length[:,None,None]/np.maximum(1.e-9,np.linalg.norm(target,axis=2,keepdims=True))
        reference=np.einsum('nkti,nk->nti',points,w)
        residual=target-(reference[left]-reference[right])
        points-=points.mean(1,keepdims=True)
        jac=points.reshape(count,4,-1)
        # Anchor the palm and fade into the original sleeve.
        x,y=abs(p[:,0]),p[:,1]
        anchor=.01+.28*ease(.975,1.012,y)+40.*ease(.889,.908,y)*ease(.946,.928,y)*ease(.416,.45,x)
        scale=np.bincount(edges.ravel(),weights=gain.repeat(2),minlength=count)
        gram=jac@jac.transpose(0,2,1)
        diag=(scale*(1.+anchor))[:,None,None]*gram
        cross=-gain[:,None,None]*(jac[left]@jac[right].transpose(0,2,1))
        rhs=np.zeros_like(reference)
        np.add.at(rhs,left,residual*gain[:,None,None])
        np.add.at(rhs,right,-residual*gain[:,None,None])

        # Fit both tangent directions of each triangle. Edge lengths alone
        # cannot tell whether a narrow triangle turned inside out.
        chart=p[faces[:,1:]]-p[faces[:,0,None]]
        u,s,v=np.linalg.svd(chart.astype(float),full_matrices=False)
        u/=np.maximum(s[:,None,:],.00062)
        grad=np.concatenate([-u.sum(1,keepdims=True),u],axis=1)
        rot,_,axes=np.linalg.svd(basis[faces].mean(1))
        tangents=np.einsum('ntij,nkj->ntki',rot@axes,v)
        gap=tangents-np.einsum('nijk,nil->njlk',reference[faces],grad)
        alpha=.000216*np.clip(((s[:,0]*s[:,1])/.000033)**.3,.35,1.8)
        metric=(grad@grad.transpose(0,2,1))*alpha[:,None,None]
        force=alpha[:,None,None,None]*np.einsum('ntlk,nil->nitk',gap,grad)
        for i in range(3):
            j=(i+1)%3
            a,b=faces[:,i],faces[:,j]
            np.add.at(rhs,a,force[:,i])
            np.add.at(diag,a,metric[:,i,i,None,None]*gram[a])
            pair=metric[:,i,j,None,None]*(jac[a]@jac[b].transpose(0,2,1))
            cross=np.concatenate([cross,pair])
            left=np.r_[left,a]
            right=np.r_[right,b]

        # Reduce all poses to a symmetric sparse system of 4 x 4 blocks.
        rhs=np.einsum('nkti,nti->nk',points,rhs)
        row=np.r_[left,right,np.arange(count)]
        col=np.r_[right,left,np.arange(count)]
        order=np.lexsort((col,row))
        blocks=np.concatenate([cross,cross.transpose(0,2,1),diag])[order]
        offsets=np.r_[0,np.bincount(row).cumsum()]
        system=bsr_matrix((blocks,col[order],offsets),shape=(4*count,4*count))
        step=.335/np.maximum(1.e-7,np.linalg.eigvalsh(diag)[:,-1])
        step*=ease(1.036,1.00,y)*ease(.309,.34,x)
        fit=w.astype(float)
        trial=fit.copy()
        for rep in range(360):
            descent=(system@(trial-w).ravel()).reshape(-1,4)-rhs
            updated=simplex(trial-descent*step[:,None])
            trial=updated+(updated-fit)*min(.958,rep/(rep+3.))
            fit=updated
        # Merge spare entries into their primary bone, respecting the
        # original index order even when the strongest influence changed.
        spare=w==0.
        fit[np.arange(count),strongest]+=np.sum(fit*spare,axis=1)
        fit[spare|(fit<.00015)]=0.
        weights[hand]=fit/fit.sum(1,keepdims=True)


def refine(g,skeleton,idx,vals,loops=272,anchor=.01):
    names=list(skeleton)
    idx,vals=collars(g,skeleton,idx,vals)
    rig=library(skeleton)
    x,y,z=g.p.T
    ax=abs(x)
    # The free sections of the cloth chains, fine facial motion and all
    # vertices in the face plane are kept out of the relaxation domain.
    valid=np.array([not n.startswith(('Brow','Eye','Corner','Lid')) for n in names])
    # The upper cape shares the collar. Let the solver redistribute that
    # seam when the free chains lift, without pinning their swinging ends.
    yoke=g.cape&(y>1.105)
    active=(valid[idx]|(vals==0)).all(axis=1)&(vals[:,1]>0)&(y<1.449)&(y>.30)
    active&=~((g.cape&~yoke)|g.braid_ends|(g.apron&(y<.876)))
    active&=~((y>1.399)&(z>.040))
    active&=(yoke|g.arms|((y>1.104)&(ax>.055))|((y<1.0)&(y>.342)))
    anchor3D=np.full(len(x),anchor)
    anchor3D[(y>1.133)&(y<1.321)&(z<.09)&(ax>.083)&(ax<.223)]=.0014
    anchor3D[yoke]=.003
    anchor3D[(y>.735)&(y<.957)&(ax<.18)&~g.arms]=.003
    anchor3D[(y>1.14)&(y<1.32)&(z>.11)&(ax<.114)]=.009
    anchor3D[g.apron]=.07
    return fit_surface(g,rig,idx,vals,active,anchor3D,loops)


def fit_surface(g,rig,idx,vals,active,anchor3D,loops):
    """Solve on welded corners after each costume has classified its own seams."""
    edges=g.edges[active[g.edges].any(axis=1)]
    take,r=np.unique(edges.ravel(),return_inverse=True)
    edges=r.reshape(-1,2)
    rest=g.p[take]
    length=np.linalg.norm(np.diff(rest[edges],axis=1)[:,0,:],axis=1)
    # Cap the influence of sub-3.5 mm bevels on the diagonal step estimate.
    area=np.maximum(.62,(.013/np.maximum(length,.0035))**1.31)
    scale=np.bincount(edges.ravel(),weights=area.repeat(2))
    ii=idx[take].copy()
    w=vals[take].copy()
    # Missing influences use the most powerful bone. They are combined
    # explicitly after projection and never introduce an extra bone.
    absent=w==0.
    ii=np.where(absent,ii[:,:1],ii)
    V=np.empty((len(take),4,len(rig),3),'f4')
    for i,transform in enumerate(rig):
        V[:,:,i]=np.einsum('tkij,tj->tki',transform[ii,:,:3],rest)+transform[ii,:,3]
    T=np.ascontiguousarray(V.mean(axis=1))
    V-=T[:,None]
    reference=np.einsum('ij,ijtk->itk',w,V)+T
    basis=V.reshape(len(take),4,-1)
    # Largest eigenvalue of the per-point Gram matrix bounds the step.
    magnitude=np.linalg.eigvalsh(basis@basis.transpose(0,2,1))[:,-1]
    pin=anchor3D[take]*scale
    # First solve for all poses. Three robust passes redistribute strain
    # from the most compressed or stretched edges onto their neighbours.
    pressure=np.ones(len(edges))
    for cycle in range(4):
        if cycle:
            pressure=(pressure*stress(w,V,T,edges,length))**.71
        gain=pressure*area
        scale=np.bincount(edges.ravel(),weights=gain.repeat(2))
        step=.052/((scale+pin)*np.maximum(magnitude,.00002))
        step[~active[take]]=0.
        project(w.copy(),w,V,T,reference,edges,length,gain,step,pin,loops if not cycle else 96)
    w[:,0]+=np.sum(w*absent,axis=1)
    w[absent]=0.
    result=vals.copy()
    result[take]=w
    result[result<.0006]=0.
    result/=result.sum(1,keepdims=True)
    fit_hands(g,rig,idx,result)
    assert result.min()>=0 and np.max(abs(result.sum(1)-1))<1.e-5
    return idx,result
