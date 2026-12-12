from fabrication import *
from running_gear import fender

def perforated_channel(A,side,back=False):
    """Folded perimeter panels with three punched handholds and a rolled upper flange."""
    start,end=(-.58,.58) if back else (.433,1.327)
    n=4 if back else 3
    low=.887;high=1.073 if back else 1.101
    def point(u,z,d):
        return (u,1.325+d,z) if back else (side*(.590+d),u,z)
    for j in range(n):
        lo=start+(end-start)*j/n;hi=start+(end-start)*(j+1)/n
        mid=(lo+hi)/2;L=hi-lo
        outer=[(lo,low),(mid,low),(hi,low),(hi,(high+low)/2),(hi,high),(mid,high),(lo,high),(lo,(high+low)/2)]
        z=high-.065
        hole=[(mid-L*.258,z-.016),(mid,z-.016),(mid+L*.258,z-.016),(mid+L*.315,z),(mid+L*.258,z+.016),(mid,z+.016),(mid-L*.258,z+.016),(mid-L*.315,z)]
        loft(A,[[point(u,v,depth) for u,v in poly] for poly,depth in [(outer,-.004),(outer,.004),(hole,.004),(hole,-.004)]],SHELL,False,True,False)
    for zz,r,mat in [(high,.011,FRAME),(low,.012,GRAPH)]:
        beam(A,point(start,zz,0),point(end,zz,0),r,mat,10)
    for u in [start+.033,end-.033]:
        p=point(u,low+.038,.005);bolt(A,p,(0,1,0) if back else (side,0,0),.012)
    for j in range(1,n):
        u=start+(end-start)*j/n
        tube(A,[point(u-.009,low+.018,.004),point(u,low+.035,.009),point(u+.012,high-.027,.009),point(u+.015,high-.015,.004)],.005,SHELL,6)
def carrier(col):
    A=Assembly("Cargo_Rack",col)
    deck(A,0,.876,.858,1.20,.93,.065,GRAPH,.052,.012)
    deck(A,0,.873,.887,1.177,.90,.022,FRAME,.040,.004)
    # Recessed impact strips on a drainable bed. Space between longitudinal
    # strips forms recessed tracks for the four folding lashing eyes.
    for j in range(7):
        x=(j-3)*.157
        deck(A,x,.875,.901,.141,.830,.014,GRAPH,.018,.004)
        for s in [-1,1]:
            deck(A,x+s*.048,.876,.911,.008,.750,.008,SEAL,.003,.002)
    for s in [-1,1]:
        perforated_channel(A,s)
        for yy in [.496,1.23]:
            deck(A,s*.527,yy,.910,.060,.108,.016,ALLOY,.012)
            coords=[(s*.528,yy-.030,.92),(s*.499,yy-.038,.926),(s*.477,yy-.026,.94),(s*.476,yy+.026,.94),(s*.499,yy+.038,.926),(s*.528,yy+.03,.920)]
            tube(A,coords,.008,FRAME,8,True)
            beam(A,(s*.527,yy-.029,.923),(s*.527,yy+.029,.923),.012,GRAPH,10)
        # Exposed corner angles and striker latches.
        for yy in [.453,1.306]:
            deck(A,s*.588,yy,.985,.043,.055,.196,FRAME,.009)
            bolt(A,(s*.610,yy,1.049),(s,0,0),.012)
        tube(A,[(s*.575,.439,1.094),(s*.547,.410,1.112),(s*.51,.409,1.119)],.014,FRAME)
    beam(A,(-.52,.408,1.119),(.52,.408,1.119),.014,FRAME,12)
    for x in [-.39,.39]:
        beam(A,(x,.443,.899),(x,.409,1.116),.014,FRAME)
    perforated_channel(A,1,True)
    for x in [-.4,.4]:
        for dx in [-.045,.024]:
            beam(A,(x+dx,1.331,.874),(x+dx+.021,1.331,.874),.017,ALLOY,12)
        beam(A,(x-.049,1.331,.874),(x+.052,1.331,.874),.009,GRAPH)
        extrusion(A,[(1.307,.857),(1.347,.861),(1.347,.884),(1.326,.909)],0,x-.026,x+.026,FRAME)
    A.finish()
    for s in [-1,1]:
        A=Assembly(("Port" if s<0 else "Starboard")+"_mudguard_shell_white",col)
        fender(A,s*.80,.95,.157,False)
        # Rear light cluster is anchored below each fender return.
        deck(A,s*.79,1.289,.733,.176,.083,.068,GRAPH,.024)
        extrusion(A,[(s*.79-.073,.711),(s*.79+.072,.711),(s*.79+.076,.736),(s*.79+.062,.748),(s*.79-.066,.748)],1,1.326,1.334,TAIL)
        for j in range(7):
            xx=s*.79+(j-3)*.018
            beam(A,(xx,1.335,.717),(xx,1.335,.742),.0025,TAIL,6)
        tube(A,[(s*.735,1.27,.747),(s*.68,1.219,.811),(s*.605,1.207,.85)],.016,GRAPH)
        A.finish()
    # Side-mounted trickle array. It cantilevers only over the guard, keeping
    # the full cargo floor and rear access clear.
    A=Assembly("Outboard_PV_cassette_solar_glass",col)
    for yy in [.672,1.175]:
        beam(A,(.60,yy,.969),(.787,yy,.991),.017,FRAME)
        beam(A,(.60,yy,.892),(.751,yy,.985),.011,ALLOY)
    deck(A,.757,.923,1.004,.242,.576,.026,FRAME,.018)
    deck(A,.757,.923,1.019,.229,.561,.009,SEAL,.013)
    for j in range(4):
        for k in range(2):
            xx=.757+(k-.5)*.103;yy=.923+(j-1.5)*.128
            deck(A,xx,yy,1.026,.098,.122,.006,CELL,.012,.001)
            for l in [-1,1]:
                deck(A,xx+l*.023,yy,1.0295,.0018,.105,.001,ALLOY,.0003,.0002)
    tube(A,[(.683,.65,1.001),(.68,.62,.961),(.635,.596,.948),(.58,.602,.927)],.006,SEAL)
    A.finish()
