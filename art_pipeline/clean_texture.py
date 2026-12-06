"""Remove third-party trademarks from the P-Vi.Art atlas and produce kit colourways.
usage: clean_texture.py in.png out.png [hue_deg_target sat_mul val_mul]"""
import sys, cv2, numpy as np
src,dst=sys.argv[1],sys.argv[2]
im=cv2.imread(src); h,w=im.shape[:2]
hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
H,S,V=hsv[...,0].astype(int),hsv[...,1].astype(int),hsv[...,2].astype(int)
green=((H>=60)&(H<=100)&(S>90)&(V>60)).astype(np.uint8)
white=((S<70)&(V>170)).astype(np.uint8)
k=cv2.getStructuringElement(cv2.MORPH_RECT,(9,9))
thin=white&(1-cv2.morphologyEx(white,cv2.MORPH_OPEN,k))
nearg=cv2.dilate(green,cv2.getStructuringElement(cv2.MORPH_RECT,(13,13)))
mask=(thin&nearg)
# wordmark/trefoil marks: fixed rectangles measured on the 1024 atlas (x0,y0,x1,y1)
for x0,y0,x1,y1 in [(92,240,130,282),(628,158,664,190),(198,900,238,938),(452,752,500,806),(196,232,232,262),(926,420,950,470),(448,486,476,508),(436,520,462,552),(0,905,16,940)]:
    reg=im[y0:y1,x0:x1].astype(int); med=np.median(reg.reshape(-1,3),axis=0)
    d=np.abs(reg-med).sum(axis=2)>45
    m=np.zeros((h,w),np.uint8); m[y0:y1,x0:x1]=d; mask|=m
mask=cv2.dilate(mask.astype(np.uint8),np.ones((3,3),np.uint8))*255
out=cv2.inpaint(im,mask,6,cv2.INPAINT_TELEA)
print('masked px',int((mask>0).sum()))
if len(sys.argv)>3:
    th,sm,vm=float(sys.argv[3]),float(sys.argv[4]),float(sys.argv[5])
    hsv=cv2.cvtColor(out,cv2.COLOR_BGR2HSV).astype(np.float32)
    g=((hsv[...,0]>=60)&(hsv[...,0]<=100)&(hsv[...,1]>70)).astype(np.float32)
    g=cv2.GaussianBlur(g,(3,3),0)
    nh=hsv.copy(); nh[...,0]=th/2.0; nh[...,1]=np.clip(hsv[...,1]*sm,0,255); nh[...,2]=np.clip(hsv[...,2]*vm,0,255)
    hsv=hsv*(1-g[...,None])+nh*g[...,None]
    out=cv2.cvtColor(hsv.astype(np.uint8),cv2.COLOR_HSV2BGR)
hs=cv2.cvtColor(out,cv2.COLOR_BGR2HSV).astype(np.float32)
hs[...,1]=np.clip(hs[...,1]*1.15,0,255); hs[...,2]=np.clip(hs[...,2]*1.08,0,255)
out=cv2.cvtColor(hs.astype(np.uint8),cv2.COLOR_HSV2BGR)
cv2.imwrite(dst,out)
