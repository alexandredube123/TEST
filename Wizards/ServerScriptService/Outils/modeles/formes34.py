# formes en numpy, reperes Roblox (x, y en haut, z). chaque maille : listes de triangles V N U
import numpy as np
from scipy.spatial import cKDTree
def lisse(V,ang=40):
    """normales douces, cassees au-dela de ang degres"""
    F=np.cross(V[:,1]-V[:,0],V[:,2]-V[:,0]); a=np.linalg.norm(F,axis=1)+1e-12; n=F/a[:,None]; P=V.reshape(-1,3); _,ix=np.unique(P.round(3),axis=0,return_inverse=True); ix=ix.reshape(-1); o=np.argsort(ix,kind='stable'); b=np.r_[0,np.nonzero(np.diff(ix[o]))[0]+1,len(o)]; N=np.zeros_like(P); f=np.arange(len(P))//3; c=np.cos(np.radians(ang))
    for i,j in zip(b,b[1:]):
        k=o[i:j]; g=f[k]; m=(n[g]@n[g].T)>c; q=(m[:,:,None]*F[g][None]).sum(1); N[k]=q
    N/=np.linalg.norm(N,axis=1)[:,None]+1e-12; return N.reshape(V.shape)
def boite_uv(V,ech,dec=(0,0),N=None):
    F=np.cross(V[:,1]-V[:,0],V[:,2]-V[:,0]); F/=np.linalg.norm(F,axis=1)[:,None]+1e-12; A=np.abs(F)*np.array([1,1.25,1]); a=A.argmax(1); U=np.zeros((len(V),3,2))
    for k,(i,j) in enumerate(((2,1),(0,2),(0,1))):
        m=a==k; U[m,:,0]=V[m][:,:,i]/ech+dec[0]; U[m,:,1]=-V[m][:,:,j]/ech+dec[1] if j==1 else V[m][:,:,j]/ech+dec[1]
    return U
def grille(G,boucle=False,inv=False):
    a,b=G[:-1,:-1],G[1:,:-1]; c,d=G[1:,1:],G[:-1,1:]
    if boucle: a,b,c,d=G[:-1],G[1:],np.roll(G,-1,1)[1:],np.roll(G,-1,1)[:-1]
    T=np.concatenate([np.stack([a,b,c],-2).reshape(-1,3,3),np.stack([a,c,d],-2).reshape(-1,3,3)]); w=np.linalg.norm(np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]),axis=1); T=T[w>1e-7]; return T[:,::-1] if inv else T
def oriente(V,c):   # faces tournees vers l'exterieur d'un solide en etoile autour de c
    F=np.cross(V[:,1]-V[:,0],V[:,2]-V[:,0]); f=(F*(V.mean(1)-c)).sum(1)<0; V[f]=V[f][:,::-1]; return V
class Champ:   # bruit doux 1D-3D par sinus
    def __init__(s,g,f,n=10): R=np.random.RandomState(g); s.k=R.normal(0,f,(n,3)); s.p=R.uniform(0,6.28,n); s.n=n
    def __call__(s,P): return np.sin(P@s.k.T+s.p).sum(-1)/np.sqrt(s.n/2)
def strates(t,g,lit=2.1,coupes=6,prof=.22,nt=30):
    """roche en couches : anneaux empiles, coins casses. t = (largeur, profondeur, hauteur), base a y=0"""
    R=np.random.RandomState(g); w,d,h=t; th=np.arange(nt)/nt*2*np.pi; ct,st=np.cos(th),np.sin(th); e=5.; r0=(np.abs(ct/(w/2))**e+np.abs(st/(d/2))**e)**(-1/e)
    cp=[(a,R.uniform(.72,.92)) for a in R.uniform(0,6.28,coupes)]
    def rayon(y,k):
        r=r0*(1-.10*(y/h)**2); 
        for i,(a,q) in enumerate(cp):
            s=(abs(np.cos(a))*w/2+abs(np.sin(a))*d/2)*(q+.05*np.sin(i*2.+k*1.7)); c=np.cos(th-a); r=np.minimum(r,np.where(c>.05,s/np.maximum(c,.05),99))
        return r
    ys=[0.]
    while ys[-1]<h-lit*.6: ys.append(ys[-1]+lit*R.uniform(.65,1.35))
    ys=np.array(ys)*h/ys[-1]; A=[]; n=len(ys)-1; dv=R.uniform(-1,1,n)*prof
    for k in range(n):
        a,b=ys[k],ys[k+1]; loc=prof*.8*np.sin(th*2+R.uniform(0,6.28))*R.uniform(.2,1)+R.normal(0,.05,nt)
        for y,rt in((a+.03,-.15),(a+.24,0.),(b-.34,.03),(b-.04,-.12)):
            r=rayon(y,k)+dv[k]*min(1,min(w,d)/6)+loc*min(1,min(w,d)/7)+rt*min(1,min(w,d)/5); A.append(np.stack([ct*r,np.full(nt,y),st*r],1))
    top=A[-1]; c=top.mean(0); 
    for q in(.82,.45,.0): p=c+(top-c)*q; p[:,1]=h+.10*(1-q)+R.normal(0,.05,nt)*(q>0); A.append(p)
    V=grille(np.array(A),True); return V if (np.cross(V[:,0],V[:,1])*V[:,2]).sum()>0 else V[:,::-1]   # sens unique : sous les rebords les faces regardent vers le bas
def galet(t,g,n=7,coupes=12):
    """bloc eboule : un solide coupe par des plans, aretes adoucies"""
    R=np.random.RandomState(g); D=[]; u=np.tan(np.linspace(-np.pi/4,np.pi/4,n+1)); a,b=np.meshgrid(u,u,indexing='ij'); o=np.ones_like(a); T=[]
    pl=R.normal(0,1,(coupes,3)); pl/=np.linalg.norm(pl,axis=1)[:,None]; pl=np.vstack([pl,np.eye(3),-np.eye(3)]); di=np.r_[R.uniform(.70,.95,coupes),np.full(6,.93)]; ch=Champ(g+9,2.2)
    for s in(1,-1):
        for p in((o*s,a,b),(a,o*s,b),(a,b,o*s)):
            q=np.stack(p,-1); q/=np.linalg.norm(q,axis=-1)[...,None]; c=q@pl.T; r=np.where(c>.05,di/np.maximum(c,.05),9.); r=-np.log(np.exp(-14*r).sum(-1))/14; r=np.minimum(r,1.12)+.03*ch(q); T.append(grille(q*r[...,None]))
    V=np.concatenate(T); V=oriente(V,np.zeros(3)); V=V*np.array([t[0]/2,t[2]/2,t[1]/2]); V[:,:,1]+=t[2]/2; return V
def pave(c,t,b=.09,R=None,j=0.):
    """pierre taillee : boite a aretes rabattues"""
    c,t=np.array(c,float),np.array(t,float)/2; b=min(b,t.min()*.8); P=[]
    s=np.array([(x,y,z) for x in(-1,1) for y in(-1,1) for z in(-1,1)],float); jj=(R.uniform(-j,j,(8,3)) if j else np.zeros((8,3)))
    pt=lambda i,a:c+s[i]*(t-b*(np.arange(3)!=a))+jj[i]; T=[]; ix=lambda x,y,z:int((x>0)*4+(y>0)*2+(z>0))
    for a in range(3):
        u,v=[k for k in range(3) if k!=a]
        for sg in(-1,1):
            q=[]
            for su,sv in((-1,-1),(1,-1),(1,1),(-1,1)): e=[0,0,0]; e[a]=sg; e[u]=su; e[v]=sv; q.append(pt(ix(*e),a))
            T+=[(q[0],q[1],q[2]),(q[0],q[2],q[3])]
    for a in range(3):      # aretes le long de a
        u,v=[k for k in range(3) if k!=a]
        for su in(-1,1):
            for sv in(-1,1):
                e=[0,0,0]; e[u]=su; e[v]=sv; e[a]=-1; i=ix(*e); e[a]=1; k=ix(*e); q=[pt(i,u),pt(k,u),pt(k,v),pt(i,v)]; T+=[(q[0],q[1],q[2]),(q[0],q[2],q[3])]
    for i in range(8): T.append((pt(i,0),pt(i,1),pt(i,2)))
    return oriente(np.array(T),c)
def maille(nom,V,ech=None,U=None,ang=40,dec=(0,0),N=None): return dict(nom=nom,V=V,N=lisse(V,ang) if N is None else N,U=boite_uv(V,ech,dec) if U is None else U,C=np.full(V.shape,255.),tex=None)
