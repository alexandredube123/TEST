# l'eglise, d'apres les deux dessins. repere : a = d'ouest en est (0..96), y = hauteur, s = vers le sud. jeu : x=58-a, y+34, z=830-s
from formes34 import *
import math,json,pickle
S_={}; COL=[]; LUM=[]; POR=[]
ECH=dict(eglise=15.,enduit=17.,dalle=6.,dallage=8.6,bois=3.6,ardoise=5.6,fer=3.4,chene=6.,toit=9.,vitrail=5.5)
def met(zone,mat,V,U=None,ang=32):
    V=np.asarray(V,float)
    if len(V)==0: return
    w=np.linalg.norm(np.cross(V[:,1]-V[:,0],V[:,2]-V[:,0]),axis=1)>1e-6; V=V[w]; U=None if U is None else np.asarray(U,float)[w]
    S_.setdefault((zone,mat),[]).append((V,boite_uv(V,ECH[mat]) if U is None else U,lisse(V,ang)))
def quad(a,b,c,d): return [(a,b,c),(a,c,d)]
def face(P,n):   # triangles tournes vers n
    V=np.array(P,float); F=np.cross(V[:,1]-V[:,0],V[:,2]-V[:,0]); f=F@np.array(n,float)<0; V[f]=V[f][:,::-1]; return V
def col(c,t,r=(0,0,0),k='mur'): COL.append([*[float(v) for v in c],*[float(v) for v in r],*[float(v) for v in t],k])   # c,t en repere local ; r en degres (axe a : pente nord-sud ; axe s : pente est-ouest ; y)
def bte(z,m,c,t,b=.06,solide=False,k='objet'):
    met(z,m,pave(c,t,b)); 
    if solide: col(c,t,k=k)
# --------------------------------------------------------------- arcs et murs
class Ouv:
    """ouverture : centre u, largeur w, appui b, naissance h, fleche m (0 = linteau). plein : vitre ou porte fermee, donc bouchee pour les collisions"""
    def __init__(s,u,w,b,h,m=0,plein=True): s.u,s.w,s.b,s.h,s.m,s.plein=u,w,b,h,m,plein; hw=w/2; s.r=(m*m+hw*hw)/(2*hw) if m else 0
    def haut(s,u,d=0.):
        x=np.abs(np.asarray(u,float)-s.u); hw=s.w/2
        if not s.m: return np.full(x.shape,s.h+d)
        c=hw-s.r; return s.h+np.sqrt(np.maximum((s.r+d)**2-(x-c)**2,0))
    def us(s,n=7): 
        if not s.m: return [s.u-s.w/2,s.u+s.w/2]
        hw=s.w/2; c=hw-s.r; t1=math.acos(max(-1,min(1,-c/s.r))); q=[c+s.r*math.cos(t1*i/n) for i in range(n+1)]; return [s.u+v for v in q]+[s.u-v for v in q]
    def contour(s,d=0.,pied=True,n=8):   # polyligne jambage gauche -> arc -> droit, decalee de d vers l'exterieur
        hw=s.w/2
        if not s.m: P=[(-hw-d,s.h+d),(hw+d,s.h+d)]
        else:
            c=hw-s.r; R=s.r+d; t1=math.acos(max(-1,min(1,-c/R))); D=[(c+R*math.cos(t1*i/n),s.h+R*math.sin(t1*i/n)) for i in range(n+1)]; P=[(-x,y) for x,y in D]+D[::-1][1:]
        if pied: P=[(-hw-d,s.b)]+P+[(hw+d,s.b)]
        return [(s.u+x,y) for x,y in P]
class Mur:
    """mur droit de A a B (a,s). n = normale exterieure. ep = epaisseur vers l'interieur. haut : [(u,y)...]"""
    def __init__(m,A,B,n,y0,haut,ep,O=(),zone='',ext='eglise',inte='enduit',coll=True,dessus='dalle'):
        m.A=np.array(A,float); m.B=np.array(B,float); m.L=np.linalg.norm(m.B-m.A); m.t=(m.B-m.A)/m.L; m.n=np.array(n,float); m.z=zone; m.ep=ep; m.O=O; haut=[(0,haut),(m.L,haut)] if np.isscalar(haut) else haut; hu,hy=[q[0] for q in haut],[q[1] for q in haut]; top=lambda u:float(np.interp(u,hu,hy))
        def pt(u,y,d): p=m.A+m.t*u+m.n*d; return (p[0],y,p[1])
        m.pt=pt; N=(m.n[0],0,m.n[1]); T3=(m.t[0],0,m.t[1]); m.N=N
        def tranches(us,O):
            us=sorted({round(u,4) for u in us if -1e-6<=u<=m.L+1e-6}); R=[]
            for a,b in zip(us,us[1:]):
                if b-a<.004: continue
                c=(a+b)/2; I=sorted([(o.b,o) for o in O if abs(c-o.u)<o.w/2-1e-5],key=lambda q:q[0]); sol=[]; ya=yb=y0
                for _,o in I:
                    if o.b>min(ya,yb)+1e-6: sol.append((ya,yb,o.b,o.b))
                    ya,yb=float(o.haut(a)),float(o.haut(b))
                sol.append((ya,yb,top(a),top(b))); R.append((a,b,sol))
            return R
        us=[0,m.L]+list(hu)+[u for o in O for u in o.us()]; R=tranches(us,O); E=[];I_=[];J=[];D=[]
        for a,b,sol in R:
            for (ya,yb,za,zb) in sol:
                E+=quad(pt(a,ya,0),pt(b,yb,0),pt(b,zb,0),pt(a,za,0)); I_+=quad(pt(a,ya,-ep),pt(b,yb,-ep),pt(b,zb,-ep),pt(a,za,-ep))
            for k,(ya,yb,za,zb) in enumerate(sol):
                if k>0 or ya>y0+1e-6: J.append(face(quad(pt(a,ya,0),pt(b,yb,0),pt(b,yb,-ep),pt(a,ya,-ep)),(0,-1,0)))
                if k<len(sol)-1: J.append(face(quad(pt(a,za,0),pt(b,zb,0),pt(b,zb,-ep),pt(a,za,-ep)),(0,1,0)))
            _,_,za,zb=sol[-1]; D.append(face(quad(pt(a,za,0),pt(b,zb,0),pt(b,zb,-ep),pt(a,za,-ep)),(0,1,0)))
        # faces verticales la ou deux tranches voisines n'ont pas les memes pleins
        P=[(-1,0,[])]+R+[(m.L,m.L+1,[])]
        for (a0,b0,s0),(a1,b1,s1) in zip(P,P[1:]):
            u=b0 if s0 else a1; i0=[(q[1],q[3]) for q in s0]; i1=[(q[0],q[2]) for q in s1]; ys=sorted({round(v,4) for q in i0+i1 for v in q})
            for y,z in zip(ys,ys[1:]):
                c=(y+z)/2; p0=any(q[0]<c<q[1] for q in i0); p1=any(q[0]<c<q[1] for q in i1)
                if p0!=p1 and z-y>.003: sg=1 if p0 else -1; J.append(face(quad(pt(u,y,0),pt(u,z,0),pt(u,z,-ep),pt(u,y,-ep)),(T3[0]*sg,0,T3[2]*sg)))
        met(zone,ext,face(E,N)); met(zone,inte,face(I_,(-N[0],0,-N[2])))
        if J: met(zone,'dalle',np.concatenate(J))
        met(zone,dessus,np.concatenate(D))
        if coll:
            Oc=[o for o in O if not o.plein]; us=[0,m.L]+[u for o in Oc for u in o.us(4)]
            for q in hu[1:-1]: us+=[q]
            if len(hu)>2 or abs(hy[0]-hy[-1])>.5: us+=list(np.linspace(0,m.L,int(m.L/3)+1))
            B_=[]
            for a,b,sol in tranches(us,Oc):
                for ya,yb,za,zb in sol:
                    lo,hi=(max(ya,yb) if False else (ya+yb)/2),min(za,zb)*.5+max(za,zb)*.5
                    if hi-lo<.05: continue
                    if B_ and abs(B_[-1][1]-a)<1e-4 and abs(B_[-1][2]-lo)<.02 and abs(B_[-1][3]-hi)<.02: B_[-1][1]=b
                    else: B_.append([a,b,lo,hi])
            for a,b,lo,hi in B_:
                p=m.A+m.t*(a+b)/2-m.n*ep/2; al=abs(m.t[0])>.5; col((p[0],(lo+hi)/2,p[1]),(b-a if al else ep,hi-lo,ep if al else b-a))
    def bande(m,mat,P,o0,o1,d0,d1,zone=None):
        """moulure : section [o0,o1] en travers de la polyligne (vers l'exterieur), [d0,d1] en saillie"""
        P=np.array(P,float); t=np.gradient(P,axis=0); g=np.diff(P,axis=0); g/=np.linalg.norm(g,axis=1)[:,None]; nn=np.zeros_like(P); no=np.stack([-g[:,1],g[:,0]],1)
        for i in range(len(P)):
            a=no[max(i-1,0)]; b=no[min(i,len(no)-1)]; k=a+b; k/=np.linalg.norm(k); nn[i]=k/max(k@a,.45)
        A,B=P+nn*o0,P+nn*o1; G=np.array([[m.pt(A[i,0],A[i,1],d0),m.pt(B[i,0],B[i,1],d0),m.pt(B[i,0],B[i,1],d1),m.pt(A[i,0],A[i,1],d1)] for i in range(len(P))]); T=[]
        for i in range(len(P)-1):
            c=(G[i].mean(0)+G[i+1].mean(0))/2
            for j in range(4):
                q=np.array(quad(G[i,j],G[i+1,j],G[i+1,(j+1)%4],G[i,(j+1)%4])); T.append(face(q,q.mean((0,1))-c))
        for i,s in((0,-1),(-1,1)): T.append(face(quad(*G[i]),G[i].mean(0)-G[1 if i==0 else -2].mean(0)))
        met(zone or m.z,mat,np.concatenate(T),ang=25)
    def fenetre(m,o,meneaux=2,ext=True,vitre='vitrail',zone=None):
        z=zone or m.z; C=o.contour()
        m.bande('dalle',C,-.02,.62,-.5,.10)                       # encadrement
        if o.m: m.bande('dalle',o.contour(pied=False),.58,1.12,-.05,.42); 
        if o.m:   # retour du larmier
            for sg in(-1,1): u=o.u+sg*(o.w/2+.95); m.bande('dalle',[(u-.35,o.h-.15),(u+.35,o.h-.15)],-.2,.2,0,.42)
        m.bande('dalle',[(o.u-o.w/2-.75,o.b-.2),(o.u+o.w/2+.75,o.b-.2)],-.25,.25,-.3,.38) # appui
        m.bande('dalle',C,-.02,.40,-m.ep-.08,-m.ep+.3)
        us=sorted({round(u,4) for u in o.us(8)}); d=-m.ep*.45
        if vitre:
            V=[]
            for a,b in zip(us,us[1:]): V+=quad((a,o.b),(b,o.b),(b,float(o.haut(b))),(a,float(o.haut(a))))
            for dd,s in((d+.06,1),(d-.06,-1)): W=face([[m.pt(p[0],p[1],dd) for p in t] for t in V],[k*s for k in m.N]); met(z,vitre,W)
        k=.17; dm=(d-.32,d+.32)
        for i in range(1,meneaux+1):
            um=o.u-o.w/2+o.w*i/(meneaux+1); 
            if o.m:
                m.bande('dalle',[(um,o.b),(um,o.h)],-k,k,*dm)
                for sg in(-1,1):
                    P=[]
                    for j in range(13):
                        x=o.w*1.05*j/12*1.; r=o.r; q=r*r-(r-x)**2 if x<=r else r*r
                        u=um+sg*x; y=o.h+math.sqrt(max(q,0)); 
                        if abs(u-o.u)<o.w/2 and y<float(o.haut(u))-.02: P.append((u,y))
                        else: break
                    if len(P)>1: m.bande('dalle',P,-k*.8,k*.8,*dm)
            else: m.bande('dalle',[(um,o.b),(um,o.h)],-k,k,*dm)
        m.bande('dalle',C,-.24,.0,*dm)
def corniche(z,A,B,n,y,h=.45,d=.4,mat='dalle',e=0.):
    A,B=np.array(A,float),np.array(B,float); L=np.linalg.norm(B-A); c=(A+B)/2+np.array(n)*(d/2-.15); al=abs((B-A)[0])>abs((B-A)[1]); met(z,mat,pave((c[0],y,c[1]),(L+e if al else d+.3,h,d+.3 if al else L+e),.1))
def contrefort(z,p,n,w,et):
    """pied p (a,s) sur le nu du mur, normale n, largeur w, etages [(saillie, haut)...] ; chaque ressaut en glacis"""
    n=np.array(n,float); t=np.array([-n[1],n[0]]); p=np.array(p,float); y=-3.; P=lambda u,v,yy:(p[0]+t[0]*u+n[0]*v,yy,p[1]+t[1]*u+n[1]*v); T=[];G=[]; h=w/2
    et=et+[(0,et[-1][1]+et[-1][0]*1.15)]
    for (d,yh),(d2,_) in zip(et,et[1:]):
        g=(d-d2)*1.15; c=np.array(P(0,d/2,(y+yh)/2))
        for q,nn in((quad(P(-h,d,y),P(h,d,y),P(h,d,yh),P(-h,d,yh)),(n[0],0,n[1])),(quad(P(h,-.1,y),P(h,d,y),P(h,d,yh),P(h,-.1,yh)),(t[0],0,t[1])),(quad(P(-h,-.1,y),P(-h,d,y),P(-h,d,yh),P(-h,-.1,yh)),(-t[0],0,-t[1]))): T.append(face(q,nn))
        for s in(-1,1): T.append(face([(P(s*h,d,yh),P(s*h,d2,yh+g),P(s*h,d2,yh))],(t[0]*s,0,t[1]*s)))
        k=.14; G.append(face(quad(P(-h-k,d+k,yh-.12),P(h+k,d+k,yh-.12),P(h+k,d2-.02,yh+g+.1),P(-h-k,d2-.02,yh+g+.1)),(n[0],1,n[1]))); G.append(face(quad(P(-h-k,d+k,yh-.12),P(h+k,d+k,yh-.12),P(h+k,d+k-.02,yh-.45),P(-h-k,d+k-.02,yh-.45)),(n[0],0,n[1])))
        for s in(-1,1): G.append(face(quad(P(s*(h+k),d+k,yh-.12),P(s*(h+k),d2-.02,yh+g+.1),P(s*(h+k),d2-.02,yh+g-.25),P(s*(h+k),d+k,yh-.45)),(t[0]*s,0,t[1]*s)))
        c=P(0,d/2,(y+yh+g*.4)/2); al=abs(n[0])>.5; col(c,(d if al else w,yh+g*.4-y,w if al else d)); y=yh
    met(z,'eglise',np.concatenate(T)); met(z,'dalle',np.concatenate(G))
def pan(z,P,mat='toit',ep=.55,dessous='chene',colle=True,kc=None):
    """pan de toit : P = egout gauche, egout droit, faite droit, faite gauche. ardoise dessus (rangs vers l'egout), planches dessous"""
    P=np.array(P,float); n=np.cross(P[1]-P[0],P[3]-P[0]); n/=np.linalg.norm(n); n=n if n[1]>0 else -n; e=(P[1]-P[0])/np.linalg.norm(P[1]-P[0]); up=np.cross(n,e); up=up if up[1]>0 else -up; H=P+n*ep
    def tri(Q,nn,inv=1):
        V=face(quad(*Q),nn); U=np.stack([V@e/ECH[mat],-(V@up)/ECH[mat]],-1); return V,U
    V,U=tri(H,n); nx=1; met(z,mat,V,U)
    V=face(quad(*P),-n); met(z,dessous,V,np.stack([V@up/ECH[dessous]*.8,V@e/ECH[dessous]*.8],-1))
    T=[]; c=(P.mean(0)+H.mean(0))/2
    for i in range(4): j=(i+1)%4; q=np.array(quad(P[i],P[j],H[j],H[i])); T.append(face(q,q.mean((0,1))-c))
    met(z,'dalle' if False else mat,np.concatenate(T))
    if colle:
        m=(P[0]+P[1]+P[2]+P[3])/4+n*(ep-.5); l=np.linalg.norm(P[1]-P[0]); w=np.linalg.norm((P[3]+P[2]-P[0]-P[1])/2)
        if abs(e[0])>.5: a=math.degrees(math.atan2(-n[2],n[1])*-1); col(m,(l,1.,w),(a,0,0),'toit')
        else: a=math.degrees(math.atan2(-n[0],n[1])); col(m,(w,1.,l),(0,0,a),'toit')
def poutre(z,A,B,w,h,mat='chene'):
    A,B=np.array(A,float),np.array(B,float); d=B-A; L=np.linalg.norm(d); d/=L; s=np.cross(d,(0,1,0)); s=s/np.linalg.norm(s) if np.linalg.norm(s)>.05 else np.array([1.,0,0]); u=np.cross(s,d); V=pave((0,0,0),(L,h,w),.05); W=(A+B)/2+V[:,:,0:1]*d+V[:,:,1:2]*u+V[:,:,2:3]*s; F=np.cross(W[:,1]-W[:,0],W[:,2]-W[:,0]); f=(F*(W.mean(1)-(A+B)/2)).sum(1)<0; W[f]=W[f][:,::-1]; U=np.stack([V[:,:,0]/ECH[mat],(V[:,:,1]+V[:,:,2])/ECH[mat]*.9],-1); U2=U.copy(); U2[f]=U[f][:,::-1]; met(z,mat,W,U2)
def tour(z,mat,c,prof,n=16,ph=0.,ang=32):
    """solide de revolution : prof = [(rayon,y)...] du bas vers le haut"""
    th=np.arange(n)/n*2*np.pi+ph; G=np.array([np.stack([c[0]+r*np.cos(th),np.full(n,c[1]+y),c[2]+r*np.sin(th)],1) for r,y in prof]); V=grille(G,True); 
    F=np.cross(V[:,1]-V[:,0],V[:,2]-V[:,0]); m=V.mean(1); 
    # normales : a droite du profil
    P=np.array(prof); k=np.repeat(np.arange(len(prof)-1),2*n)[:len(V)] if len(V)==2*n*(len(prof)-1) else None
    G2=G; o=[]
    for i in range(len(prof)-1):
        d=P[i+1]-P[i]; nr,ny=d[1],-d[0]
        q=grille(G[i:i+2],True)
        if len(q)==0: continue
        c0=q.mean(1)-np.array(c); r=np.hypot(c0[:,0],c0[:,2])[:,None]+1e-9; nn=np.stack([c0[:,0]/r[:,0]*nr,np.full(len(q),ny),c0[:,2]/r[:,0]*nr],1); F=np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0]); f=(F*nn).sum(1)<0; q[f]=q[f][:,::-1]; o.append(q)
    met(z,mat,np.concatenate(o),ang=ang)
