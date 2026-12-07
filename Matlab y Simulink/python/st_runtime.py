"""Interprete de un SUBCONJUNTO ST con REAL float32.
No emula el hardware, compilador Logix, prioridades, tiempos o protecciones.
Ejecuta el archivo ST entregado y conserva el estado entre escaneos.
"""
from pathlib import Path
import csv,re,struct
import numpy as np
root=Path(__file__).resolve().parents[1]
code=(root/'plc'/'RX_Control_Auditado.st').read_text(encoding='utf-8')
source=re.sub(r'//[^\n]*','',code)
token=re.compile(r'\s*(>=|<=|<>|:=|[A-Za-z_]\w*|(?:\d+\.\d*|\.\d+|\d+)(?:[eE][+-]?\d+)?|[;(),\[\]+*/=<>-])')
tokens=[]; pos=0
while pos<len(source):
 m=token.match(source,pos)
 if not m:
  assert not source[pos:].strip(),source[pos:pos+100]
  break
 tokens.append(m[1]); pos=m.end()

class Parser:
 def __init__(self): self.i=0
 def pop(self,expected=None):
  t=tokens[self.i]; self.i+=1
  if expected: assert t==expected,(t,expected,self.i)
  return t
 def peek(self): return tokens[self.i] if self.i<len(tokens) else '<EOF>'
 def expr(self,minp=0):
  t=self.pop()
  if t in ('NOT','-','+'): left=('un',t,self.expr(6))
  elif t=='(':
   left=self.expr(); self.pop(')')
  elif t in ('TRUE','FALSE'): left=('num',t=='TRUE')
  elif t[0].isdigit() or t[0]=='.':
   left=('num',np.float32(t) if any(c in t.lower() for c in '.e') else int(t))
  else:
   left=('var',t)
   if self.peek()=='(':
    self.pop(); args=[self.expr()]
    while self.peek()==',': self.pop(); args.append(self.expr())
    self.pop(')'); left=('func',t,args)
   elif self.peek()=='[':
    self.pop(); index=self.expr(); self.pop(']'); left=('idx',t,index)
  prec={'OR':1,'AND':2,'=':3,'<>':3,'<':3,'>':3,'<=':3,'>=':3,'+':4,'-':4,'*':5,'/':5,'MOD':5}
  while self.peek() in prec and prec[self.peek()]>=minp:
   op=self.pop(); right=self.expr(prec[op]+1); left=('bin',op,left,right)
  return left
 def statements(self,ends=()):
  out=[]
  while self.peek() not in ends and self.peek()!='<EOF>':
   if self.peek()=='IF':
    self.pop(); c=self.expr(); self.pop('THEN')
    branches=[(c,self.statements(('ELSIF','ELSE','END_IF')))]
    while self.peek()=='ELSIF':
     self.pop(); c=self.expr(); self.pop('THEN')
     branches.append((c,self.statements(('ELSIF','ELSE','END_IF'))))
    other=[]
    if self.peek()=='ELSE': self.pop(); other=self.statements(('END_IF',))
    self.pop('END_IF'); self.pop(';'); out.append(('if',branches,other))
   elif self.peek()=='FOR':
    self.pop(); n=self.pop(); self.pop(':='); a=self.expr(); self.pop('TO'); b=self.expr(); self.pop('DO')
    body=self.statements(('END_FOR',)); self.pop('END_FOR'); self.pop(';')
    out.append(('for',n,a,b,body))
   elif self.peek() in ('COP','CPS','BTD'):
    n=self.pop(); self.pop('('); args=[self.expr()]
    while self.peek()==',': self.pop(); args.append(self.expr())
    self.pop(')'); self.pop(';'); out.append(('call',n,args))
   else:
    lhs=self.expr(6); self.pop(':='); rhs=self.expr(); self.pop(';'); out.append(('set',lhs,rhs))
  return out

program=Parser().statements()
with (root/'plc'/'tags_plc.csv').open(encoding='utf-8-sig') as f:
 defs=list(csv.DictReader(f))

class Runtime:
 def __init__(self):
  self.types={d['Name']:d['DataType'] for d in defs}; self.env={}
  for d in defs:
   self.env[d['Name']]=np.zeros(int(d['Dimensions']),dtype=np.float32) if d['Dimensions'] else self.cast(d['Name'],0)
 def cast(self,n,v):
  return np.float32(v) if self.types[n]=='REAL' else bool(v) if self.types[n]=='BOOL' else int(round(float(v)))
 def read(self,e):
  k=e[0]
  if k=='func':
   assert e[1]=='EXP' and len(e[2])==1
   return np.float32(np.exp(np.float32(self.read(e[2][0]))))
  if k=='num': return e[1]
  if k=='var': return self.env[e[1]]
  if k=='idx': return self.env[e[1]][int(self.read(e[2]))]
  if k=='un':
   v=self.read(e[2]); return not v if e[1]=='NOT' else -v if e[1]=='-' else v
  _,op,aa,bb=e; a=self.read(aa); b=self.read(bb)
  if op=='AND': return bool(a) and bool(b)
  if op=='OR': return bool(a) or bool(b)
  if op=='=': return a==b
  if op=='<>': return a!=b
  if op=='<': return a<b
  if op=='>': return a>b
  if op=='<=': return a<=b
  if op=='>=': return a>=b
  real=isinstance(a,np.floating) or isinstance(b,np.floating)
  if real: a=np.float32(a); b=np.float32(b)
  return {'+':lambda:a+b,'-':lambda:a-b,'*':lambda:a*b,'/':lambda:a/b,'MOD':lambda:a%b}[op]()
 def write(self,e,v):
  n=e[1]; v=self.cast(n,v)
  if e[0]=='idx': self.env[n][int(self.read(e[2]))]=v
  else: self.env[n]=v
 def run(self,body=program):
  for st in body:
   kind=st[0]
   if kind=='set': self.write(st[1],self.read(st[2]))
   elif kind=='if':
    for c,b in st[1]:
     if self.read(c): self.run(b); break
    else: self.run(st[2])
   elif kind=='for':
    _,n,a,b,code=st
    for i in range(int(self.read(a)),int(self.read(b))+1): self.env[n]=i; self.run(code)
   else:
    _,name,args=st
    if name=='COP':
     v=struct.unpack('<i',struct.pack('<f',float(self.read(args[0]))))[0]; self.write(args[1],v)
    elif name=='CPS':
     src,dst,count=args; a=int(self.read(src[2])); b=int(self.read(dst[2])); count=int(self.read(count))
     self.env[dst[1]][b:b+count]=self.env[src[1]][a:a+count].copy()
    elif name=='BTD':
     src,sbit,dst,dbit,count=args
     sbit=int(self.read(sbit)); dbit=int(self.read(dbit)); count=int(self.read(count))
     mask=(1<<count)-1; value=(int(self.read(src))>>sbit)&mask
     v=(int(self.read(dst))&~(mask<<dbit))|(value<<dbit); self.write(dst,v)
 def reset(self): self.env['RX_Enable']=False; self.run(); self.env['RX_Enable']=True

def checksum(v):
 a=b=0
 for val in np.asarray(v,dtype=np.float32):
  bits=struct.unpack('<I',val.tobytes())[0]
  for w in (bits&65535,bits>>16): a=(a+w)%65521; b=(b+a)%65521
 return np.array([a,b],np.float32)
