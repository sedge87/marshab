"""Inflated carcasses, directional lugs, dished split rims and drilled rotors."""
from fabrication import *
def rotor(A,x,y,z,side,r):
    # A closed pierced annulus. Each sector contains a true through-hole.
    for i in range(14):
        mid=tau*(i+.5)/14; delta=pi/14
        def coord(a,rr,dx):
            return (x+side*dx,y+sin(a)*rr,z+cos(a)*rr)
        outline=[(-1,-1),(0,-1),(1,-1),(1,0),(1,1),(0,1),(-1,1),(-1,0)]
        rings=[]
        for dx,hole in [(0,False),(.008,False),(.008,True),(0,True)]:
            rings.append([coord(mid+a*delta*(.40 if hole else 1),r+v*(.009 if hole else .026),dx) for a,v in outline])
        loft(A,rings,ALLOY,False,True,False)
    for k in range(6):
        a=k*tau/6
        beam(A,coord(a,.073,0),coord(a+.28,r-.016,0),.014,FRAME,5)
def wheel(col,name,c,half,par=None):
    x,y,z=c; A=Assembly(name,col,c,par)
    # Longitudinal profile with bead seats, shoulder roll and a recessed tread root.
    profile=[(-.89,.224),(-.99,.253),(-1,.286),(-.97,.328),(-.85,.365),(-.65,.390),(-.43,.399),(.43,.399),(.65,.390),(.85,.365),(.97,.328),(1,.286),(.99,.253),(.89,.224)]
    # Paint compacted oxide on the exposed tread root itself. This shares the
    # tyre silhouette and leaves the surfaces of the raised lugs distinct.
    bands=[DUST if 4<=j<=8 else TYRE for j in range(len(profile)) for k in range(56)]
    turn(A,c,[(s*half,r) for s,r in profile],bands,56)
    for s in [-1,1]:
        turn(A,c,[(s*half*.99,.258),(s*(half+.001),.261),(s*(half+.001),.265),(s*half*.99,.268)],TYRE,48)
    # Alternating dogleg tread blocks taper down the sidewalls.
    for k in range(32):
        for s in [-1,1]:
            phase=tau*k/32+(.026 if s<0 else 0)
            # Six vertices follow the shoulder arc on each side, forming a mineral-clearance channel.
            shape=[(.035,-.005),(.43,-.046),(.86,-.028),(.97,-.013),(.90,.065),(.47,.057),(.045,.110)]
            rings=[]
            for inset,shrink in [(-.015,1),(-.0035,1),(0,.88)]:
                ring=[]
                for u,ang in shape:
                    v=.5+(u-.5)*shrink
                    rad=.420-.055*v**3+inset
                    a=phase+(ang-.03)*shrink+.03
                    if u==.035 and inset==0: rad=.420; a=phase
                    ring.append((x+s*half*v,y+sin(a)*rad,z+cos(a)*rad))
                rings.append(ring)
            loft(A,rings,TYRE)
    # The wheel is open around the spokes, with machined lips and beadlock hardware.
    turn(A,c,[(-half*.94,.239),(half*.94,.239),(half*.98,.226),(half*.94,.204),(half*.67,.196),(-half*.67,.196),(-half*.94,.204),(-half*.98,.226)],GRAPH,48)
    for s in [-1,1]:
        turn(A,c,[(s*half*.96,.228),(s*half*.985,.230),(s*half*.985,.235),(s*half*.96,.237)],ALLOY,40)
    side=1 if x>=0 else -1
    for s in ([-1,1] if x==0 else [side]):
        for k in range(8):
            a=k*tau/8
            rings=[]
            for dx in (.40,.73):
                poly=[(.075,-.22),(.087,.24),(.207,.18),(.220,.048),(.209,-.045),(.143,.016)]
                rings.append([(x+s*half*(dx+(r-.075)*1.55),y+r*sin(a+b),z+r*cos(a+b)) for r,b in poly])
            loft(A,rings,FRAME)
        for k in range(12):
            a=tau*k/12
            beam(A,(x+s*half*.95,y+.215*sin(a),z+.215*cos(a)),(x+s*half*.997,y+.215*sin(a),z+.215*cos(a)),.008,ALLOY,6)
    beam(A,(x-half*.92,y,z),(x+half*.92,y,z),.091,GRAPH,24)
    for s in [-1,1]:
        base=x+s*half*.90
        turn(A,(base,y,z),[(0,.073),(s*.008,.075),(s*.010,.065),(s*.010,.047),(0,.046)],ALLOY,32)
        beam(A,(base,y,z),(base+s*.010,y,z),.047,FRAME,12)
        for k in range(6):
            a=tau*k/6
            beam(A,(base,y+.059*sin(a),z+.059*cos(a)),(base+s*.0105,y+.059*sin(a),z+.059*cos(a)),.008,GRAPH,6)
    brake_side=-1 if x>=0 else 1
    rotor(A,x+brake_side*(half+.012),y,z,brake_side,.147)
    return A.finish()

def fender(A,x,y,half,front):
    # A stamped bridge across the tread, with rolled edges and a dark under-liner.
    angles=[-59,-52,-35,-12,12,32,49,59]
    for mat,delta in [(SEAL,-.009),(SHELL,0)]:
        rings=[]
        for i,deg in enumerate(angles):
            a=math.radians(deg);end=i in (0,len(angles)-1)
            width=half*(.84 if end else 1)
            profile=[(-1,.426),(-1,.457),(-.80,.475),(-.58,.482),(.58,.482),(.80,.475),(1,.457),(1,.426),(.89,.431),(.74,.454),(-.74,.454),(-.89,.431)]
            rings.append([(x+u*width,y+sin(a)*(r+delta),.42+cos(a)*(r+delta)) for u,r in profile])
        loft(A,rings,mat,True)
    # Embossed crown beads end short of the radiused leading and trailing edges.
    for s in [-1,1]:
        tube(A,[(x+s*half*.55,y+sin(math.radians(deg))*.4815,.42+cos(math.radians(deg))*.4815) for deg in [-48,-35,-12,12,32,47]],.0045,SHELL,6)
    for s in [-1,1]:
        for a in [-.51,.59]:
            by=y+sin(a)*.451;bz=.42+cos(a)*.451
            bolt(A,(x+s*half,by,bz),(s,0,0),.010)
            if not front:
                tube(A,[(x+s*half*.88,by,bz-.012),(x+s*half*.77,by,bz-.062),(x*.74,y+sin(a)*.43,.56)],.014,GRAPH)
