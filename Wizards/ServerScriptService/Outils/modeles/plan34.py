import sys; sys.path[:0]=['/home/claude/eg34','/home/claude/skill/roblox-atelier/scripts']
import numpy as np,math,glb,base64,random
import relief34 as R
from relief34 import *
from formes34 import *
import subprocess,json
UV0,TU=eval(open('/home/claude/eg34/uvrue.txt').read())
rg=random.Random(5); pose=[]     # {nom,x,y,z,lacet,tangage,ex,ey,ez}
def P_(n,x,y,z,a=0,t=0,e=(1,1,1)): pose.append((n,round(float(x),2),round(float(y),2),round(float(z),2),round(math.degrees(a),1),round(math.degrees(t),1),*[round(float(k),3) for k in e]))
hh=lambda x,z:float(R.h(x,z)[0])
# lacet a : l'axe x du modele pointe vers (cos a, 0, -sin a) dans Roblox
def mur(A,B,n,y0=None,y1=None):
    A,B=np.array(A,float),np.array(B,float); d=B-A; l=np.hypot(*d); a=math.atan2(-d[1],d[0]); c=(A+B)/2; ya=hh(*A) if y0 is None else y0; yb=hh(*B) if y1 is None else y1; P_(n+rg.choice(('','B')),c[0],(ya+yb)/2,c[1],a+(math.pi if rg.random()<.5 else 0)*0,math.atan2(yb-ya,l),(math.hypot(l,yb-ya)/8*1.005,1,1))
pol=lambda ra,an:(C[0]-ra*math.cos(math.radians(an)),C[1]-ra*math.sin(math.radians(an)))
# --- murs des terrasses : un arc chacun, coupe par un escalier
ESC=[[8,37],[24],[2,42]]
for (rm,hi,lo),es in zip(MURS,ESC):
    rr=rm-.4; g=math.degrees(4.6/rr); bornes=[{80:-25,109:-17.5,140:-11.5}[rm]]+[v for e in es for v in(e-g,e+g)]+[A1+2]
    for i in range(0,len(bornes),2):
        a,b=bornes[i],bornes[i+1]; n=max(1,round(math.radians(b-a)*rr/8)); t=np.linspace(a,b,n+1)
        for u,v in zip(t,t[1:]): mur(pol(rr,u),pol(rr,v),'MurHaut',hi-6.05,hi-6.05)
        for u in(a,b): x,z=pol(rr,u); P_('Borne',x,hi-3.7,z,math.radians(u)+math.pi/2,0,(1.25,1,1.15))
    for e in es:
        x,z=pol(rr+10.4,e); d=C-np.array([x,z]); P_('Marches',x,lo-.05,z,math.atan2(-d[0],-d[1]),0,(1.08,(hi-lo+.15)/6.,1))
# --- murets : le cimetiere en haut, les pres en bas, le long du chemin
def suite(L_,trous=(),n='MurBas'):
    L_=[np.array(p,float) for p in L_]
    for A,B in zip(L_,L_[1:]):
        k=max(1,round(np.hypot(*(B-A))/8)); q=[A+(B-A)*i/k for i in range(k+1)]
        for u,v in zip(q,q[1:]):
            m=(u+v)/2
            if any(math.hypot(m[0]-x,m[1]-z)<w for x,z,w in trous): continue
            mur(u,v,n)
def bornes(*L_):
    for x,z in L_: P_('Borne',x,hh(x,z)-.1,z,0)
suite([(-44,768),(-20,774),(6,778),(17,781)]); suite([(38.6,783.4),(60,787),(74,794),(80,802)]); suite([(79,828),(81,838)]); bornes((17.6,781.2),(37.6,783.2),(80.4,803),(79,827),(81,839))
suite([(76,850),(60,862),(30,867),(0,868),(-24,866)],n='MurBas'); bornes((-24,866),(76,850))
suite([(-150,646),(-118,664),(-88,682),(-66,690)]); suite([(-150,646),(-176,676),(-196,716),(-200,760),(-190,800)],trous=((-197,738,7),)); bornes((-66,690),(-190,801))
suite([(70,664),(104,676),(140,682),(178,690),(200,716)],trous=((122,679,6),)); suite([(140,682),(146,712),(140,742)],trous=((145,700,5),)); suite([(200,716),(196,760),(200,800)]); suite([(70,664),(74,690),(80,712)],trous=()); bornes((70,664),(80,712),(140,743),(200,801))
suite([(-26,650),(-12,668),(8,682),(30,690)]); suite([(-66,640),(-60,664)]); bornes((-27,649),(31,690.5))
# --- la falaise : une seule paroi en couches, avec un rebord a mi-hauteur ou se hisser
XF0,XF1=-134.,123.; xf=np.arange(XF0,XF1+.1,2.55); nf=len(xf); dz_=np.gradient(np.array([falaise(x) for x in xf]),xf); nq=np.stack([-dz_,np.ones(nf)],1); nq/=np.linalg.norm(nq,axis=1)[:,None]
haut=np.array([hh(x,falaise(x)-11.5) for x in xf]); haut=np.convolve(np.pad(haut,2,mode='edge'),np.ones(5)/5,'valid'); pied=np.array([min(hh(x,falaise(x)+9),7.) for x in xf])-2.2; tot=haut-pied; reb=pied+2.2+np.clip((tot-2.2)*.46,1.,12.6)
RF=np.random.RandomState(12); ga=np.minimum(S(0,16,xf-XF0),S(0,12,XF1-xf)); basq=Champ(4,.09); fin=Champ(6,.55)
bw=np.cumsum(np.r_[0,np.random.RandomState(77).uniform(7,15,60)]); bi=np.searchsorted(bw,xf-XF0+.01); br=np.random.RandomState(78); BU=[br.uniform(-1.3,.75,80),br.uniform(-1.2,.8,80)]
fr_=np.minimum(xf-XF0-bw[bi-1],bw[bi]-(xf-XF0)); CR=[-.75*np.exp(-(fr_/1.0)**2)]
def rang(y0,y1,q0,nl,g,recul):
    """y0,y1 : bas et haut (par colonne) ; q0 : avancee ; nl couches"""
    o=[]; f=np.r_[0,np.cumsum(RF.uniform(.65,1.35,nl))]; f/=f[-1]
    for k in range(nl):
        w=RF.uniform(5,9); c=RF.normal(0,.42,60); i=((xf-XF0+RF.uniform(0,9))/w).astype(int); de=c[i]+RF.normal(0,.10,nf); a,b=y0+(y1-y0)*f[k],y0+(y1-y0)*f[k+1]
        for y,t in((a+.03,-.22),(a+(b-a)*.14,0.),(b-(b-a)*.18,.02),(b-.05,-.16)):
            q=q0-recul*(f[k]+f[k+1])/2+de+.55*basq(np.stack([xf,y*.6,0*y],1))+t+BU[g-1][bi]+CR[0]+.10*fin(np.stack([xf,y,0*y+g],1)); o.append((q,y))
    return o
col=rang(pied,reb,5.6,7,1,1.3)
q,y=col[-1]; col+=[(q-.5,reb+.02),(np.full(nf,2.6),reb+.12+.05*fin(np.stack([xf,xf*0,xf*0],1))),(np.full(nf,-.6),reb+.22),(np.full(nf,-2.2),reb+.30)]
col+=rang(reb+.1,haut+.12,-1.,8,2,1.2); q,y=col[-1]; col+=[(q-.6,haut+.22),(np.full(nf,-5.2),haut+.20),(np.full(nf,-8.),haut+.10),(np.full(nf,-10.5),haut-1.1)]
GF=[]
for q,y in col:
    q=-12+(q+12)*(.25+.75*ga); y=y-2.6*(1-ga); GF.append(np.stack([xf+nq[:,0]*q,y,np.array([falaise(x) for x in xf])+nq[:,1]*q],1))
GF=np.array(GF).transpose(1,0,2); VF=grille(GF); 
F_=np.cross(VF[:,1]-VF[:,0],VF[:,2]-VF[:,0]); ref=VF.mean(1)*[1,0,1]; ref=np.stack([0*ref[:,0],np.full(len(VF),8.),np.array([falaise(x) for x in VF.mean(1)[:,0]])-22],1); 
if ((F_*np.stack([0*F_[:,0],F_[:,1]*0+.6,F_[:,2]*0+1],1)).sum(1)<0).mean()>.5: VF=VF[:,::-1]
NF=lisse(VF,38); UF=boite_uv(VF,12.); monde=[]; cx_=VF.mean(1)[:,0]
for i in range(4):
    k=(cx_>=XF0+(XF1-XF0)*i/4-3*(i==0))&(cx_<XF0+(XF1-XF0)*(i+1)/4+3*(i==3)); monde.append(maille('W_Paroi%d__roche'%(i+1),VF[k],U=UF[k],N=NF[k]))
paroi=[]; x=XF0+8
while x<XF1-5:
    i=int(np.argmin(np.abs(xf-x))); L_=9.; a=math.atan2(-dz_[i],1); 
    for qa,qb,ya,yb in((-12.,4.6,pied[i]-1,reb[i]+.12),(-12.,-1.75,reb[i],haut[i]+.18)):
        if yb-ya<1: continue
        qm=(qa+qb)/2; paroi.append([round(float(v),2) for v in(xf[i]+nq[i,0]*qm,(ya+yb)/2,falaise(xf[i])+nq[i,1]*qm,math.degrees(a),L_*math.hypot(1,dz_[i])+.4,yb-ya,qb-qa)])
    x+=9.
# autre rive
x=-104.
while x<78:
    zc=float(falaise(x))+36+6*math.sin(x/60.+.6)+4.5; t=hh(x,zc+9)
    if t>12: P_('Falaise1' if rg.random()<.7 else 'Bloc1',x,t-12.6 if t>17 else t-11.6,zc+rg.uniform(-1,1),math.pi*(rg.random()<.5)+rg.uniform(-.25,.25),0,(1,1,1))
    x+=rg.choice((13.5,14.5,21))
# piliers du ravin : on saute de l'un a l'autre depuis le bord
for x,z,s in((-23,12.6,1.14),(-20,26.8,1.),(66,12.6,1.12),(56,26,.97),(74,31,.74)): zc=float(falaise(x)); P_('Pilier1',x,hh(x,zc+z)-1.6,zc+z,rg.uniform(0,6),0,(1.05,s,1.05))
# dalles : gue et petit pont
for x in(-92,-88,-84): z=float(falaise(x))+15+5*math.sin(x/21.)+(x+88)*0+ {-92:-4.4,-88:0,-84:4.4}[x]; P_('Dalle',x,2.7,z,rg.uniform(0,6),0,(.42,.85,.45))
z=float(falaise(131))+15+5*math.sin(131/21.); P_('Dalle',130.5,6.2,z,math.pi/2+.15,0,(1.85,.72,.8))
# blocs epars, au pied des rochers et dans les pres
def bloc(x,z,s=1.,n=None): n=n or rg.choice(('Bloc1','Bloc2','Bloc2')); P_(n,x,hh(x,z)-(.9 if n=='Bloc1' else .7)*s,z,rg.uniform(0,6.28),rg.uniform(-.09,.09),(s*rg.uniform(.85,1.2),s*rg.uniform(.8,1.15),s*rg.uniform(.85,1.2)))
for x in np.arange(-110,125,9.): zc=float(falaise(x)); bloc(x+rg.uniform(-3,3),zc+rg.uniform(8.8,10.8),rg.uniform(.5,1.),'Bloc2')
# tors : trois groupes d'escalade dans les pres
for cx,cz in((176,722),(-172,742),(-120,652)):
    y=hh(cx,cz); P_('Falaise1',cx,y-3.6,cz,rg.uniform(0,6),0,(.9,1,1)); P_('Falaise2',cx+9,hh(cx+9,cz+7)-3.4,cz+7,rg.uniform(0,6),0,(.85,.98,.9)); P_('Bloc1',cx-10,hh(cx-10,cz-4)-.8,cz-4,rg.uniform(0,6)); P_('Dalle',cx-4,hh(cx-4,cz-10)-.9,cz-10,rg.uniform(0,6),0,(.8,1.1,.8)); bloc(cx+4,cz-8,.9,'Bloc2')
for i in range(900):
    x,z=rg.uniform(-280,285),rg.uniform(660,1005); m=M[int((z-Z0)/P),int((x-X0)/P)]
    if m in(0,3,4) and max(abs(x-10)-78,abs(z-824)-50)>0 and sum(1 for p in pose if p[0].startswith('Bloc'))<92 and min(math.hypot(p[1]-x,p[3]-z) for p in pose)>13 and pres(ALLEE)[0][int((z-Z0)/P),int((x-X0)/P)]>14 and pres(CHUTE)[0][int((z-Z0)/P),int((x-X0)/P)]>12 and pres(SENTIER)[0][int((z-Z0)/P),int((x-X0)/P)]>8: bloc(x,z,rg.uniform(.6,1.3))
# --- arbres et touffes
arb=[]; roc=[(p[1],p[3]) for p in pose if not p[0].startswith(('Mur','Borne'))]; mu=[(p[1],p[3]) for p in pose if p[0].startswith(('Mur','Borne','Marches'))]; dA,dC,dS=[pres(q)[0] for q in(ALLEE,CHUTE,SENTIER)]
def libre(x,z,d,dm): return all(math.hypot(a-x,b-z)>d for a,b in roc) and all(math.hypot(a-x,b-z)>dm for a,b in mu)
def arbre(n,x,z,s): arb.append((n,round(x,1),round(hh(x,z)-.5,2),round(z,1),round(rg.uniform(0,360)),round(s,2)))
for n,x,z,s in(('Mort',-112,790,1.),('Mort',-66,742,.85),('Mort',-92,846,.9),('Tilleul',60,770,.95),('Platane',-52,778,.9),('Automne',-138,828,.85),('Automne',84,730,1.),('Tilleul',-74,656,.9),('Automne',118,722,.9),('Platane',160,664,1.),('Tilleul',182,776,1.)): arbre(n,x,z,s)
for i in range(9000):
    if len(arb)>128: break
    x,z=rg.uniform(-292,294),rg.uniform(640,1012); j,k=int((z-Z0)/P),int((x-X0)/P); gz_,gx_=np.gradient(H[max(j-1,0):j+2,max(k-1,0):k+2],P) if 0<j<H.shape[0]-1 and 0<k<H.shape[1]-1 else (np.ones((3,3))*9,)*2; pe=math.hypot(gz_[1,1],gx_[1,1])
    if M[j,k] not in(4,1) or pe>.85 or cr[j,k]<4 or min(dA[j,k],dC[j,k])<16 or dS[j,k]<8 or not libre(x,z,8,6) or min(math.hypot(a[1]-x,a[3]-z) for a in arb)<15.5+(z>980)*0: continue
    if math.hypot(x-12,z-962)<20: continue
    arbre(rg.choice(('Platane','Tilleul','Automne','Tilleul','Platane','Mort')),x,z,rg.uniform(.82,1.12))
her=[]
for i in range(6000):
    if len(her)>=210: break
    x,z=rg.uniform(-215,215),rg.uniform(634,935); j,k=int((z-Z0)/P),int((x-X0)/P)
    if M[j,k]!=0 or H[j,k]<5.6 and z>850 or not libre(x,z,4.5,2.6): continue
    pr=min([math.hypot(a-x,b-z) for a,b in mu+roc]); 
    if pr>7 and rg.random()<.8: continue
    if her and min(math.hypot(a[0]-x,a[2]-z) for a in her)<3: continue
    her.append((round(x,1),round(hh(x,z)-.12,2),round(z,1),round(rg.uniform(0,360)),round(rg.uniform(.8,1.35),2)))
print(len(pose),'pieces',len(arb),'arbres',len(her),'touffes')
# --- le chemin : la rue du Quartier continue, puis se resserre ; les trottoirs tournent et s'enfoncent dans l'herbe
prof=lambda d:.24*(1-(1-np.clip(d/8.,0,1))**2)
pp=ALLEE; s_=np.r_[0,np.cumsum(np.hypot(*np.diff(pp[:,[0,1]],axis=0).T))]; n=int(s_[-1]/2.2); u=np.linspace(0,s_[-1],n+1); c=np.stack([np.interp(u,s_,pp[:,i]) for i in range(3)],1); c[:,2]=np.convolve(np.pad(c[:,2],2,mode='edge'),np.ones(5)/5,'valid'); t=np.gradient(c[:,:2],axis=0); t[0]=(0,1); t/=np.linalg.norm(t,axis=1)[:,None]; no=np.stack([-t[:,1],t[:,0]],1); nn=np.random.RandomState(3); w=np.interp(u,[0,14,34],[6.,6.,4.9]); base=L(.301,c[:,2]-.02,S(3,30,u))
fr=np.array([-1.,-.86,-.6,-.3,0,.3,.6,.86,1.]); je=np.interp(u,[0,14,30],[0,0,1]); G=[];B=[[],[]]
for i in range(n+1):
    ws=[w[i]+je[i]*nn.uniform(-.3,.3) for _ in(0,1)]; e=[a*ws[int(a>0)] for a in fr]; G.append([(c[i,0]+no[i,0]*k,base[i]+prof(w[i]-abs(k)+.0),c[i,1]+no[i,1]*k) for k in e]+[])
    for sg in(0,1): m=1 if sg else -1; B[sg].append([(c[i,0]+no[i,0]*m*(ws[sg]+o),base[i]+y,c[i,1]+no[i,1]*m*(ws[sg]+o)) for o,y in((-.35,-.10),(.0,.06),(.9,.02),(2.4,-.32),(4.2,-1.2))])
G=np.array(G); K0=UV0; UV=np.array([[(K0[0]+K0[1]*fr[j]*w[i]/11.,K0[2]+K0[3]*u[i]/11.) for j in range(len(fr))] for i in range(n+1)])
def ruban(nom,G,UV,k):
    o=[]; m=int(np.ceil((len(G)-1)/k))
    Vt=[];Ut=[];ii=[]
    for i in range(len(G)-1):
        for j in range(G.shape[1]-1):
            Q=[(i,j),(i,j+1),(i+1,j+1),(i+1,j)]
            for tr in((0,1,2),(0,2,3)):
                p=np.array([G[Q[z]] for z in tr]); uu=[UV[Q[z]] for z in tr]
                if np.cross(p[1]-p[0],p[2]-p[0])[1]<0: p=p[::-1]; uu=uu[::-1]
                Vt.append(p);Ut.append(uu);ii.append(i//m)
    Vt,Ut,ii=np.array(Vt),np.array(Ut),np.array(ii); N=lisse(Vt,60)
    for a in range(k): o.append(maille(nom(a+1),Vt[ii==a],U=Ut[ii==a],N=N[ii==a]))
    return o
monde+=ruban(lambda a:'W_Allee%d__paves'%a,G,UV,3)
for sg in(0,1): b=np.array(B[sg]); monde+=ruban(lambda a:'W_Bord%d%d__terre'%(sg,a),b,b[:,:,[0,2]]/19.,3)
prf=[(-1.9,float(prof(1.9))+.03,.998),(0.,.02,.744),None,(0.,.0,.738),(0.,.33,.664),None,(0.,.33,.658),(.09,.42,.646),(.78,.435,.522),None,(.78,.435,.517),(1.7,.455,.40),(4.6,.50,.003)]
for sg in(-1,1):
    x0=-44+sg*6.; p=[(x0,622+1.25*i) for i in range(9)]; r_=6.; z1=632.; p+=[(x0+sg*r_*(1-math.cos(a)),z1+r_*math.sin(a)) for a in np.linspace(0,math.pi/2,9)[1:]]+[(x0+sg*(r_+2*i),z1+r_) for i in(1,2,3)]
    p=np.array(p); d=np.gradient(p,axis=0); d/=np.linalg.norm(d,axis=1)[:,None]; o_=np.stack([d[:,1],-d[:,0]],1)*sg; sl=np.r_[0,np.cumsum(np.hypot(*np.diff(p,axis=0).T))]; ut=TU[sg][0]+TU[sg][1]*sl; en=.301-np.interp(sl,[0,12,19,26],[0,0,.45,2.2]); bd=[[]]
    for q_ in prf+[None]:
        if q_ is None:
            if len(bd[-1])>1: b=np.array([a[0] for a in bd[-1]]).transpose(1,0,2); uv=np.array([a[1] for a in bd[-1]]).transpose(1,0,2); monde+=[('tr',sg,b,uv)]
            bd.append([]); continue
        o,y,v=q_; pt=p+o_*np.minimum(o,5.9)*1.; bd[-1].append((np.stack([pt[:,0],y+en,pt[:,1]],1),np.stack([ut,np.full(len(ut),v)],1)))
    e=np.stack([np.stack([(p+o_*k)[:,0],en+y,(p+o_*k)[:,1]],1) for k,y in((4.55,.49),(5.2,.44),(5.9,.05))],1); monde+=ruban(lambda a:'W_Rive%d__terre'%(sg+1),e,e[:,:,[0,2]]/19.,1)
tr=[m for m in monde if isinstance(m,tuple)]; monde=[m for m in monde if not isinstance(m,tuple)]
for sg in(-1,1):
    P1=[ruban(lambda a:'x',b,uv,1)[0] for _,g_,b,uv in tr if g_==sg]; monde.append(maille('W_Trottoir%d__trottoir'%(sg+1),np.concatenate([a['V'] for a in P1]),U=np.concatenate([a['U'] for a in P1]),N=np.concatenate([a['N'] for a in P1])))
# collisions du chemin : une plaque tous les 4,4 studs ; et les trottoirs
allee=[]
for i in range(0,n-1,2):
    a_,b_=c[i],c[min(i+2,n)]; ya,yb=base[i]+.17,base[min(i+2,n)]+.17; d=b_[:2]-a_[:2]; l=math.hypot(*d); m=(a_+b_)/2; allee.append([round(float(v),2) for v in(m[0],(ya+yb)/2,m[1],math.degrees(math.atan2(-d[1],d[0])),math.degrees(math.atan2(yb-ya,l)),l+1.1,2*w[i]+.9)])
for sg in(-1,1): allee.append([-44+sg*8.6,.79,628.4,90,0,13.,5.2])
# --- grille des hauteurs, cases de 4 studs, a partir de z=620
nx,nz=150,105; HC=np.zeros((nz,nx)); MC=np.zeros((nz,nx),int)
for j in range(nz):
    for i in range(nx):
        x,z=X0+4*i+2,600+4*j+2; HC[j,i]=np.mean(R.h(np.array([x-1,x+1,x-1,x+1,x]),np.array([z-1,z-1,z+1,z+1,z]))); MC[j,i]=M[min(max(int((z-Z0)/P),0),H.shape[0]-1),int((x-X0)/P)]
# sous le chemin pave, le sol passe juste en dessous
c62='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'; v=np.clip(np.round((HC+4)*40),0,4095).astype(int); txt=''.join(c62[k>>6]+c62[k&63] for k in v.ravel()); mt=''.join(map(str,MC.ravel()))
q=lambda t:'{'+','.join('"%s"'%k if isinstance(k,str) else ('%g'%k) for k in t)+'}'
open('/home/claude/eg34/PlanEglise.luau','w').write('-- calcule par plan33.py : hauteurs (cases de 4 studs), matieres, pieces, arbres, touffes d\'herbe\nreturn { nx = %d, nz = %d, x0 = %d, z0 = 600, eau = 4.8,\n\th = "%s",\n\tm = "%s",\n\tparoi = {%s},\n\tallee = {%s},\n\tpieces = {%s},\n\tarbres = {%s},\n\therbes = {%s} }\n'%(nx,nz,X0,txt,mt,','.join(map(q,paroi)),','.join(map(q,allee)),','.join(map(q,pose)),','.join(map(q,arb)),','.join(map(q,her))))
FL=np.array([-1,1,-1.])
import copy; W2=[dict(m,V=m['V']*FL,N=m['N']*FL) for m in monde]
glb.ecrire('/mnt/user-data/outputs/lot34/monde34.glb',W2); print([(m['nom'],len(m['V'])) for m in monde]); import pickle; pickle.dump((monde,pose),open('monde.pkl','wb')); np.save('/mnt/user-data/outputs/lot34/H.npy',H.astype('f4'))
