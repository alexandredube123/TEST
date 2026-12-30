# pieces repetees : rochers, murs comme l'image 7, bornes, marches
from formes34 import *
import sys; sys.path.insert(0,'/home/claude/skill/roblox-atelier/scripts'); import glb
E=7.5
def mur(n,l,h,ep,bas,g,mod):
    R=np.random.RandomState(g); ch=Champ(g,1.1); nx=8; ny=max(3,int((h+bas)/1.)); xs=np.linspace(-l/2,l/2,nx+1); ys=np.linspace(-bas,h,ny+1); T=[]; X,Y=np.meshgrid(xs,ys,indexing='ij')
    for s in(-1,1):
        bo=.07*ch(np.stack([X,Y,np.full(X.shape,s*3.)],-1))*(np.abs(X)<l/2-.01); Z=s*(ep/2+.045*(h-Y)+bo); T.append(oriente(grille(np.stack([X,Y,Z],-1)),np.zeros(3)))
    for s in(-1,1): # bouts
        z=ep/2+.045*(h-ys); G=np.stack([np.stack([np.full(ny+1,s*l/2),ys,k*z],-1) for k in(-1,1)],1); T.append(oriente(grille(G),np.zeros(3)))
    V=np.concatenate(T); F=np.cross(V[:,1]-V[:,0],V[:,2]-V[:,0]); U=np.zeros((len(V),3,2)); m=np.abs(F[:,0])>np.abs(F[:,2]); U[~m,:,0]=V[~m][:,:,0]/E*(1 if True else 1); U[m,:,0]=V[m][:,:,2]/E; q=R.uniform(); U[:,:,0]+=q; U[:,:,1]=.985-V[:,:,1]/E
    a=maille(n+'__mur2',V,U=U,ang=50); P=[]; x=-l/2; e=[-l/2]+[(-l/2+l*(i+1)/mod+R.uniform(-.35,.35)) for i in range(mod-1)]+[l/2]
    for u,v in zip(e,e[1:]): P.append(pave(((u+v)/2,h+.27+R.uniform(-.03,.03),R.uniform(-.05,.05)),(v-u-.05,.56,ep+.62+R.uniform(-.06,.1)),.11,R,.03))
    V=np.concatenate(P); return [a,maille(n+'__dalle',V,6.,ang=30,dec=(R.uniform(),R.uniform()))]
def borne(g):
    a=mur('Borne',2.1,4.1,2.1,2.4,g,1)[0]; R=np.random.RandomState(g); V=np.concatenate([pave((0,4.36,0),(2.95,.52,2.95),.12,R,.03),pave((0,4.80,0),(2.3,.42,2.3),.16,R,.02)]); return [a,maille('Borne__dalle',V,6.,ang=30)]
def marches(l,h,m,g):
    R=np.random.RandomState(g); H=h/m; P=1.45; T=[]
    for i in range(m):
        k=2 if i%2 else 3; e=sorted([-l/2,l/2]+[-l/2+l*(j+1)/k+R.uniform(-.5,.5) for j in range(k-1)])
        for a,b in zip(e,e[1:]): T.append(pave(((a+b)/2,(i+1)*H-.55,-((i+.5)*P+.25)),(b-a-.04,1.1,P+.62),.08,R,.02))
    return [maille('Marches__dalle',np.concatenate(T),6.,ang=30)]
def kit():
    o=[]
    for n,t,g in(('Falaise1',(15,8,13),3),('Falaise2',(11,8,17),5),('Pilier1',(7.5,7.5,22),8)): o.append(maille(n+'__roche',strates(t,g),12.,ang=36))
    o.append(maille('Dalle__roche',strates((11,8.5,3.2),11,1.1,6,.16),12.,ang=36))
    o.append(maille('Bloc1__roche',galet((7.4,6.4,5.6),14),9.,ang=32)); o.append(maille('Bloc2__roche',galet((4.9,4.1,3.1),23,6),9.,ang=32))
    for n,l,h,ep,b,g,m in(('MurBas',8,2.9,1.35,2.2,21,2),('MurBasB',8,2.9,1.35,2.2,22,3),('MurHaut',8,6.2,2.3,2.6,25,2),('MurHautB',8,6.2,2.3,2.6,26,3)): o+=mur(n,l,h,ep,b,g,m)
    return o+borne(29)+marches(7.4,6.,8,31)
if __name__=='__main__':
    K=kit(); print({k['nom']:len(k['V']) for k in K}); glb.ecrire('/mnt/user-data/outputs/lot34/kit34.glb',K)
