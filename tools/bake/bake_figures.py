"""把立體模型轉成 8 方向像素動作圖。用法：python3 bake_figures.py [輸出資料夾] [只烤哪幾個，例如 hero ines]"""
import math,json,sys
from pathlib import Path
import numpy as np
from PIL import Image
import figure as F
import hero as H
OUT=Path(sys.argv[1]) if len(sys.argv)>1 else Path(__file__).resolve().parents[2]/'art'/'figures'
COLUMNS=44
F.FIRE=F.t('ffe9a0')
ONLY=sys.argv[2:]
def sheet(name,cell,actions,draw):
    if ONLY and name not in ONLY and name!='steps': return
    F.CELL[:]=cell;P=cell[0];col=min(COLUMNS,4096//P);frames=[];info={};lamps={}
    for act,count,loops,extra in actions:
        info[act]=[len(frames)//8,count,loops]
        for i in range(count):
            for d in range(8):
                r=draw(act,i/count if loops else i/max(count-1,1),d*math.pi/4,*extra);frames.append(r[:2])
                if len(r)>2:lamps.setdefault(act,[]).append([round(float(v),1) for v in r[2]])
    rows=-(-len(frames)//col);A=np.zeros((rows*P,col*P,4),'uint8');N=np.zeros((rows*P,col*P,3),'uint8')
    for k,(a,n) in enumerate(frames):
        y,x=k//col*P,k%col*P;A[y:y+P,x:x+P]=a;N[y:y+P,x:x+P]=n
    Image.fromarray(A).save(OUT/f'{name}.png');Image.fromarray(N).save(OUT/f'{name}_normal.png')
    j=lambda d:'{\n'+',\n'.join(f'"{k}": {json.dumps(v)}' for k,v in d.items())+'\n}'
    (OUT/f'{name}.tres').write_text(f'''[gd_resource type="Resource" script_class="FigureSheet" load_steps=4 format=3]

[ext_resource type="Script" path="res://scripts/topdown/figure_sheet.gd" id="1_sheet"]
[ext_resource type="Texture2D" path="res://art/figures/{name}.png" id="2_color"]
[ext_resource type="Texture2D" path="res://art/figures/{name}_normal.png" id="3_normal"]

[resource]
script = ExtResource("1_sheet")
color = ExtResource("2_color")
normal = ExtResource("3_normal")
cell = {P}
origin = Vector2({cell[1]}, {cell[2]})
columns = {col}
actions = {j(info)}
lamps = {j(lamps)}
''',encoding='utf-8');print(name,A.shape,len(frames))
if __name__=='__main__':
    OUT.mkdir(parents=True,exist_ok=True)
    sheet('hero',[104,52,82],[('idle',6,True,()),('walk',8,True,()),('attack_1',9,False,()),('attack_2',9,False,()),('attack_3',10,False,()),('dodge',7,False,()),('hurt',3,False,()),('down',7,False,()),('throw',8,False,()),('cast',9,False,()),('whisper',8,False,())],lambda a,k,y:H.sprite(a,k,y,(104,52,82)))
    S=[('idle',6,True,()),('walk',8,True,()),('windup',6,False,(True,)),('strike',5,False,(True,)),('stagger',3,False,())]
    G={'windup':'wind','stagger':'stag'}
    sheet('shade',[88,44,72],S,lambda a,*r:F.shade_frame(G.get(a,a),*r))
    sheet('guard',[156,78,124],S,lambda a,k,y,g=False:F.shade_frame(G.get(a,a),k,y,g,1.7))
    sheet('beast',[80,40,58],[('idle',4,True,()),('walk',8,True,()),('windup',5,False,(True,)),('strike',6,True,(True,)),('stagger',3,False,())],lambda a,*r:F.beast_frame({'windup':'wind','strike':'rush','stagger':'stag'}.get(a,a),*r))
    sheet('thrower',[92,48,72],S,lambda a,*r:F.mob_frame(F.thrower,G.get(a,a),*r))
    sheet('keeper',[116,58,96],[('idle',6,True,()),('walk',8,True,()),('windup',6,False,()),('strike',4,False,()),('swing',5,False,(True,)),('stagger',3,False,())],lambda a,*r:F.mob_frame(F.keeper,G.get(a,a),*r))
    import ines as I
    sheet('ines',[104,52,82],[('idle',6,True,()),('walk',8,True,()),('talk',6,True,()),('sleep',6,True,())],I.sprite)
    import paul as Q
    sheet('paul',[104,52,82],[('idle',6,True,()),('walk',8,True,()),('talk',6,True,()),('sleep',6,True,())],Q.sprite)
    import theo as T
    sheet('theo',[104,52,82],[('idle',6,True,()),('walk',8,True,()),('talk',6,True,()),('sleep',6,True,())],T.sprite)
    import grace as K
    sheet('grace',[104,52,82],[('idle',6,True,()),('walk',8,True,()),('talk',6,True,()),('sleep',6,True,())],K.sprite)
