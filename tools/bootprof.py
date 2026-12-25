#!/usr/bin/env python3
"""bootprof.py LOG CACHE: names the addresses in a probe/bootprof.c log (iOS 6 dyld cache, unslid) and joins equal neighbours."""
import bisect,re,struct,sys
L=open(sys.argv[1],errors="replace").read().split("\n"); d=open(sys.argv[2],"rb").read()
mo,mc,io,ic=struct.unpack_from("<4I",d,16); maps=[struct.unpack_from("<3Q2I",d,mo+32*i) for i in range(mc)]
off=lambda a:next((a-m[0]+m[2] for m in maps if m[0]<=a<m[0]+m[1]),None)
imgs=sorted((struct.unpack_from("<Q",d,io+32*i)[0],d[(p:=struct.unpack_from("<I",d,io+32*i+24)[0]):d.index(b"\0",p)].decode()) for i in range(ic)); keys=[i[0] for i in imgs]; memo={}
def syms(base):
    if base in memo: return memo[base]
    h=off(base); n=struct.unpack_from("<I",d,h+16)[0]; p=h+28; r=[]; end=0
    for _ in range(n):
        c,s=struct.unpack_from("<2I",d,p)
        if c==1 and d[p+8:p+14]==b"__TEXT": end=base+struct.unpack_from("<I",d,p+28)[0]
        if c==2:
            so,ns,st,_z=struct.unpack_from("<4I",d,p+8)
            for i in range(ns):
                x,t,_s,_d,v=struct.unpack_from("<IBBHI",d,so+12*i)
                if t&0xe==0xe and not t&0xe0: e=d.index(b"\0",st+x); r.append((v&~1,d[st+x:e].decode("latin1")))
        p+=s
    memo[base]=(end,sorted(r)); return memo[base]
def name(a):
    i=bisect.bisect_right(keys,a)-1
    if i<0 or a>=0x40000000: return hex(a)
    end,s=syms(keys[i])
    if a>=end: return hex(a)
    j=bisect.bisect_right(s,(a,"\x7f"))-1; img=imgs[i][1].rsplit("/",1)[1]
    return f"{img}`{s[j][1]}+{a-s[j][0]:#x}" if j>=0 and a-s[j][0]<0x4000 else f"{img}+{a-keys[i]:#x}"
last={}
for l in L:
    m=re.match(r"  (\S+?)\((\d+)\) pc=(\w+) lr=(\w+)(.*)",l)
    if not m: print(l); continue
    k=m[1]+m[2]; v=m[3]+m[4]+m[5]
    if last.get(k)==v: print(f"  {m[1]}({m[2]}) same"); continue
    last[k]=v; print(f"  {m[1]}({m[2]}) "+" < ".join(name(int(x,16)&~1) for x in [m[3],m[4]]+m[5].split()))
