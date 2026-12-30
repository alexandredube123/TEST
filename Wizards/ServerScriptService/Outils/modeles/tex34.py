# pierres de l'eglise et des murs, d'apres les dessins : grosses pierres arrondies, joints fins, teintes calmes
import sys; sys.path.insert(0,'/home/claude/rue')
import numpy as np,cv2
src=open('/home/claude/rue/tex.py').read().split('# ------------------------------------------------ paves')[0]; exec(src)
O='/mnt/user-data/outputs/lot34/'
yy,xx=np.mgrid[:N,:N].astype(np.float32)
def pierres(g,nr,cols,P,nom,ech,joint,rond=16,jx=.24,mou=.5,base=True,contr=.08,suie=0.,wob=4.,JC=(70,68,60.),bo=.66):
    R=np.random.RandomState(g); ys=np.r_[0,np.sort(np.arange(1,nr)/nr*N+R.uniform(-.16,.16,nr-1)*N/nr),N]; wx,wy=bruit(R,18)*wob+bruit(R,6)*1.0,bruit(R,18)*wob*.7+bruit(R,6)*.9
    D,I,X,Y,n=rangees(R,ys,[int(R.choice(cols)) for _ in range(nr)],wx,wy,N,N,jx,rond,2.4); P=np.array(P,float); pc=R.choice(len(P),n); val=R.normal(1,contr,n); d=np.clip(D,0,None); dome=1-np.exp(-d/9.); G=fbm(R,((1.1,.5),(4,.8),(14,1.))); f=fbm(R,((50,1),(120,1.2)))
    H=dome*(1+R.normal(0,.10,n)[I])+.055*G*dome
    C=P[pc[I]]*val[I][...,None]*(1+.045*G+.05*f)[...,None]; C*=(1-.09*Y*dome)[...,None]                       # chaque pierre : plus claire en haut
    C*=(1+.10*np.exp(-((d-7)/4.)**2)*np.clip(-Y,0,1))[...,None]; C*=(bo+(1-bo)*np.clip(d/6,0,1))[...,None]
    cr=np.abs(bruit(R,9)*.6+bruit(R,30))<.022; C[cr&(d>8)&((I%5)==0)]*=.80
    a=np.clip((D+joint)/2.,0,1)[...,None]; J=np.array(JC,float)*(1+.10*G)[...,None]; C=J*(1-a)+C*a; H=H*a[...,0]
    m=np.clip(fbm(R,((7,1),(30,1.4)))-1.05+(np.clip((yy/N-.80)/.2,0,1)*1.3 if base else 0)-.2*(Y>0),0,1)[...,None]*mou; C=C*(1-m)+np.array([92,100,62.])*(1+.12*bruit(R,1.6))[...,None]*m
    li=np.clip(fbm(R,((4,1),(13,1)))-1.6,0,.5)[...,None]*a; C=C*(1-li)+np.array([176,174,154.])*li
    if suie: s=np.clip(fbm(R,((40,1),(100,1)))-.4,0,1)*suie; C*=(1-s)[...,None]
    rendre(H,C,nom,ech,.90-.04*dome)
MUR=[(134,130,112),(124,122,106),(142,136,116),(116,116,104),(130,124,104),(120,118,100)]
pierres(41,10,[5,5,6,6,7],MUR,'wz_mur2',5.5,1.2,rond=22,jx=.26,wob=5.)
EGL=[(150,140,118),(142,134,114),(156,146,122),(134,128,112),(146,136,112),(138,130,108)]
pierres(77,20,[9,10,11,12],EGL,'wz_eglise',3.2,.8,rond=9,jx=.24,mou=.18,base=False,contr=.05,suie=.18,wob=1.5,JC=(112,105,90.),bo=.84)
# dalle taillee : encadrements, chaperons
R=np.random.RandomState(5); G=fbm(R,((1.,.5),(3,.8),(12,1.),(50,1))); C=np.array([158,150,130.])*(1+.055*G+.05*fbm(R,((60,1),(140,1))))[...,None]; t=np.clip(fbm(R,((3,1),(9,1)))-1.7,0,1); C*=(1-.35*t)[...,None]
m=np.clip(fbm(R,((8,1),(40,1.3)))-1.0,0,1)[...,None]*.45; C=C*(1-m)+np.array([104,110,74.])*m; li=np.clip(fbm(R,((5,1),(16,1)))-1.5,0,.5)[...,None]; C=C*(1-li)+np.array([184,180,158.])*li; rendre(.12*G-.4*t,C,'wz_dalle',2.6,.9+0*G)
# dallage : grandes dalles inegales
R=np.random.RandomState(19); nr=6; ys=np.r_[0,np.arange(1,nr)/nr*N+R.uniform(-22,22,nr-1),N]; D,I,X,Y,n=rangees(R,ys,[int(R.choice([3,4,4,5])) for _ in range(nr)],bruit(R,30)*2.5,bruit(R,30)*2.5,N,N,.26,10,3.); d=np.clip(D,0,None); G=fbm(R,((1.2,.5),(5,.8),(20,1.),(70,1))); P=np.array([(132,126,110),(122,118,104),(140,132,112),(114,112,102)],float); C=P[R.randint(0,4,n)[I]]*R.normal(1,.05,n)[I][...,None]*(1+.06*G)[...,None]; C*=(.72+.28*np.clip(d/8,0,1))[...,None]; a=np.clip((D+1)/2,0,1)[...,None]; C=np.array([58,55,48.])*(1-a)+C*a; H=(1-np.exp(-d/5.))*(1+R.normal(0,.05,n)[I])+.05*G; rendre(H,C,'wz_dallage',3.4,.80+.05*G)
# enduit : chaux passee sur la pierre, qui se voit par endroits
R=np.random.RandomState(23); G=fbm(R,((2,.6),(8,.9),(30,1),(90,1.2))); C=np.array([164,157,140.])*(1+.05*G)[...,None]; H=.10*G; e=cv2.imread(O+'wz_eglise_c.png')[...,::-1].astype(float); k=np.clip((fbm(R,((16,1),(70,1.5)))-1.55)*5,0,1)[...,None]; bord=np.clip(1-np.abs(k-.5)*2,0,1); C=C*(1-k)+e*1.02*k; C*=1-.16*bord; H=H*(1-k[...,0])-.35*k[...,0]; hu=np.clip(fbm(R,((40,1),(120,1)))-.7,0,1)[...,None]*.25; C*=1-hu*np.array([.8,.75,.9]); rendre(H,C,'wz_enduit',2.4,.93+0*G)
# vitrail : losanges de verre pale sertis de plomb
R=np.random.RandomState(3); n=8; u=(xx+yy*.62)/N*n; v=(xx-yy*.62)/N*n; 
yy2=yy*1.; u=xx/N*n+yy/N*5; v=xx/N*n-yy/N*5; fu,fv=u%1,v%1; d=np.minimum(np.minimum(fu,1-fu),np.minimum(fv,1-fv)); i=(np.floor(u).astype(int)*7+np.floor(v).astype(int)*13)%64; P=np.array([(206,214,206),(196,208,206),(214,214,192),(184,200,204),(220,210,176),(176,196,186),(204,186,150),(168,184,200)],float); C=P[R.randint(0,8,64)[i]]*R.normal(1,.06,64)[i][...,None]*(1+.05*fbm(R,((6,1),(30,1))))[...,None]; a=np.clip((d-.045)/.02,0,1)[...,None]; C=np.array([44,46,46.])*(1-a)+C*a; rendre(np.clip(1-d/.07,0,1)*.6,C,'wz_vitrail',2.,.35+.5*(1-a[...,0]))
# chene : fibres fines dans le sens de u, planches discretes
R=np.random.RandomState(61); f=np.zeros((N,N),np.float32)
def fibre(sx,sy): q=cv2.GaussianBlur(np.tile(R.randn(N,N).astype(np.float32),(3,3)),(0,0),sigmaX=sx,sigmaY=sy)[N:2*N,N:2*N]; return q/q.std()
G=.5*fibre(34,.7)+.6*fibre(60,1.8)+.5*fibre(90,5)+.35*fibre(60,30); nb=4; b=(yy//(N/nb)).astype(int); G+=R.normal(0,.55,nb)[b]; j=np.minimum(yy%(N/nb),N/nb-yy%(N/nb)); C=np.array([126,102,76.])*(1+.12*G)[...,None]; po=np.clip(fibre(16,.6)-1.5,0,1); C*=(1-.35*po)[...,None]; C*=(.62+.38*np.clip(j/3.5,0,1))[...,None]; rendre(.25*G*.4-.3*po-.5*np.clip(1-j/3.,0,1),C,'wz_chene',2.6,.78+0*G)
# ardoises : rangs qui se recouvrent, ombre sous chaque rang
R=np.random.RandomState(88); nr=16; hr=N/nr; k=(yy//hr).astype(int); v=(yy%hr)/hr; nc=14; de=np.where(k%2,.5,0.); u=(xx/N*nc+de)%nc; i=u.astype(int); fu=u-i; id_=(k*nc+i); n=nr*nc; val=R.normal(1,.09,n)[id_]; P=np.array([(86,92,102),(78,84,94),(94,98,104),(82,86,88),(90,90,96)],float); C=P[R.randint(0,5,n)[id_]]*val[...,None]; G=fbm(R,((1.,.5),(3,.8),(12,1.),(60,1.))); C*=(1+.06*G)[...,None]
j=np.minimum(fu,1-fu)*N/nc; bas=np.clip((1-v)*hr/3.5,0,1); C*=(.55+.45*np.clip(j/2.,0,1))[...,None]; C*=(.60+.40*np.clip(v*hr/9.,0,1))[...,None]; C*=(1+.10*np.exp(-((1-v)*hr/3.)**2))[...,None]
m=np.clip(fbm(R,((5,1),(22,1.3)))-1.35,0,1)[...,None]*.6; C=C*(1-m)+np.array([92,100,62.])*m; H=v*1.2+R.normal(0,.10,n)[id_]-.5*np.clip(1-j/2.,0,1)+.05*G; rendre(H,C,'wz_toit',2.4,.72+.05*G)
cv2.imwrite('/tmp/t34.png',np.hstack([np.tile(cv2.resize(cv2.imread(O+f'wz_{k}_c.png'),(420,420),interpolation=cv2.INTER_AREA),(2,1,1)) for k in('mur2','eglise','dalle','dallage','toit','chene')]))
