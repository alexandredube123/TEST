from eglise34b import *
import sys; sys.path.insert(0,'/home/claude/skill/roblox-atelier/scripts'); import glb
R=[]
for (z,m),L in S_.items(): R.append(dict(nom='E_%s__%s'%(z,m),V=np.concatenate([l[0] for l in L]),U=np.concatenate([l[1] for l in L]),N=np.concatenate([l[2] for l in L])))
for r in R: r['C']=np.full(r['V'].shape,255.); r['tex']=None
# battants : repere propre, x de la charniere vers +X/2 ; charniere a +X
(V,U),f,hw,yb=porte_mesh(dp)
B=[]
for nom,Q,Uq in(('E_Battant__chene',V,U),('E_Battant__fer',f,None)):
    B.append(dict(nom=nom,V=Q,N=lisse(Q,30),U=boite_uv(Q,3.4) if Uq is None else Uq,C=np.full(Q.shape,255.),tex=None))
FL=np.array([-1,1,-1.]); BF=[dict(b,V=b['V']*FL,N=b['N']*FL) for b in B]
if __name__=='__main__':
    tot=0
    for r in R: tot+=len(r['V']); print(r['nom'],len(r['V']),r['V'].reshape(-1,3).min(0).round(1),r['V'].reshape(-1,3).max(0).round(1))
    print(tot,'triangles',len(COL),'collisions',len(LUM),'lumieres','battant',hw,yb)
    glb.ecrire('/mnt/user-data/outputs/lot34/eglise34.glb',R+BF); pickle.dump((R,B,COL,LUM,(PA,BS,hw,yb)),open('eglise.pkl','wb'))

    q=lambda t:'{'+','.join('"%s"'%k if isinstance(k,str) else ('%g'%round(k,2)) for k in t)+'}'
    open('PlanEgliseBat.luau','w').write('-- calcule par ecrit34.py : collisions {x,y,z, rx,ry,rz, tx,ty,tz, genre} et lumieres de l\'eglise, dans son repere\nreturn {\n\tcol = {%s},\n\tlum = {%s},\n\tporte = {%g,%g,%g,%g} }\n'%(','.join(map(q,COL)),','.join(map(q,LUM)),PA,BS,hw,yb))
