"""Times the link: how long a beat and a song take from wall to wall, and what they cost.  bench_link.py PROGRAM..."""
import subprocess,json,time,sys,socket,os
def run(name,a,b,port):
    m=subprocess.Popen([*a,"listen","127.0.0.1",str(port),"127.0.0.1"],stdin=-1,stdout=-1); time.sleep(.3)
    s=subprocess.Popen([*b,"call","127.0.0.1",str(port)],stdin=-1,stdout=-1)
    def tell(d): m.stdin.write(json.dumps(d).encode()+b"\n"); m.stdin.flush()
    def until(k):
        while True:
            l=s.stdout.readline()
            if k in l: return
    tell({"beats":[],"began":0,"delay":0}); until(b'"linked": true' if b[0]=="python3" else b'"linked":true')
    cpu=lambda p:int(open(f"/proc/{p.pid}/schedstat").read().split()[0]) if p.poll() is None else 0
    def tcpu(p): return sum(int(open(f"/proc/{p.pid}/task/{t}/schedstat").read().split()[0]) for t in os.listdir(f"/proc/{p.pid}/task"))
    out=[]
    ly={"lyrics":{"key":"k","lines":[{"at":i,"text":"word "*8,"rom":"","end":i+1,"words":[[j,j] for j in range(8)]} for i in range(60)]}}
    for what,msg,key,n in (("beat",{"beats":[{"at":1797939018404,"beat":[5,50,5]*4}],"began":7,"delay":99},b"beats",400),("song",ly,b"lyrics",60)):
        t=[];c0=tcpu(m),tcpu(s)
        for i in range(n):
            time.sleep(.004); x=time.perf_counter(); tell(msg); until(key); t.append(time.perf_counter()-x)
        t.sort(); out.append(f"{what} {t[n//2]*1e6:.0f}/{t[n*95//100]*1e6:.0f} us, cpu per message {(tcpu(m)-c0[0])/n/1e3:.0f}+{(tcpu(s)-c0[1])/n/1e3:.0f} us")
    m.kill(); s.kill(); print(f"{name:8}", "; ".join(out),flush=True)
for r in range(3):
    for i,f in enumerate(sys.argv[1:]): run(f,[f],[f],17701+r*3+i)
