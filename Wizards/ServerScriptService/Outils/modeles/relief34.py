# relief de la section eglise + cimetiere. x : comme dans le jeu, z : comme dans le jeu (622 = bord du Quartier). hauteurs en studs
import numpy as np,cv2,json
from scipy.ndimage import gaussian_filter as gf, map_coordinates
X0,X1,Z0,Z1=-300,300,600,1018; P=2
gx=np.arange(X0,X1+P,P,float); gz=np.arange(Z0,Z1+P,P,float); X,Z=np.meshgrid(gx,gz)
S=lambda a,b,t:(lambda u:u*u*(3-2*u))(np.clip((t-a)/(b-a),0,1)); L=lambda a,b,w:a+(b-a)*w
def bruit(g,s): a=gf(np.random.RandomState(g).randn(X.shape[0]-11,X.shape[1]),s/P); a/=a.std(); return np.pad(a,((11,0),(0,0)),mode='reflect')
C=np.array([10.,826.]); MURS=[(80,34,28.5),(109,28.5,22.5),(140,22.5,16)]; A0,A1=-24,52       # terrasses : rayon du mur, sol au-dessus, sol en dessous ; angles depuis -x vers -z
def catmull(P_,pas=1.):
    P_=np.array(P_,float); Q=np.vstack([2*P_[0]-P_[1],P_,2*P_[-1]-P_[-2]]); o=[]
    for i in range(1,len(Q)-2):
        a,b,c,d=Q[i-1:i+3]; n=max(4,int(np.linalg.norm((c-b)[:2])/pas))
        for t in np.arange(n)/n: o.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3))
    return np.array(o+[P_[-1]])
ALLEE=catmull([(-44,622,.42),(-44,636,.55),(-42,652,2.),(-32,672,5.5),(-10,690,10),(20,700,15),(46,714,20),(58,736,25.5),(52,758,30),(35,771,33),(29.6,783,34),(29.2,794.5,34.05)])
CHUTE=catmull([(66,816,34),(82,806,33.4),(98,796,27),(116,785,19),(132,775,12.6),(148,765,9.2),(160,758,8.4),(172,751,7.6)])
SENTIER=catmull([(70,842,34),(94,850,31),(118,858,24),(134,872,15),(132,888,8.6),(122,902,8.6),(110,916,10),(92,930,17),(66,946,25),(38,958,30),(14,962,30)])
def pres(P_):   # distance au chemin ; hauteur et avancement moyennes sur les points les plus proches, sans saut au milieu d'un virage
    q=np.stack([np.hypot(X-p[0],Z-p[1]) for p in P_[::2]]); d=q.min(0); si=2.+.35*d; w=np.exp(-(q**2-d**2)/(2*si**2)); w/=w.sum(0); return d,np.tensordot(P_[::2,2],w,(0,0)),np.tensordot(np.arange(0,len(P_),2)/len(P_),w,(0,0))
falaise=lambda x:878+7*np.sin(x/47.)+3.5*np.sin(x/17.+1)
# --- le fond : pres vallonnes, cretes boisees autour
H=8.+2.4*bruit(1,34)+.7*bruit(2,15); H+=6*np.exp(-((X-178)/34)**2-((Z-700)/26)**2)+5*np.exp(-((X+150)/30)**2-((Z-668)/18)**2)
bx,bz=X+16*bruit(21,40)+5*bruit(22,14),Z+13*bruit(23,40)+4*bruit(24,14); W=S(172,318,-bx)*40; E=S(176,318,bx)*44; NN=S(906,1040,bz)*58; cr=(W**3+E**3+NN**3)**(1/3); H=H+cr*(1+.12*bruit(3,30))+S(8,30,cr)*2.6*bruit(4,20)
W=E=cr
# --- la butte de l'eglise
dx,dz=X-C[0],Z-C[1]; r=np.hypot(dx,dz); an=np.degrees(np.arctan2(-dz,-dx)); pro=L(34.,H,S(74,176,r+5*bruit(5,22)*S(70,100,r)))
ter=np.where(r<MURS[0][0]-2,34.,np.where(r<MURS[1][0]-2,28.5,np.where(r<MURS[2][0]-2,22.5,L(16.,H,S(170,204,r))))); ter=ter-.35*np.where(r<78,0,1)*S(0,28,(r-80)%30)*(r<139)

for rm,_,lo in MURS: ter=np.where((r>=rm-2)&(r<rm+1.6),lo-1.1,ter)
AO=np.interp(r,[80,109,140,170],[A0,-18.,-12.5,-9.]); wt=S(AO-9,AO,an)*(1-S(A1,A1+9,an)); H=np.maximum(H,0)*0+L(pro,ter,wt)
plat=1-S(0,14,np.maximum(np.abs(X-10)-66,np.abs(Z-824)-38)); H=L(H,34.,plat*(1-wt*(r>77.5)))
# --- falaise derriere l'eglise et ravin
zc=falaise(X); fond=6.6+.7*bruit(6,9); q=Z-zc; larg=36+6*np.sin(X/60.+.6)
rav=S(-206,-176,X)*(1-S(150,212,X)); des=S(-10.4,-7.2,q)*(1-S(larg-3,larg+14,q)); av=S(-30,-13,q)*(q<4)*S(-120,-80,X)*(1-S(80,125,X)); H=L(H,np.maximum(H,33.5+.6*bruit(7,12)),av*(1-wt*(r>80)))
H=L(H,fond,des*rav)
ruis=zc+15+5*np.sin(X/21.); dr=np.abs(Z-ruis); H=L(H,3.,(1-S(4.,8.5,dr))*rav); et=np.hypot((X+186)/1.25,Z-(falaise(-186)+15)); H=L(H,2.5,1-S(17,25,et)); H=L(H,np.minimum(H,8),(1-S(25,38,et))*.8)
berge=H.copy()
# --- chemins
for P_,w0,w1,bord in((ALLEE,9.5,38,.9),(CHUTE,6.5,27,1.),(SENTIER,3.6,13,.3)):
    d,y,k=pres(P_); H=L(y,H+bord*np.exp(-((d-w1*.8)/6)**2)*S(.12,.3,k)*(1-S(.72,.9,k)),S(w0,w1,d))
H=np.where((X>100)&(X<150)&(dr<9),np.minimum(H,L(3.,H,S(4.4,8.,dr)*.999)),H); d3=np.hypot(X-12,Z-962); H=L(30.,H,S(17,32,d3))
# --- raccord avec le Quartier : l'herbe deborde sur le sol du Quartier avec un bord irregulier, la rue continue dans le chemin
bo=.80+.30*bruit(31,7)+.22*bruit(32,3)+.055*(Z-612)
t=S(620,690,Z); H=L(np.minimum(bo,H*.6+.4),H,t); H=np.where(np.abs(X)>214,L(H,L(-3.,H,S(600,640,Z)),S(214,238,np.abs(X))*(Z<640)),H)
# on adoucit les pentes seules : ni la falaise ni les murs
do=gf(H,2.2); g1,g2=np.gradient(H,P); rai=S(.55,.95,np.hypot(g1,g2)); prot=np.clip((q>-14)*(q<10)*(rav>.05)*1.+(wt>.02)*(r>74)*(r<175)*1.,0,1); prot=gf(prot,1.); H=L(H,do,rai*(1-np.clip(prot*2,0,1)))
H=np.where((np.abs(X-11)<25.5)&(np.abs(Z-830)<25.6),33.1,H); H=np.where((np.abs(X-11)<44)&(np.abs(Z-830)<21),32.8,H); H=np.where((np.abs(X-29.2)<5.2)&(Z>793)&(Z<812),32.8,H); d,y,k=pres(ALLEE); H=L(y-1.0,H,S(6.,9.6,d)); ax=np.abs(X+44); H=np.where((Z<=620)&(ax<12.5),-1.6,H); H=np.where((Z>620)&(Z<642)&(ax<8),-1.1,np.where((Z>620)&(Z<640)&(ax<12.5),np.where(Z<628,-.6,.1),np.where((Z>616)&(Z<642)&(ax<17),np.maximum(H,.98),H)))
pas=X<-1e9
# --- matieres : 0 herbe 1 terre 2 gravier 3 roche 4 sous-bois 5 vase
gzz,gxx=np.gradient(H,P); pente=np.degrees(np.arctan(np.hypot(gxx,gzz))); n1,n2=bruit(8,7),bruit(9,20); M=np.zeros(X.shape,int)
bois=(cr>np.maximum(9+4*n2,6))|((q>larg+4)&(X>-190)&(X<200)); M[bois]=4; M[(n2>1.35)&(M==0)]=1; M[(Z<618+7*n1)&(np.abs(X)<240)]=1; M[(pente>40+4*n1)]=1; M[pente>56]=3
d,_,k=pres(SENTIER); M[(d<2.6+.7*n1)]=2; d,_,k=pres(CHUTE); M[(d<3+1.2*n1)&(k>.12)&(k<.8)]=1; d,_,k=pres(ALLEE); M[(d<7.6+.8*n1)]=1; par=np.maximum(np.abs(X-10)-60,np.abs(Z-824)-32); M[(par<0+1.5*n1)]=2; M[(H<5.4)&(Z>850)&(q>-6)]=5; M[(pente>58)&(H>4)]=3
M[(q>-9)&(q<7)&(rav>.3)&(pente>24)]=3
for rm,_,_ in MURS: M[(np.abs(r-rm)<7)&(wt>.4)&(M==3)]=0; M[(np.abs(r-rm-2.6)<1.6+.6*n1)&(wt>.5)]=1
h=lambda x,z:map_coordinates(H,[(np.atleast_1d(z)-Z0)/P,(np.atleast_1d(x)-X0)/P],order=1,mode='nearest')
if __name__=='__main__':
    np.savez('/home/claude/eg34/relief.npz',H=H,M=M,X=X,Z=Z); print(H.min(),H.max(),np.percentile(pente,[50,90,99]))
    col=np.array([(62,78,38),(100,90,71),(116,102,82),(126,124,116),(70,58,42),(60,56,44)],float)[M]; n=np.dstack([-gxx,np.ones_like(H),-gzz]); n/=np.linalg.norm(n,axis=2)[...,None]; l=np.clip(n@(np.array([-.5,.7,-.5])/1.),0,1.2); I=(col*(.35+.95*l)[...,None])
    c=(np.floor(H/5)!=np.floor(np.roll(H,1,0)/5))|(np.floor(H/5)!=np.floor(np.roll(H,1,1)/5)); I[c]*=.72; I=cv2.resize(I.clip(0,255).astype(np.uint8)[...,::-1],None,fx=4,fy=4)[::-1].copy()
    pt=lambda x,z:(int((x-X0)/P*4),int(I.shape[0]-(z-Z0)/P*4)); cv2.rectangle(I,pt(-38,850),pt(58,802),(255,255,255),2)
    for x in range(-300,301,50): cv2.putText(I,str(x),pt(x,624),0,.45,(255,255,255),1)
    for z in range(650,1018,50): cv2.putText(I,str(z),pt(-299,z),0,.45,(255,255,255),1)
    cv2.imwrite('/tmp/carte.png',I)
    ex=lambda t,x0,x1,z0,z1:print(t,'\n',H[int((z0-Z0)/P):int((z1-Z0)/P)+1:2,int((x0-X0)/P):int((x1-X0)/P)+1:3].round(1))
    ex('sortie',-74,-14,600,650); ex('falaise',-130,150,866,890)
