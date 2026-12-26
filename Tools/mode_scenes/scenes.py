"""Masal türü sahneleri (Uyku öncesi, Yeni şeyler öğrenelim, Maceraya çıkalım).

Üç katman: arka, özne, ön. Tuval 300x396, kitap kapağının oranı; `ModeScene` özneyi
ayrı kıpırdatır. Renkler MPTheme paletinden.

    python3 Tools/mode_scenes/scenes.py /tmp/svg && node Tools/mode_scenes/render.js /tmp/svg
"""
import math, sys, os
W, H = 300, 396
P = dict(mor900="#3A2458", mor600="#5C3A8F", mor500="#6A47B8", lav="#8F6BD6", mor100="#DCD0F1", lila="#B9A0EE",
  tepeGece="#53358F", h100="#F9E8BF", h200="#F2D183", h300="#EABA4C", h400="#E0A32E", h500="#C98A1C",
  mer300="#EC8D69", mer400="#E4572E", mer500="#C74522", tur="#E8794F", pembe="#EF8FB4", sap="#FFF3DF",
  y100="#94D3A8", y200="#7CC7B4", y300="#5FB39F", yes400="#2E7D6B", yes500="#26685A", govde="#A9714B",
  filiz="#A9D8AE", filizSap="#5FA35C", filizYaprak="#6CB868", peach="#F5B48A", ink="#241A33", white="#FFFFFF",
  kagit="#FFFBF6", mavi="#9CC4F0", isik="#FFE6A3")
globals().update(P)

def el(t, body="", **a):
    s = " ".join(f'{k.replace("_","-")}="{v}"' for k, v in a.items())
    return f"<{t} {s}>{body}</{t}>" if body else f"<{t} {s}/>"
def c(x, y, r, f, **a): return el("circle", cx=x, cy=y, r=r, fill=f, **a)
def e(x, y, rx, ry, f, **a): return el("ellipse", cx=x, cy=y, rx=rx, ry=ry, fill=f, **a)
def p(d, f="none", **a): return el("path", d=d, fill=f, **a)
def line(d, col, w, **a): return p(d, "none", stroke=col, stroke_width=w, stroke_linecap="round", stroke_linejoin="round", **a)
def g(body, **a): return el("g", body, **a)
def star(x, y, r, f):
    k = r * .22
    return p(f"M{x} {y-r}Q{x+k} {y-k} {x+r} {y}Q{x+k} {y+k} {x} {y+r}Q{x-k} {y+k} {x-r} {y}Q{x-k} {y-k} {x} {y-r}Z", f)
def cloud(x, y, s, f, o=1):
    return g(c(-18,0,13,f)+c(0,-8,18,f)+c(19,-1,14,f)+el("rect",x=-18,y=0,width=37,height=13,fill=f),
             transform=f"translate({x} {y}) scale({s})", opacity=o)
def tree(x, y, s, leaf, trunk):
    return g(el("rect",x=-3,y=-22,width=6,height=26,rx=2,fill=trunk)+e(0,-36,16,20,leaf)+e(-5,-42,6,8,white,opacity=.18),
             transform=f"translate({x} {y}) scale({s})")

# ---------- Uyku öncesi: ay, yorgan olan tepenin altında uyuyor
def bedtime():
    back = el("rect",width=W,height=H,fill="#432A6E")
    back += c(150,196,172,white,opacity=.05)+c(150,196,132,white,opacity=.07)
    for x,y,r,f in [(34,150,9,h300),(262,120,10,h300),(62,92,5,white),(226,76,5,white),(276,196,5,white),(22,214,5,white),
                    (112,60,6,white),(196,36,7,h300),(40,36,6,white),(262,30,4,white),(92,24,4,h200)]:
        back += star(x,y,r,f)
    back += cloud(40,262,1.0,lav,.55)+cloud(268,250,.9,lav,.55)
    # ay
    m = c(150,206,84,h300)
    m += p("M186 130A84 84 0 1 0 224 246A98 98 0 0 1 186 130Z", "#F6D98C")
    m += c(214,178,8,h400,opacity=.45)+c(224,200,4.5,h400,opacity=.45)+c(92,226,6,h400,opacity=.3)
    m += line("M104 208Q117 221 130 208", mor900, 6)+line("M166 208Q179 221 192 208", mor900, 6)
    m += line("M137 231Q148 241 159 231", mor900, 5)
    m += e(101,230,12,8,pembe,opacity=.75)+e(195,230,12,8,pembe,opacity=.75)
    # takke
    cap = p("M80 166C84 112 128 84 176 92C222 98 252 124 254 164C240 146 226 138 212 138C220 148 222 156 221 164Q150 128 80 166Z", mor500)
    cap += p("M128 98C140 92 156 90 170 91C158 106 153 122 152 143Q138 143 124 147C122 128 122 112 128 98Z", lav)
    cap += p("M196 97C210 102 222 109 231 118C222 122 214 129 210 138C206 138 200 139 196 151Q188 147 179 145C180 126 186 108 196 97Z", lav)
    cap += line("M82 168Q150 130 219 166", sap, 19)
    cap += c(254,172,15,sap)+c(250,168,5,white,opacity=.8)
    m += g(cap, transform="rotate(-7 150 160)")
    # yorgan: kareler bir yay boyunca
    cols=[lav,pembe,h300,y200,mor100]
    R=430; cy=262+R
    f="<defs><clipPath id='q'>"+f"<circle cx='150' cy='{cy}' r='{R}'/>"+"</clipPath></defs>"
    q=""
    step=math.radians(8.2)
    for row in range(4):
        r1=R-26-row*56; r2=r1-56
        for k in range(-5,5):
            a1=k*step+ (0 if row%2 else 0); a2=a1+step
            pt=lambda r,a:(150+r*math.sin(a), cy-r*math.cos(a))
            A,B,C,D=pt(r1,a1),pt(r1,a2),pt(r2,a2),pt(r2,a1)
            col=cols[(k+5+row*2)%5]
            q+=p(f"M{A[0]:.1f} {A[1]:.1f}L{B[0]:.1f} {B[1]:.1f}L{C[0]:.1f} {C[1]:.1f}L{D[0]:.1f} {D[1]:.1f}Z",col,stroke=col,stroke_width=1)
            cx=(A[0]+C[0])/2; cyy=(A[1]+C[1])/2; deg=math.degrees((a1+a2)/2)
            kind=(k*3+row)%4
            if kind==0: q+=star(cx,cyy,13,white)
            elif kind==1: q+="".join(c(cx+dx,cyy+dy,3.6,white,opacity=.75) for dx,dy in[(-11,-11),(11,-11),(0,0),(-11,11),(11,11)])
            elif kind==2: q+=g(p("M0 11C-16 0 -11 -13 0 -5C11 -13 16 0 0 11Z",white,opacity=.8),transform=f"translate({cx:.1f} {cyy:.1f}) rotate({deg:.1f})")
            q+=line(f"M{A[0]:.1f} {A[1]:.1f}L{D[0]:.1f} {D[1]:.1f}",white,1.8,stroke_dasharray="5 5",opacity=.8)
        q+=el("circle",cx=150,cy=cy,r=r2,fill="none",stroke=white,stroke_width=1.8,stroke_dasharray="5 5",opacity=.8)
    f+=c(150,cy-7,R,mor900,opacity=.22)
    f+=g(c(150,cy,R,lav)+q,clip_path="url(#q)")
    f+=el("circle",cx=150,cy=cy,r=R-13,fill="none",stroke=kagit,stroke_width=28)
    f+=el("circle",cx=150,cy=cy,r=R-27.5,fill="none",stroke=mor900,stroke_width=3,opacity=.16)
    # ayın elleri yorganın kenarında
    for x in(112,188): f+=e(x,263,15,11,"#F6D98C")+line(f"M{x-4} 266v5",h500,2.4,opacity=.6)+line(f"M{x+4} 266v5",h500,2.4,opacity=.6)
    return back,m,f

# ---------- Yeni şeyler öğrenelim: büyüteç, yaprağın üstünde uğur böceği
def learning():
    back=el("rect",width=W,height=H,fill="#BFE5C6")
    back+=c(150,186,160,white,opacity=.16)
    back+=cloud(48,132,1.0,white,.75)+cloud(262,96,.85,white,.75)+cloud(150,36,.8,white,.6)
    back+=c(44,690,410,y100)+c(270,740,440,y200)
    back+=tree(24,300,1.0,y300,govde)+tree(280,306,.85,yes400,govde)
    # büyüteç
    m=line("M205 268L252 334",mor900,31,opacity=.16)
    m+=line("M200 258L246 324",mor600,30)+line("M200 258L246 324",mor500,22)
    m+=line("M206 256L240 304",lav,5)
    m+=line("M190 243L202 261",h300,20)
    m+="<defs><clipPath id='l'><circle cx='142' cy='186' r='80'/></clipPath></defs>"
    inn=c(142,186,80,"#E9F7E6")+c(142,322,110,y100)
    # yaprak
    inn+=line("M96 290C98 262 104 246 116 232",filizSap,11)
    inn+=p("M52 226C82 178 176 176 232 214C206 258 100 270 52 226Z",filizYaprak)
    inn+=line("M66 226C112 214 166 210 216 215",filizSap,5)
    for x,dx in[(104,-10),(140,-10),(176,-9)]: inn+=line(f"M{x} 219Q{x+dx} 230 {x+dx-2} 242",filizSap,3.6)
    # uğur böceği
    b=line("M112 206v13",mor900,7)+line("M140 210v12",mor900,7)+line("M166 206v12",mor900,7)
    b+=line("M176 150Q178 132 190 128",mor900,5)+c(192,127,6,mor900)+line("M190 153Q200 140 211 142",mor900,5)+c(213,143,6,mor900)
    b+=c(182,178,29,mor900)
    b+=p("M84 206C82 158 112 130 144 134C172 138 184 166 178 207Z",mer400)
    b+=p("M84 206C83 184 89 166 99 153C97 178 104 196 116 206.6Z",mer500,opacity=.55)
    b+=line("M146 136Q132 168 133 205",mor900,4.5)
    b+=c(111,176,11,mor900)+c(158,166,10,mor900)+c(157,195,8,mor900)+c(124,150,7,mor900)+""
    b+=c(177,172,9.5,white)+c(197,173,8.5,white)+c(179.5,173,5,ink)+c(199,174,4.6,ink)+c(181,171,1.8,white)+c(200.4,172,1.6,white)
    b+=line("M180 190Q187 196 194 190",white,3.6)+e(171,187,5,3.4,pembe)
    inn+=g(b,transform="translate(3 20) scale(.9)")
    m+=g(inn,clip_path="url(#l)")
    m+=p("M82 176A62 62 0 0 1 122 127",stroke=white,stroke_width=9,stroke_linecap="round",opacity=.85)+c(76,196,4.5,white,opacity=.85)
    m+=el("circle",cx=142,cy=186,r=85,fill="none",stroke=h500,stroke_width=15)
    m+=el("circle",cx=142,cy=184.5,r=85,fill="none",stroke=h300,stroke_width=13)
    m+=p("M66 148A85 85 0 0 1 126 101",stroke=h100,stroke_width=5,stroke_linecap="round")
    # ön tepe
    f=c(150,308+520,520,yes400)+c(60,900,560,y300,opacity=0)
    for x,y,s,r in[(66,318,1.0,-8),(98,312,.72,10)]:
        f+=g(line("M0 6V-26",filizYaprak,5)+p("M0 -24C-4 -40 -20 -42 -26 -38C-24 -26 -12 -20 0 -24Z",filizYaprak)+p("M0 -24C4 -40 20 -42 26 -38C24 -26 12 -20 0 -24Z",filizSap),transform=f"translate({x} {y}) scale({s}) rotate({r})")
    for x,y,col,s in[(118,322,pembe,1),(276,330,h300,.9),(168,346,white,.8),(30,362,white,.8),(96,372,h300,.9),(220,374,pembe,.9)]:
        f+=g("".join(c(8*math.cos(i*1.2566-1.57),8*math.sin(i*1.2566-1.57),6,col) for i in range(5))+c(0,0,5,h400 if col!=h300 else mer300),transform=f"translate({x} {y}) scale({s})")
    return back,m,f

# ---------- Maceraya çıkalım: sıcak hava balonu, kıvrılan yol, çadır
def adventure():
    back=el("rect",width=W,height=H,fill="#F9C39C")
    back+=c(236,150,74,h200,opacity=.55)+c(236,150,52,h200,opacity=.9)
    back+=cloud(44,196,1.05,white,.85)+cloud(268,228,.9,white,.85)+cloud(62,60,.85,white,.6)+cloud(236,46,.8,white,.6)
    back+=p("M-20 345L58 232L104 290L128 268L206 345Z",lila)+p("M58 232L82 262L66 256L57 266L46 254L38 260Z",white)
    back+=p("M145 345L244 250L340 345Z",lav,opacity=.75)
    # balon
    X,Y=146,168
    env=f"M{X} {Y-86}C{X+62} {Y-86} {X+90} {Y-42} {X+84} {Y-2}C{X+79} {Y+34} {X+38} {Y+52} {X+22} {Y+82}L{X-22} {Y+82}C{X-38} {Y+52} {X-79} {Y+34} {X-84} {Y-2}C{X-90} {Y-42} {X-62} {Y-86} {X} {Y-86}Z"
    m=line(f"M{X-18} {Y+80}L{X-15} {Y+106}M{X+18} {Y+80}L{X+15} {Y+106}M{X} {Y+82}V{Y+106}",mor600,3.4)
    m+=f"<defs><clipPath id='e'><path d='{env}'/></clipPath></defs>"
    s=p(env,mer400)
    s+=p(f"M{X} {Y-90}C{X+76} {Y-70} {X+62} {Y+26} {X+15} {Y+90}L{X-15} {Y+90}C{X-62} {Y+26} {X-76} {Y-70} {X} {Y-90}Z",h300)
    s+=p(f"M{X} {Y-90}C{X+36} {Y-60} {X+32} {Y+20} {X+7} {Y+90}L{X-7} {Y+90}C{X-32} {Y+20} {X-36} {Y-60} {X} {Y-90}Z",sap)
    s+=p(f"M{X-100} {Y-4}Q{X-75} {Y+22} {X-50} {Y+3}Q{X-25} {Y+26} {X} {Y+6}Q{X+25} {Y+26} {X+50} {Y+3}Q{X+75} {Y+22} {X+100} {Y-4}V{Y-32}Q{X} {Y-8} {X-100} {Y-32}Z",mor500)
    s+=star(X,Y-9,12,h200)+star(X-50,Y-15,9,h200)+star(X+50,Y-15,9,h200)
    s+=p(f"M{X+30} {Y-90}C{X+80} {Y-40} {X+60} {Y+30} {X+16} {Y+90}L{X+100} {Y+90}V{Y-90}Z",mor900,opacity=.1)
    m+=g(s,clip_path="url(#e)")
    m+=p(f"M{X-62} {Y-34}Q{X-54} {Y-60} {X-32} {Y-70}",stroke=white,stroke_width=8,stroke_linecap="round",opacity=.6)
    m+=el("rect",x=X-24,y=Y+76,width=48,height=9,rx=4.5,fill=mor600)
    m+=p(f"M{X-23} {Y+106}H{X+23}L{X+18} {Y+136}Q{X+17} {Y+141} {X+12} {Y+141}H{X-12}Q{X-17} {Y+141} {X-18} {Y+136}Z",govde)
    m+=line(f"M{X-19} {Y+119}H{X+19}M{X-17} {Y+130}H{X+17}",h200,3,opacity=.65)
    m+=el("rect",x=X-27,y=Y+101,width=54,height=10,rx=5,fill="#8A5636")
    # ön tepeler, yol, çadır
    f=c(280,742,420,y200)+c(36,700,390,y300)
    f+=p("M196 325C176 336 238 344 214 360C186 378 118 376 92 404L206 404C210 384 262 374 262 356C262 340 204 338 204 325Z",sap)
    f+=g(line("M-5 -46L4 -38M5 -46L-4 -38",govde,3.4)+p("M0 -42L31 2H-31Z",sap)+p("M0 -42L31 2H17Z",tur)+p("M0 -42L-31 2H-17Z",tur)+p("M0 -26Q3 -8 10 2H-10Q-3 -8 0 -26Z","#6B3D25")+c(0,-4,3.4,h300),transform="translate(54 330) scale(1.12)")
    f+=tree(284,342,1.05,yes400,govde)+tree(258,330,.7,y100,govde)
    f+=line("M206 326V296",govde,3.6)+p("M207 296L230 303L207 311Z",mer400)
    f+=e(28,372,13,7,"#D9CFE8")+c(150,386,0,white)
    return back,m,f

out=sys.argv[1]; os.makedirs(out,exist_ok=True)
for name,fn in dict(bedtime=bedtime,learning=learning,adventure=adventure).items():
    for part,body in zip(("back","hero","front"),fn()):
        open(f"{out}/{name}-{part}.svg","w").write(f"<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 {W} {H}' width='{W}' height='{H}'>{body}</svg>")
