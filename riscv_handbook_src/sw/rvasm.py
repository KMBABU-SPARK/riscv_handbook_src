#!/usr/bin/env python3
"""Tiny RV32I assembler + reference instruction-set simulator (for handbook tests)."""
import re, sys
M32 = 0xFFFFFFFF
ABI = {'zero':0,'ra':1,'sp':2,'gp':3,'tp':4,'t0':5,'t1':6,'t2':7,'s0':8,'fp':8,'s1':9,
       'a0':10,'a1':11,'a2':12,'a3':13,'a4':14,'a5':15,'a6':16,'a7':17,
       's2':18,'s3':19,'s4':20,'s5':21,'s6':22,'s7':23,'s8':24,'s9':25,'s10':26,'s11':27,
       't3':28,'t4':29,'t5':30,'t6':31}
def reg(s):
    s = s.strip()
    if s in ABI: return ABI[s]
    m = re.fullmatch(r'x(\d+)', s)
    if m and int(m.group(1)) < 32: return int(m.group(1))
    raise ValueError('bad register '+s)
R_OPS = {'add':(0,0),'sub':(0,0x20),'sll':(1,0),'slt':(2,0),'sltu':(3,0),'xor':(4,0),
         'srl':(5,0),'sra':(5,0x20),'or':(6,0),'and':(7,0)}
I_OPS = {'addi':0,'slti':2,'sltiu':3,'xori':4,'ori':6,'andi':7}
SH_OPS = {'slli':(1,0),'srli':(5,0),'srai':(5,0x20)}
L_OPS = {'lb':0,'lh':1,'lw':2,'lbu':4,'lhu':5}
S_OPS = {'sb':0,'sh':1,'sw':2}
B_OPS = {'beq':0,'bne':1,'blt':4,'bge':5,'bltu':6,'bgeu':7}

def enc_r(f7,rs2,rs1,f3,rd,op): return (f7<<25)|(rs2<<20)|(rs1<<15)|(f3<<12)|(rd<<7)|op
def enc_i(imm,rs1,f3,rd,op):    return ((imm&0xFFF)<<20)|(rs1<<15)|(f3<<12)|(rd<<7)|op
def enc_s(imm,rs2,rs1,f3,op):
    imm &= 0xFFF
    return ((imm>>5)<<25)|(rs2<<20)|(rs1<<15)|(f3<<12)|((imm&0x1F)<<7)|op
def enc_b(imm,rs2,rs1,f3,op):
    imm &= 0x1FFF
    return (((imm>>12)&1)<<31)|(((imm>>5)&0x3F)<<25)|(rs2<<20)|(rs1<<15)|(f3<<12)|(((imm>>1)&0xF)<<8)|(((imm>>11)&1)<<7)|op
def enc_u(imm20,rd,op): return ((imm20&0xFFFFF)<<12)|(rd<<7)|op
def enc_j(imm,rd,op):
    imm &= 0x1FFFFF
    return (((imm>>20)&1)<<31)|(((imm>>1)&0x3FF)<<21)|(((imm>>11)&1)<<20)|(((imm>>12)&0xFF)<<12)|(rd<<7)|op

def parse_mem(s):
    m = re.fullmatch(r'\s*(-?\w+)\s*\(\s*(\w+)\s*\)\s*', s)
    return int(m.group(1),0), reg(m.group(2))

def assemble(text):
    lines, labels, pc = [], {}, 0
    for raw in text.splitlines():
        line = raw.split('#')[0].strip()
        if not line: continue
        while ':' in line:
            lab, line = line.split(':',1); labels[lab.strip()] = pc; line = line.strip()
        if line: lines.append((pc, line, raw.strip())); pc += 4
    words = []
    for pc, line, raw in lines:
        parts = line.split(None,1); mn = parts[0].lower()
        args = [a.strip() for a in parts[1].split(',')] if len(parts)>1 else []
        tgt = lambda a: (labels[a] - pc) if a in labels else int(a,0)
        if mn == 'nop': w = enc_i(0,0,0,0,0x13)
        elif mn == 'mv': w = enc_i(0,reg(args[1]),0,reg(args[0]),0x13)
        elif mn == 'li': w = enc_i(int(args[1],0),0,0,reg(args[0]),0x13)
        elif mn == 'j':  w = enc_j(tgt(args[0]),0,0x6F)
        elif mn in R_OPS:
            f3,f7 = R_OPS[mn]; w = enc_r(f7,reg(args[2]),reg(args[1]),f3,reg(args[0]),0x33)
        elif mn in I_OPS: w = enc_i(int(args[2],0),reg(args[1]),I_OPS[mn],reg(args[0]),0x13)
        elif mn in SH_OPS:
            f3,f7 = SH_OPS[mn]; w = enc_r(f7,int(args[2],0),reg(args[1]),f3,reg(args[0]),0x13)
        elif mn in L_OPS:
            off,rb = parse_mem(args[1]); w = enc_i(off,rb,L_OPS[mn],reg(args[0]),0x03)
        elif mn in S_OPS:
            off,rb = parse_mem(args[1]); w = enc_s(off,reg(args[0]),rb,S_OPS[mn],0x23)
        elif mn in B_OPS: w = enc_b(tgt(args[2]),reg(args[1]),reg(args[0]),B_OPS[mn],0x63)
        elif mn == 'lui':   w = enc_u(int(args[1],0),reg(args[0]),0x37)
        elif mn == 'auipc': w = enc_u(int(args[1],0),reg(args[0]),0x17)
        elif mn == 'jal':   w = enc_j(tgt(args[1]),reg(args[0]),0x6F)
        elif mn == 'jalr':
            if len(args)==2: off,rb = parse_mem(args[1])
            else: off,rb = int(args[2],0), reg(args[1])
            w = enc_i(off,rb,0,reg(args[0]),0x67)
        else: raise ValueError('unknown mnemonic: '+line)
        words.append((pc, w & M32, raw))
    return words

def sext(v,b): v &= (1<<b)-1; return v-(1<<b) if v>>(b-1) else v

def simulate(words, max_steps=100000, dmem_bytes=1024):
    imem = {pc:w for pc,w,_ in words}
    regs = [0]*32; mem = bytearray(dmem_bytes); pc = 0; steps = 0
    def rd(a,n,signed):
        a %= dmem_bytes
        v = int.from_bytes(mem[a:a+n],'little'); return (sext(v,8*n) if signed else v) & M32
    def wr(a,n,v):
        a %= dmem_bytes; mem[a:a+n] = (v & ((1<<(8*n))-1)).to_bytes(n,'little')
    while steps < max_steps:
        w = imem.get(pc, 0x13)
        if w == 0x0000006F: break                     # jal x0,0 : halt loop
        op=w&0x7F; rd_=(w>>7)&31; f3=(w>>12)&7; r1=(w>>15)&31; r2=(w>>20)&31; f7=w>>25
        a,b = regs[r1], regs[r2]; npc = (pc+4)&M32; res=None
        if op==0x33:
            sa=sext(a,32); sb=sext(b,32); sh=b&31
            res={(0,0):a+b,(0,0x20):a-b,(1,0):a<<sh,(2,0):int(sa<sb),(3,0):int(a<b),(4,0):a^b,
                 (5,0):a>>sh,(5,0x20):sa>>sh,(6,0):a|b,(7,0):a&b}[(f3,f7)]
        elif op==0x13:
            imm=sext(w>>20,12); sa=sext(a,32); sh=(w>>20)&31
            res={0:a+imm,2:int(sa<imm),3:int(a<(imm&M32)),4:a^(imm&M32),6:a|(imm&M32),7:a&(imm&M32),
                 1:a<<sh,5:(sa>>sh) if f7==0x20 else a>>sh}[f3]
        elif op==0x03:
            addr=(a+sext(w>>20,12))&M32
            res={0:lambda:rd(addr,1,True),1:lambda:rd(addr,2,True),2:lambda:rd(addr,4,False),
                 4:lambda:rd(addr,1,False),5:lambda:rd(addr,2,False)}[f3]()
        elif op==0x23:
            imm=sext(((w>>25)<<5)|((w>>7)&31),12); addr=(a+imm)&M32
            wr(addr,{0:1,1:2,2:4}[f3],b)
        elif op==0x63:
            imm=sext((((w>>31)&1)<<12)|(((w>>7)&1)<<11)|(((w>>25)&0x3F)<<5)|(((w>>8)&0xF)<<1),13)
            sa,sb=sext(a,32),sext(b,32)
            t={0:a==b,1:a!=b,4:sa<sb,5:sa>=sb,6:a<b,7:a>=b}[f3]
            if t: npc=(pc+imm)&M32
        elif op==0x37: res=w&0xFFFFF000
        elif op==0x17: res=pc+(w&0xFFFFF000)
        elif op==0x6F:
            imm=sext((((w>>31)&1)<<20)|(((w>>12)&0xFF)<<12)|(((w>>20)&1)<<11)|(((w>>21)&0x3FF)<<1),21)
            res=pc+4; npc=(pc+imm)&M32
        elif op==0x67:
            res=pc+4; npc=((a+sext(w>>20,12))&M32)&~1
        else: raise RuntimeError('illegal instr %08x at %x'%(w,pc))
        if res is not None and rd_!=0: regs[rd_]=res&M32
        pc=npc; steps+=1
    return regs, mem, steps

if __name__=='__main__':
    src=open(sys.argv[1]).read(); words=assemble(src)
    out=sys.argv[2]
    open(out+'.hex','w').write(''.join('%08x\n'%w for _,w,_ in words))
    regs,mem,steps=simulate(words)
    open(out+'.exp_regs.hex','w').write(''.join('%08x\n'%r for r in regs))
    mw=[int.from_bytes(mem[i:i+4],'little') for i in range(0,256,4)]
    open(out+'.exp_mem.hex','w').write(''.join('%08x\n'%m for m in mw))
    print('assembled %d instructions, %d executed'%(len(words),steps))
