from eglise34 import *
O=Ouv; SOL=.6
# ================================================================= tour : a 2..22, s -9.2..9.2
Z='Tour'; TA0,TA1,TS=2.,22.,9.2; HT=55.6; PT=59.6
port=O(TS,5.4,-3,6.2,4.2); port.b=SOL-.2; gw=O(TS,7,13.5,20,5.6); bel=lambda u:O(u,5.4,47.4,51.2,2.6); fente=lambda u,y:O(u,.9,y,y+2.6,.7)
w=Mur((TA0,-TS),(TA0,TS),(-1,0),-3,PT,2.4,[port,gw,bel(TS)],Z); w.fenetre(gw,2)
w.bande('dalle',port.contour(),0,.7,-.4,.18); w.bande('dalle',port.contour(pied=False),.68,1.3,-.05,.5); w.bande('dalle',port.contour(),-.45,.0,-1.0,-.45)
def lattes(m,o):
    m.bande('dalle',o.contour(),-.02,.55,-.4,.12); m.bande('dalle',o.contour(pied=False),.53,1.05,-.05,.42); m.bande('dalle',[(o.u-o.w/2-.6,o.b-.2),(o.u+o.w/2+.6,o.b-.2)],-.25,.25,-.3,.35); m.bande('dalle',[(o.u,o.b),(o.u,o.h+o.m-.1)],-.2,.2,-1.0,-.4)
    y=o.b+.4
    while y<o.h+o.m-.5:
        hw=o.w/2 if y<o.h else max(.0,next((x for x in np.linspace(o.w/2,0,30) if float(o.haut(o.u+x))>y+.35),0))
        if hw>.4:
            q=[m.pt(o.u-hw,y+.5,-1.45),m.pt(o.u+hw,y+.5,-1.45),m.pt(o.u+hw,y-.1,-.5),m.pt(o.u-hw,y-.1,-.5)]; q=np.array(q); k=np.array([0,.12,0]); met(m.z,'chene',np.concatenate([face(quad(*(q+k)),(0,1,0)),face(quad(*q),(0,-1,0)),face(quad(q[3],q[2],q[2]+k,q[3]+k),m.N)]))
        y+=.72
lattes(w,bel(TS))
for sg in(-1,1):
    fs=[fente(6.,y) for y in(6,17,28,39)] if sg<0 else [fente(6.,17),fente(6,28),fente(6,39)]
    o_=O(12,3.4,15,18.6,2.4)
    m=Mur((TA0,sg*TS),(TA1,sg*TS),(0,sg),-3,PT,2.4,fs+[bel(10)]+([o_] if sg>0 else []),Z); lattes(m,bel(10))
    for f in fs: m.bande('dalle',f.contour(),-.02,.4,-.4,.08)
    if sg>0: m.fenetre(o_,1)
arcT=O(TS,9.,-3,5.8,4.2,False); arcT.b=SOL-3.; pg=O(TS+4.2,3.4,11.6,16.6,1.7,False)
e=Mur((TA1,-TS),(TA1,TS),(1,0),-3,PT,2.4,[arcT,pg,bel(TS)],Z,ext='eglise'); lattes(e,bel(TS))
# niveaux de la tour : ressauts, creneaux
for y,d in((-.2,.55),(1.2,.35),(12.4,.4),(33.,.4),(45.2,.45),(PT-3.6,.6)):
    for A,B,n in(((TA0,-TS),(TA0,TS),(-1,0)),((TA0,TS),(TA1,TS),(0,1)),((TA0,-TS),(TA1,-TS),(0,-1)),((TA1,-TS),(TA1,TS),(1,0))):
        if n==(1,0) and y<45: continue
        corniche(Z,A,B,n,y,.5,d,e=d*2)
def creneaux(z,A,B,n,y,ep,mer=2.1,vid=1.5,h=1.7):
    A,B=np.array(A,float),np.array(B,float); L=np.linalg.norm(B-A); t=(B-A)/L; k=max(2,round((L+vid)/(mer+vid))); m_=(L-(k-1)*vid)/k; al=abs(t[0])>.5
    for i in range(k):
        c=A+t*(m_/2+i*(m_+vid))-np.array(n)*ep/2; T=(m_,h,ep) if al else (ep,h,m_); met(z,'eglise',pave((c[0],y+h/2-.15,c[1]),(T[0],h+.3,T[2]),.03)); met(z,'dalle',pave((c[0],y+h+.16,c[1]),(T[0]+.4,.36,T[2]+.4),.12)); col((c[0],y+h/2+.15,c[1]),(T[0],h+.3,T[2]))
    c=(A+B)/2-np.array(n)*ep/2
for A,B,n in(((TA0,-TS),(TA0,TS),(-1,0)),((TA1,-TS),(TA1,TS),(1,0)),((TA0+2.4+1.5,TS),(TA1-3.9,TS),(0,1)),((TA0+3.9,-TS),(TA1-3.9,-TS),(0,-1))): creneaux(Z,A,B,n,PT,2.4 if False else 1.4)
# contreforts d'angle
for a,s,n in((TA0,-TS+1.4,(-1,0)),(TA0,TS-1.4,(-1,0)),(TA0+1.4,TS,(0,1)),(TA0+1.4,-TS,(0,-1)),(TA1-1.5,-TS,(0,-1)),(TA1-1.5,TS,(0,1))): contrefort(Z,(a,s),n,2.5,[(3.,12.),(2.1,24.),(1.2,38.)] if a<10 else [(2.2,12.),(1.8,26.),(1.1,40.)])
# horloge
for k,(m,uc) in enumerate(((w,TS),)):
    yc=39.4; th=np.linspace(0,2*np.pi,29); P=[(uc+2.9*math.cos(t),yc+2.9*math.sin(t)) for t in th[::-1]]; m.bande('dalle',P,-.05,.55,-.1,.35)
    d=[(uc+2.9*math.cos(a),yc+2.9*math.sin(a)) for a in th]; met(Z,'enduit',face([[m.pt(uc,yc,.1),m.pt(*a,.1),m.pt(*b,.1)] for a,b in zip(d,d[1:])],m.N))
    for i in range(12): a=i*math.pi/6; r0=2.05 if i%3 else 1.85; m.bande('fer',[(uc+r0*math.cos(a),yc+r0*math.sin(a)),(uc+2.55*math.cos(a),yc+2.55*math.sin(a))],-.11,.11,.05,.18)
    for a,l,e_ in((2.3,1.5,.15),(1.05,2.2,.1)): m.bande('fer',[(uc-.4*math.cos(a),yc-.4*math.sin(a)),(uc+l*math.cos(a),yc+l*math.sin(a))],-e_,e_,.15,.28)
# planchers de la tour, trou rond de l'escalier
IA0,IA1,IS=TA0+2.4,TA1-2.4,TS-2.4; EC=(IA0+3.75,-(IS-3.75)); ER=3.4; LV=[11.6,22.6,33.6,44.6,55.6]
def plancher(y,mat,ep=.6,mu='chene'):
    n=48; T=[];B=[];J=[]
    def bord(t):
        c,s=math.cos(t),math.sin(t); k=min(((IA1-EC[0])/c if c>1e-6 else (IA0-EC[0])/c if c<-1e-6 else 99),((IS-EC[1])/s if s>1e-6 else (-IS-EC[1])/s if s<-1e-6 else 99)); return (EC[0]+c*k,EC[1]+s*k)
    an=sorted(list(np.linspace(0,2*np.pi,n,endpoint=False))+[math.atan2(sb-EC[1],ab-EC[0])%(2*np.pi) for ab in(IA0,IA1) for sb in(-IS,IS)]); an.append(an[0]+2*np.pi); R=ER+.12
    for a,b in zip(an,an[1:]):
        if b-a<1e-5: continue
        p,q=bord(a),bord(b); r,s=(EC[0]+R*math.cos(a),EC[1]+R*math.sin(a)),(EC[0]+R*math.cos(b),EC[1]+R*math.sin(b))
        T+=quad((r[0],y,r[1]),(p[0],y,p[1]),(q[0],y,q[1]),(s[0],y,s[1])); B+=quad((r[0],y-ep,r[1]),(p[0],y-ep,p[1]),(q[0],y-ep,q[1]),(s[0],y-ep,s[1])); m=(a+b)/2; J.append(face(quad((r[0],y,r[1]),(s[0],y,s[1]),(s[0],y-ep,s[1]),(r[0],y-ep,r[1])),(-math.cos(m),0,-math.sin(m))))
    met('TourInt',mat,face(T,(0,1,0))); met('TourInt',mu,face(B,(0,-1,0))); met('TourInt','dalle' if mat!='chene' else 'chene',np.concatenate(J))
    for A,B_ in(((EC[0]+ER+.1,-IS),(IA1,IS)),((IA0,EC[1]+ER+.1),(EC[0]+ER+.1,IS))): col(((A[0]+B_[0])/2,y-ep/2,(A[1]+B_[1])/2),(B_[0]-A[0],ep,B_[1]-A[1]),k='sol')
    for a_ in np.arange(IA0+1.,IA1,2.6):
        if mat=='chene' and (a_>EC[0]+ER+.3): poutre('TourInt',(a_,y-ep-.35,-IS),(a_,y-ep-.35,IS),.5,.7)
    for i in range(8):   # coins autour du trou : petites plaques
        t=math.pi/4+math.pi/2*(i//2)+(.24 if i%2 else -.24); R_=ER+1.0; col((EC[0]+R_*math.cos(t),y-ep/2,EC[1]+R_*math.sin(t)),(1.5,ep,1.5),k='sol')
for y in LV: plancher(y,'chene' if y<55 else 'dallage')
# escalier en vis : 16 marches par tour, 11 studs ; depart et arrivee a l'est
nm=16; y0=SOL
for f,y1 in enumerate(LV):
    h=(y1-y0)/nm
    for i in range(nm):
        a,b=2*np.pi*i/nm,2*np.pi*(i+1)/nm; y=y0+h*(i+1); r0,r1=.42,ER; T=[]; P=lambda t,r,yy:(EC[0]+r*math.cos(t),yy,EC[1]+r*math.sin(t)); m=(a+b)/2; lo=y-h-.28; a2=a-.05
        T.append(face(quad(P(a2,r0,y),P(a2,r1,y),P(b,r1,y),P(b,r0,y)),(0,1,0))); T.append(face(quad(P(a,r0,lo),P(a,r1,lo),P(b,r1,y-.28),P(b,r0,y-.28)),(0,-1,0)))
        T.append(face(quad(P(a2,r0,y),P(a2,r1,y),P(a2,r1,y-h-.02),P(a2,r0,y-h-.02)),(math.sin(a),0,-math.cos(a)))); T.append(face(quad(P(a2,r1,y),P(b,r1,y),P(b,r1,y-.28),P(a2,r1,lo)),(math.cos(m),0,math.sin(m))))
        met('TourInt','dalle',np.concatenate(T)); c=P(m,(r0+r1)/2+.1,y-.45); COL.append([*c,0,-math.degrees(m),0,r1-r0,.9,1.38,'marche'])
    # rampe de fer
    for i in range(nm):
        a,b=2*np.pi*i/nm,2*np.pi*(i+1)/nm
        if i in(0,nm-1): continue
        P=lambda t,yy:(EC[0]+(ER-.12)*math.cos(t),yy,EC[1]+(ER-.12)*math.sin(t)); poutre('TourInt',P(a,y0+h*(i+.6)+2.9),P(b,y0+h*(i+1.6)+2.9),.13,.13,'fer'); 
        if i%2: poutre('TourInt',P((a+b)/2,y0+h*(i+1)),P((a+b)/2,y0+h*(i+1.1)+2.9),.1,.1,'fer')
    y0=y1
tour('TourInt','dalle',(EC[0],0,EC[1]),[(.48,SOL-.5),(.48,LV[-1]+3.),(.62,LV[-1]+3.05),(.62,LV[-1]+3.4),(0,LV[-1]+3.7)],12); col((EC[0],LV[-1]/2+1.5,EC[1]),(.75,LV[-1]+3.5,.75))
# chambre des cloches : une cloche sur son beffroi
B=(15.2,1.2)
for s in(-3.2,3.2):
    for a in(-2.6,2.6): poutre('TourInt',(B[0]+a,44.6,B[1]+s),(B[0]+a*.35,52,B[1]+s),.7,.7)
    poutre('TourInt',(B[0]-1.6,49,B[1]+s),(B[0]+1.6,49,B[1]+s),.5,.5)
poutre('TourInt',(B[0],52.1,B[1]-3.8),(B[0],52.1,B[1]+3.8),.9,.9); tour('TourInt','fer',(B[0],47.3,B[1]),[(1.75,0),(1.95,.05),(1.55,.8),(1.2,2.),(1.05,3.1),(.75,3.7),(0,3.9)],18); tour('TourInt','fer',(B[0],47.3,B[1]),[(0,3.3),(.9,3.),(1.3,.9),(1.75,0)][::1],18); poutre('TourInt',(B[0],51.6,B[1]),(B[0],50.6,B[1]),.4,.4,'fer'); poutre('TourInt',(B[0],50.4,B[1]),(B[0],47.,B[1]),.16,.16,'fer'); tour('TourInt','fer',(B[0],46.6,B[1]),[(0,0),(.35,.25),(.35,.5),(0,.75)],8); col((B[0],49.3,B[1]),(3.2,4.4,3.2))
for a,s in((-1.9,3.2),(1.9,3.2),(-1.9,-3.2),(1.9,-3.2)): col((B[0]+a,48.3,B[1]+s),(1,7.4,.9))
# ================================================================= nef : a 22..72, arcades s +-12.5..14.5
Z='Nef'; NA0,NA1=22.,72.; NS=14.5; BAY=12.5; cx=[NA0+BAY*(i+.5) for i in range(4)]; co=[NA0+BAY*i for i in(1,2,3)]; HP=33.4
for sg in(-1,1):
    arcs=[O(c-NA0,BAY-1.9,-3,10.2,6.6,False) for c in cx]; pl=[O(c-NA0,1.9,-3,10.2,0,False) for c in co]; cl=[O(c-NA0,4.6,23.6,26.4,2.8) for c in cx]
    m=Mur((NA0,sg*NS),(NA1,sg*NS),(0,sg),-3,HP,2.,arcs+pl+cl,Z)
    for o in cl: m.fenetre(o,1)
    for o in arcs:
        m.bande('dalle',o.contour(pied=False),-.02,.7,-2.12,.12); m.bande('dalle',o.contour(pied=False),.64,1.1,-2.25,-1.95)
    corniche(Z,(NA0,sg*NS),(NA1,sg*NS),(0,sg),30.4,.5,.45); creneaux(Z,(NA0,sg*NS),(NA1,sg*NS),(0,sg),HP,1.2,2.2,1.7,1.2); corniche(Z,(NA0,sg*12.5),(NA1,sg*12.5),(0,-sg),20.6,.4,.3); corniche(Z,(NA0,sg*12.5),(NA1,sg*12.5),(0,-sg),30.2,.55,.4)
    for c in co:
        p=(c,0,sg*13.5); tour(Z,'dalle',p,[(1.55,SOL),(1.55,1.35),(1.3,1.5),(1.42,1.75),(1.1,2.0),(1.0,2.2),(1.0,8.9),(1.1,9.0),(1.05,9.2),(1.35,9.7)],16); met(Z,'dalle',pave((c,9.98,sg*13.5),(2.7,.6,2.7),.12)); col((c,5.3,sg*13.5),(1.9,9.8,1.9)); col((c,1,sg*13.5),(2.8,1.4,2.8))
    for i in range(5): a=NA0+BAY*i; contrefort(Z,(min(max(a,NA0+1.2),NA1-1.2),sg*NS),(0,sg),1.7,[(.8,27.5)])
# pignons de la nef
rid=43.6; pf=[(0,HP-1.6),(NS,rid+1.),(2*NS,HP-1.6)]; ga=O(NS+4.2,3.4,11.6,16.6,1.7,False); gt=O(NS,9.,-3,5.8,4.2,False)
g=Mur((NA0+2,-NS),(NA0+2,NS),(1,0),-3,pf,2.,[gt,ga],Z,ext='enduit',inte='eglise'); g.bande('dalle',gt.contour(),-.02,.7,-.4,.12); g.bande('dalle',gt.contour(pied=False),.64,1.15,0,.3); g.bande('dalle',ga.contour(),-.02,.5,-.3,.1)
arcC=O(NS,14.,-3,11.6,8.6,False); q=Mur((NA1,-NS),(NA1,NS),(1,0),-3,pf,2.,[arcC],Z); q.bande('dalle',arcC.contour(),-.02,.8,-2.12,.12); q.bande('dalle',arcC.contour(pied=False),.78,1.3,-2.3,-1.95); q.bande('dalle',[(NS-7.9,11.4),(NS-6.7,11.4)],-.3,.3,-2.3,.3); q.bande('dalle',[(NS+6.7,11.4),(NS+7.9,11.4)],-.3,.3,-2.3,.3)
def rampant(z,a,P,ep=2.6):
    for p,r in zip(P,P[1:]):
        A,B=np.array([a,p[1]+.2,p[0]]),np.array([a,r[1]+.2,r[0]]); poutre(z,A,B,ep,.42,'dalle')
rampant(Z,NA0+1,[(-NS,HP-1.6),(0,rid+1.),(NS,HP-1.6)]); rampant(Z,NA1-1,[(-NS,HP-1.6),(0,rid+1.),(NS,HP-1.6)])
def croix(z,a,y,s,al=False,h=3.):
    met(z,'dalle',pave((a,y+.3,s),(1.3,.6,1.3),.1)); met(z,'dalle',pave((a,y+.6+h/2,s),(.42,h,.42),.06)); met(z,'dalle',pave((a,y+.6+h*.68,s),(.42,.42,h*.62) if not al else (h*.62,.42,.42),.06))
croix(Z,NA1-1,rid+1.1,0)
for sg in(-1,1): pan(Z,[(NA0+1.9,31.4,sg*12.7),(NA1-1.9,31.4,sg*12.7),(NA1-1.9,rid,0),(NA0+1.9,rid,0)])
met(Z,'dalle',pave(((NA0+NA1)/2,rid+.62,0),(46.4,.5,1.),.15))
# charpente
for a in [NA0+3.2]+co+[NA1-3.2]:
    poutre(Z,(a,30.7,-12.5),(a,30.7,12.5),1.,1.2); poutre(Z,(a,31.3,0),(a,42.3,0),.8,.8)
    for sg in(-1,1): poutre(Z,(a,31.2,sg*12.),(a,42.4,sg*.2),.8,.9); poutre(Z,(a,32.6,sg*.4),(a,37.4,sg*5.6),.55,.6); poutre(Z,(a,24.6,sg*12.3),(a,30.3,sg*7.6),.7,.8); poutre(Z,(a,24.3,sg*12.25),(a,30.2,sg*12.25),.6,.7); met(Z,'dalle',pave((a,24.,sg*12.2),(1.1,.9,1.),.15))
for k in(.25,.5,.75):
    for sg in(-1,1): poutre(Z,(NA0+2,31.4+12.2*k-.35,sg*12.7*(1-k)),(NA1-2,31.4+12.2*k-.35,sg*12.7*(1-k)),.55,.5)
# ================================================================= bas-cotes : s 14.5..25.5
Z='Bas'; BS=25.5; HB=15.6; RB=21.6; PA=cx[0]+.6
for sg in(-1,1):
    fe=[O(c-NA0,5.2,5.2,9.2,3.7) for c in cx if not(sg>0 and c==cx[0])]; dp=O(PA-NA0,6.,-3,6.2,3.2,False); dp.b=SOL-3.
    m=Mur((NA0,sg*BS),(NA1,sg*BS),(0,sg),-3,HB,2.,fe+([dp] if sg>0 else []),Z)
    for o in fe: m.fenetre(o,2)
    if sg>0: m.bande('dalle',dp.contour(),-.02,.6,-.3,.14); m.bande('dalle',dp.contour(pied=False),.58,1.1,-.05,.4); m.bande('dalle',dp.contour(),-.02,.5,-2.1,-1.7)
    corniche(Z,(NA0,sg*BS),(NA1,sg*BS),(0,sg),HB-.5,.55,.5,e=.6); corniche(Z,(NA0,sg*BS),(NA1,sg*BS),(0,sg),-.1,1.1,.45,e=.8); 
    for i in range(1,5):
        a=min(NA0+BAY*i,NA1-1.1); 
        contrefort(Z,(a,sg*BS),(0,sg),2.,[(2.6,5.4),(1.7,11.2)])
    contrefort(Z,(NA0+1.1,sg*BS),(0,sg),2.,[(2.6,5.4),(1.7,11.2)])
    for A,n in((NA0,-1),(NA1,1)):
        fo=O(5.5,4.2,5.2,8.6,3.2); u=[(0,RB+.4),(11,HB+.2)]; m=Mur((A,sg*NS),(A,sg*BS),(n,0),-3,u,2.,[fo],Z); m.fenetre(fo,1); rampant(Z,A-n,[(sg*NS,RB+.4),(sg*(BS+.3),HB+.1)],2.5); corniche(Z,(A,sg*NS),(A,sg*BS),(n,0),-.1,1.1,.45)
        contrefort(Z,(A,sg*(BS-1.2)),(n,0),2.,[(2.4,5.4),(1.6,11.2)])
    pan(Z,[(NA0+1.9,HB-.15,sg*(BS+.75)),(NA1-1.9,HB-.15,sg*(BS+.75)),(NA1-1.9,RB,sg*NS),(NA0+1.9,RB,sg*NS)])
    for a in [NA0+2.6]+[NA0+BAY*i/2 for i in range(1,8)]+[NA1-2.6]: poutre(Z,(a,HB-.7,sg*23.6),(a,RB-.7,sg*14.7),.5,.6)
    corniche(Z,(NA0+2,sg*NS),(NA1-2,sg*NS),(0,sg),RB+.75,.35,.35)
# ================================================================= choeur : a 72..92, s +-11
Z='Choeur'; CS=11.; CA=92.; HC=24.4; RC=38.6
for sg in(-1,1):
    fe=[O(6.,4.6,7.6,14.2,4.2),O(14.2,4.6,7.6,14.2,4.2)]; m=Mur((NA1,sg*CS),(CA,sg*CS),(0,sg),-3,HC,2.,fe,Z)
    for o in fe: m.fenetre(o,2)
    corniche(Z,(NA1,sg*CS),(CA,sg*CS),(0,sg),HC-.4,.55,.5); corniche(Z,(NA1,sg*CS),(CA,sg*CS),(0,sg),-.1,1.1,.45); corniche(Z,(NA1,sg*CS),(CA,sg*CS),(0,sg),5.8,.4,.3)
    for a in(NA1+1.4,NA1+10.1,CA-1.1): contrefort(Z,(a,sg*CS),(0,sg),1.9,[(2.6,9.),(1.6,17.5)])
    contrefort(Z,(CA,sg*(CS-1.2)),(1,0),2.,[(2.6,9.),(1.6,17.5)])
    pan(Z,[(NA1-.1,HC-.2,sg*(CS+.7)),(CA-1.9,HC-.2,sg*(CS+.7)),(CA-1.9,RC,0),(NA1-.1,RC,0)])
    for a in(77,82,87): poutre(Z,(a,HC-.3,sg*9.),(a,RC-.7,sg*.1),.7,.8); poutre(Z,(a,18.6,sg*8.9),(a,HC-.2,sg*5.),.55,.7)
    for k in(.33,.66): poutre(Z,(NA1,HC+14*k-1.1,sg*9.6*(1-k*.93)),(CA-2,HC+14*k-1.1,sg*9.6*(1-k*.93)),.45,.45)
for a in(77,82,87): poutre(Z,(a,HC-.4,-9),(a,HC-.4,9),.85,1.); poutre(Z,(a,HC,0),(a,RC-.8,0),.6,.6)
ge=O(CS,11.4,8.4,16.,9.4); oc=O(CS,2.2,29.6,30.8,1.6); m=Mur((CA,-CS),(CA,CS),(1,0),-3,[(0,HC),(CS,RC+1.4),(2*CS,HC)],2.,[ge,oc],Z); m.fenetre(ge,4); m.fenetre(oc,0); corniche(Z,(CA,-CS),(CA,CS),(1,0),-.1,1.1,.45); corniche(Z,(CA,-CS),(CA,CS),(1,0),6.6,.4,.3)
rampant(Z,CA-1,[(-CS-.5,HC-.4),(0,RC+1.4),(CS+.5,HC-.4)]); croix(Z,CA-1,RC+1.5,0); met(Z,'dalle',pave(((NA1+CA)/2-1,RC+.62,0),(19.,.5,1.),.15))
# ================================================================= porche sud
Z='Porche'; PS=35.; PW=5.4; HPo=9.4; RPo=15.2; pc=O(PW,6.,-3,5.6,3.4,False)
m=Mur((PA-PW,PS),(PA+PW,PS),(0,1),-3,[(0,HPo),(PW,RPo+1.2),(2*PW,HPo)],1.6,[pc],Z); m.bande('dalle',pc.contour(),-.02,.65,-.3,.14); m.bande('dalle',pc.contour(pied=False),.64,1.15,-.05,.42)
for sg in(-1,1):
    f=O(4.6,2.,4.4,6.2,1.4); m=Mur((PA+sg*PW,BS),(PA+sg*PW,PS),(sg,0),-3,HPo,1.6,[f],Z); m.fenetre(f,0,vitre=None); corniche(Z,(PA+sg*PW,BS),(PA+sg*PW,PS),(sg,0),HPo-.3,.4,.35); corniche(Z,(PA+sg*PW,BS),(PA+sg*PW,PS),(sg,0),-.1,1.1,.4)
    contrefort(Z,(PA+sg*(PW-.9),PS),(0,1),1.5,[(1.6,4.4),(1.,7.4)]); pan(Z,[(PA+sg*(PW+.6),HPo-.35,BS-.6),(PA+sg*(PW+.6),HPo-.35,PS-1.5),(PA,RPo,PS-1.5),(PA,RPo,BS-.6)])
    met(Z,'dalle',pave((PA+sg*3.05,1.55,30.2),(1.3,.35,6.6),.08)); met(Z,'dalle',pave((PA+sg*3.05,.95,30.2),(.9,1.,6.2),.05)); col((PA+sg*3.05,1.1,30.2),(1.3,1.3,6.6))
    A=[(sg*(PW+.3),HPo-.3),(0,RPo+1.2)]; poutre(Z,(PA+A[0][0],A[0][1]+.2,PS-.8),(PA,A[1][1]+.2,PS-.8),2.1,.4,'dalle')
    for s_ in(27.,30.,33.): poutre(Z,(PA+sg*4.,HPo-.6,s_),(PA+sg*.1,RPo-.7,s_),.45,.5)
croix(Z,PA,RPo+1.3,PS-.8,True,1.9)
# ================================================================= sols
Z='Sols'
def dalle_sol(a0,a1,s0,s1,y,mat='dallage',cote=True,ep=3.):
    met(Z,mat,face(quad((a0,y,s0),(a1,y,s0),(a1,y,s1),(a0,y,s1)),(0,1,0))); col(((a0+a1)/2,y-ep/2,(s0+s1)/2),(a1-a0,ep,s1-s0),k='sol')
dalle_sol(TA0+.4,NA0+.6,-8.2,8.2,SOL); dalle_sol(NA0+.6,NA1+1.6,-24.,24.,SOL); dalle_sol(PA-PW+.5,PA+PW-.5,24.,36.,.35); met(Z,'dalle',pave((PA,.1,36.4),(8.6,.5,1.6),.08))
for i,(a,y) in enumerate(((NA1+1.6,1.1),(NA1+3.2,1.6))): dalle_sol(a,CA-1.5,-9.5,9.5,y); met(Z,'dalle',pave((a+.3,y-.25,0),(.7,.5,18.2),.07))
dalle_sol(83.4,CA-1.5,-6.5,6.5,2.1); [met(Z,'dalle',pave(c,t,.07)) for c,t in(((83.6,1.86,0),(.7,.5,13.2)),((87,1.86,6.3),(7,.5,.6)),((87,1.86,-6.3),(7,.5,.6)))]
# ================================================================= mobilier
Z='Meubles'
for sg in(-1,1):        # 12 bancs
    for a in(37.,41.4,45.8,50.2,54.6,59.):
        s=sg*6.75; L=8.2
        for e in(-1,1): met(Z,'chene',pave((a,2.35,s+e*L/2),(2.3,3.5,.32),.07)); met(Z,'chene',pave((a-.95,4.2,s+e*L/2),(.42,.5,.42),.12))
        [met(Z,'chene',pave((a-.93,3.35,s+k),(.16,1.7,.3),.04)) for k in(-2.9,-1.45,0,1.45,2.9)]; met(Z,'chene',pave((a+.1,2.15,s),(1.5,.2,L-.3),.05)); poutre(Z,(a-1.05,3.4,s-L/2),(a-1.05,3.4,s+L/2),.18,2.2); poutre(Z,(a-1.3,4.35,s-L/2),(a-1.3,4.35,s+L/2),.5,.14); met(Z,'chene',pave((a+.1,1.4,s),(.16,1.4,L-.3),.03)); met(Z,'chene',pave((a-1.35,1.1,s),(.5,.18,L-.4),.04))
        col((a+.1,1.45,s),(1.6,1.6,L),k='banc'); col((a-1.05,2.6,s),(.3,3.9,L),k='banc')
F=(31.5,SOL,0)          # fonts baptismaux
for r,y0,y1 in((2.7,0,.4),(2.1,.4,.8)): tour(Z,'dalle',F,[(r,y0),(r,y1-.06),(r-.06,y1),(0,y1)],8,math.pi/8,20)
tour(Z,'dalle',F,[(1.15,.8),(1.1,1.0),(.72,1.35),(.66,2.4),(.85,2.7),(1.45,3.1),(1.5,3.9),(1.58,3.95),(1.58,4.1),(1.25,4.1),(1.15,3.5),(0,3.4)],8,math.pi/8,20); col((F[0],2.6,0),(2.6,4.2,2.6)); col((F[0],1.,0),(4.6,.8,4.6))
P_=(68.,0,-10.)         # chaire
tour(Z,'chene',(P_[0],SOL,P_[2]),[(1.25,0),(1.25,.4),(.85,.6),(.8,2.1),(.95,2.3),(1.2,3.3)],8,math.pi/8,20); tour(Z,'chene',(P_[0],SOL,P_[2]),[(1.2,3.3),(1.9,3.5),(1.9,3.7),(1.75,3.8),(1.75,6.6),(1.95,6.7),(1.95,6.95),(1.6,6.95),(1.6,3.9),(0,3.9)],8,math.pi/8,20); col((P_[0],4.1,P_[2]),(2.8,6.8,2.8))
for i in range(8):
    if i==4: continue
    t=i*math.pi/4; R_=1.75*math.cos(math.pi/8)
    for o in(-.55,.55): q=(P_[0]+R_*math.cos(t)-o*math.sin(t),P_[2]+R_*math.sin(t)+o*math.cos(t)); poutre(Z,(q[0],SOL+3.95,q[1]),(q[0],SOL+6.5,q[1]),.16,.16)
    for y_ in(4.1,6.35): poutre(Z,(P_[0]+R_*math.cos(t)+.6*math.sin(t),SOL+y_,P_[2]+R_*math.sin(t)-.6*math.cos(t)),(P_[0]+R_*math.cos(t)-.6*math.sin(t),SOL+y_,P_[2]+R_*math.sin(t)+.6*math.cos(t)),.16,.2)
for k in range(5): met(Z,'chene',pave((P_[0]-2.1-1.*(4-k),SOL+.4+.75*k,P_[2]),(1.05,.22,2.),.04)); col((P_[0]-2.1-1.*(4-k),SOL+.75*k,P_[2]),(1.05,1.,2.),k='marche')
for e in(-1,1): poutre(Z,(P_[0]-7.,SOL+.2,P_[2]+e*1.),(P_[0]-1.5,SOL+4.1,P_[2]+e*1.),.18,.5); poutre(Z,(P_[0]-6.6,SOL+3.2,P_[2]+e*1.),(P_[0]-1.6,SOL+6.6,P_[2]+e*1.),.2,.22); poutre(Z,(P_[0]-6.5,SOL+.3,P_[2]+e),(P_[0]-6.5,SOL+3.5,P_[2]+e),.28,.28)
met(Z,'chene',pave((P_[0]+1.5,7.8,P_[2]),(.9,.12,1.5),.03))
AL=(87.6,2.1,0)         # autel de bois sur sa marche de pierre
x0=AL[0]; bw=lambda c,t,k=.05:met(Z,'chene',pave(c,t,k)); y=AL[1]
bw((x0,y+1.65,0),(2.,3.,6.2)); bw((x0,y+.25,0),(2.6,.5,6.9),.08); bw((x0,y+3.0,0),(2.5,.3,6.8),.08); bw((x0,y+3.4,0),(3.1,.36,7.6),.1); col((x0,y+1.8,0),(3.,3.6,7.4))
for s_ in(-3.1,-1.05,1.05,3.1): [bw((x0+e*1.08,y+1.65,s_),(.24,2.6,.42),.06) for e in(-1,1)]
for s_ in(-2.05,0,2.05): [bw((x0+e*1.02,y+1.65,s_),(.14,1.7,1.1),.05) for e in(-1,1)]
met(Z,'fer',pave((x0+.7,y+4.5,0),(.16,1.9,.16),.02)); met(Z,'fer',pave((x0+.7,y+4.8,0),(.16,.16,1.1),.02))
def cierge(a,y,s,h=4.9):   # porte-cierges : trepied, deux couronnes, comme sur le dessin
    c=(a,y,s); tour(Z,'fer',c,[(.09,.9),(.09,h-.8),(.0,h-.75)],8); tour(Z,'fer',c,[(.0,h*.5),(.24,h*.53),(.0,h*.56)],8)
    for i in range(3):
        t=i*2*math.pi/3+.4; P=[(a+k*math.cos(t),y+v,s+k*math.sin(t)) for k,v in((.05,1.),(.5,.95),(.8,.4),(1.05,.07))]; [poutre(Z,p,q,.12,.12,'fer') for p,q in zip(P,P[1:])]
    n=0
    for R_,yy,k in((1.15,h-1.1,8),(.6,h-.2,4)):
        tour(Z,'fer',(a,y+yy,s),[(R_,0),(R_,.2),(R_-.1,.2),(R_-.1,0),(R_,0)],16)
        for i in range(2): t=i*math.pi/2; poutre(Z,(a+R_*math.cos(t),y+yy+.08,s+R_*math.sin(t)),(a-R_*math.cos(t),y+yy+.08,s-R_*math.sin(t)),.08,.08,'fer')
        for i in range(k): t=i*2*math.pi/k; p=(a+(R_-.05)*math.cos(t),y+yy+.2,s+(R_-.05)*math.sin(t)); tour('Cierges','enduit',p,[(.09,0),(.09,.45+.12*((i*5)%3)),(0,.5+.12*((i*5)%3))],6)
    tour(Z,'fer',c,[(.07,h-.8),(.07,h+.3),(.2,h+.35),(.2,h+.42),(0,h+.42)],8); tour('Cierges','enduit',(a,y+h+.42,s),[(.12,0),(.12,.8),(0,.85)],6); LUM.append([a,y+h+1.2,s,'cierge']); col((a,y+2.2,s),(.5,4.4,.5))
for a,y,s in((85.8,2.1,5.2),(85.8,2.1,-5.2),(75.6,1.6,7.4),(75.6,1.6,-7.2),(28.3,SOL,4.6),(28.3,SOL,-4.6),(47.,SOL,17.2),(47.,SOL,-17.2),(62.,SOL,-19.),(66.,SOL,19.)): cierge(a,y,s)
# tribune de bois au fond de la nef
TA=29.4; met(Z,'chene',pave(((NA0+2+TA)/2,11.35,0),(TA-NA0-2,.5,24.8),.05)); col(((NA0+2+TA)/2,11.3,0),(TA-NA0-2,.6,25),k='sol')
for s in np.arange(-11.5,12,2.3): poutre(Z,(NA0+2,10.75,s),(TA,10.75,s),.45,.7)
poutre(Z,(TA-.4,10.5,-12.5),(TA-.4,10.5,12.5),.8,1.1)
for s in(-11.6,-5.4,5.4,11.6): met(Z,'chene',pave((TA-.4,5.6,s),(.8,9.9,.8),.12)); met(Z,'dalle',pave((TA-.4,.9,s),(1.3,.7,1.3),.1)); col((TA-.4,5.5,s),(.9,10,.9)); [poutre(Z,(TA-.4,7.8,s),(TA-.4,10.2,s+e*2.4),.45,.45) for e in(-1,1) if abs(s+e*2.4)<12.3]
poutre(Z,(TA-.3,15.,-12.5),(TA-.3,15.,12.5),.5,.35); poutre(Z,(TA-.3,12.,-12.5),(TA-.3,12.,12.5),.3,.3); [met(Z,'chene',pave((TA-.3,13.4,s),(.22,2.8,.22),.03)) for s in np.arange(-12.,12.1,1.0)]; col((TA-.3,13.4,0),(.5,3.4,25))
# porte ouest fermee, porte sud a deux battants
def vantail(z,o,cote,ep,P):   # moitie d'arc, planches et pentures ; repere : x de 0 (milieu) a w/2, y
    n=7; hw=o.w/2-.12; xs=sorted(set([hw*i/6 for i in range(7)])); T=[]; yb=o.b if o.b>-2 else SOL; ht=lambda x:float(o.haut(o.u+x))-.12; yb+=.05
    for a,b in zip(xs,xs[1:]):
        for d,s in((0,-1),(ep,1)): T.append(('F',s,quad((a,yb,d),(b,yb,d),(b,ht(b),d),(a,ht(a),d))))
        T.append(('H',1,quad((a,ht(a),0),(b,ht(b),0),(b,ht(b),ep),(a,ht(a),ep))))
    for x in(0,hw): T.append(('C',1 if x else -1,quad((x,yb,0),(x,ht(x),0),(x,ht(x),ep),(x,yb,ep))))
    return T,ht,yb,hw
def porte_mesh(o,ep=.35):
    T,ht,yb,hw=vantail(None,o,1,ep,None); V=np.concatenate([face(q,{'F':(0,0,s),'H':(0,1,0),'C':(s,0,0)}[k]) for k,s,q in T]); U=np.stack([V[:,:,1]/3.6,V[:,:,0]/3.6*.9],-1); f=[]
    for y in(yb+1.2,yb+3.4,yb+5.6): 
        for d in(-.06,ep+.06): f.append(pave((hw*.52,y,d),(hw*.9,.28,.12),.03))
    for y in np.arange(yb+.6,yb+6,1.1):
        for d in(-.05,ep+.05): f.append(pave((.35,y,d),(.16,.16,.12),.04))
    f.append(pave((.55,yb+3.1,-.16),(.5,.7,.2),.08)); f.append(pave((.55,yb+3.1,ep+.16),(.5,.7,.2),.08)); return (V,U),np.concatenate(f),hw,yb
(V,U),f,hw,yb=porte_mesh(port)
for s in(-1,1):
    k=np.array([1,1,s]); fl=lambda Q:np.stack([TA0+1.0+Q[:,:,2],Q[:,:,1],s*(Q[:,:,0]+.02)],-1); W=fl(V); Uu=U; F_=np.cross(W[:,1]-W[:,0],W[:,2]-W[:,0]); c=np.array([TA0+1.17,5,s*1.3]); b=(F_*(W.mean(1)-c)).sum(1)<0; W[b]=W[b][:,::-1]; Uu=U.copy(); Uu[b]=U[b][:,::-1]; met('Tour','chene',W,Uu); W=fl(f); 
    if s<0 or True:
        q=f.reshape(-1,3); 
    G_=[]; 
    det=np.linalg.det(np.array([[0,0,1],[0,1,0],[s,0,0]])); W=W[:,::-1] if det<0 else W; met('Tour','fer',W)
PORTE=(dp,(V,U),f)
