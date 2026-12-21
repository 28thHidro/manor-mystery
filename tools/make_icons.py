import cairocffi as cairo, math
S=128
import os
OUT=os.path.join(os.path.dirname(__file__),'..','assets','icons')+os.sep
def surf():
    s=cairo.ImageSurface(cairo.FORMAT_ARGB32,S,S); c=cairo.Context(s); c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_join(cairo.LINE_JOIN_ROUND); return s,c
def gold(c,x0,y0,x1,y1):
    g=cairo.LinearGradient(x0,y0,x1,y1); g.add_color_stop_rgb(0,1.0,0.88,0.55); g.add_color_stop_rgb(0.5,0.85,0.62,0.28); g.add_color_stop_rgb(1,0.55,0.36,0.14); return g
INK=(0.18,0.11,0.06)

def key():
    s,c=surf(); c.translate(64,64); c.rotate(-math.pi/4)
    # bow ring
    c.arc(-30,0,17,0,2*math.pi); c.arc_negative(-30,0,8,2*math.pi,0); c.set_fill_rule(cairo.FILL_RULE_EVEN_ODD)
    c.set_source(gold(c,-47,-17,-13,17)); c.fill_preserve(); c.set_source_rgb(*INK); c.set_line_width(2.5); c.stroke()
    c.set_fill_rule(cairo.FILL_RULE_WINDING)
    # shaft + teeth
    c.rectangle(-14,-5,62,10); c.rectangle(30,5,8,12); c.rectangle(42,5,6,9)
    c.set_source(gold(c,-14,-5,48,17)); c.fill_preserve(); c.set_source_rgb(*INK); c.set_line_width(2.5); c.stroke()
    # engraved L
    c.set_source_rgba(*INK,0.8); c.set_line_width(2); c.move_to(-33,-6); c.line_to(-33,5); c.line_to(-26,5); c.stroke()
    s.write_to_png(OUT+'key_brass.png')

def letter():
    s,c=surf(); c.translate(64,64); c.rotate(-0.12)
    c.rectangle(-40,-30,80,60); c.set_source_rgb(0.93,0.87,0.72); c.fill_preserve(); c.set_source_rgb(*INK); c.set_line_width(2.5); c.stroke()
    c.set_line_width(2); c.set_source_rgba(*INK,0.55)
    for i,w in enumerate([56,60,48,58,30]):
        y=-18+i*9; c.move_to(-30,y); c.line_to(-30+w,y); c.stroke()
    # wax seal
    c.arc(22,20,11,0,2*math.pi); c.set_source_rgb(0.62,0.1,0.1); c.fill_preserve(); c.set_source_rgb(0.3,0.03,0.03); c.set_line_width(2); c.stroke()
    c.set_source_rgba(1,0.8,0.7,0.7); c.set_line_width(1.6); c.move_to(18,15); c.line_to(18,25); c.line_to(25,25); c.stroke()
    s.write_to_png(OUT+'letter.png')

def hairpin():
    s,c=surf(); c.translate(64,64); c.rotate(math.pi/5)
    c.set_line_width(5); c.set_source_rgb(*INK); c.move_to(-46,0); c.line_to(40,0); c.stroke()
    c.set_line_width(3); c.set_source(gold(c,-46,-3,40,3)); c.move_to(-46,0); c.line_to(40,0); c.stroke()
    # ornament
    for dx,r in [(-38,12)]:
        c.arc(dx,0,r,0,2*math.pi); g=cairo.RadialGradient(dx-4,-4,2,dx,0,r); g.add_color_stop_rgb(0,1,1,0.97); g.add_color_stop_rgb(1,0.75,0.72,0.66)
        c.set_source(g); c.fill_preserve(); c.set_source_rgb(*INK); c.set_line_width(2.5); c.stroke()
    for a in range(6):
        ang=a*math.pi/3; x=-38+math.cos(ang)*17; y=math.sin(ang)*17
        c.arc(x,y,3.5,0,2*math.pi); c.set_source(gold(c,x-3,y-3,x+3,y+3)); c.fill_preserve(); c.set_source_rgb(*INK); c.set_line_width(1.5); c.stroke()
    s.write_to_png(OUT+'hairpin.png')

def photo():
    s,c=surf(); c.translate(64,64); c.rotate(0.1)
    c.rectangle(-36,-42,72,84); c.set_source_rgb(0.95,0.92,0.84); c.fill_preserve(); c.set_source_rgb(*INK); c.set_line_width(2.5); c.stroke()
    c.rectangle(-28,-34,56,58); g=cairo.LinearGradient(0,-34,0,24); g.add_color_stop_rgb(0,0.55,0.45,0.32); g.add_color_stop_rgb(1,0.3,0.22,0.14); c.set_source(g); c.fill()
    # two silhouettes
    c.set_source_rgba(0.12,0.08,0.05,0.85)
    for x,h in [(-9,1.0),(10,0.85)]:
        c.arc(x,-12+ (1-h)*10,6*h,0,2*math.pi); c.fill()
        c.move_to(x-11*h,24); c.curve_to(x-10*h,0,x+10*h,0,x+11*h,24); c.fill()
    c.set_source_rgba(*INK,0.6); c.set_line_width(1.6); c.move_to(-20,33); c.line_to(14,33); c.stroke()
    s.write_to_png(OUT+'photo_old.png')
key(); letter(); hairpin(); photo()
print('ok')
