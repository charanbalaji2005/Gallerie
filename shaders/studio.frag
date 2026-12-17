#version 460 core
#include <flutter/runtime_effect.glsl>
uniform vec2 frame;
uniform vec2 extent;
uniform vec2 pan;
uniform float zoom;
uniform float angle;
uniform float light;
uniform float contrast;
uniform float saturation;
uniform float heat;
uniform float radius;
uniform float shade;
uniform float mode;
uniform float strength;
uniform float fit;
uniform float tint;
uniform float exposure;
uniform float highlights;
uniform float shadows;
uniform float sharp;
uniform float foreground;
uniform vec3 darkInk;
uniform vec3 brightInk;
uniform sampler2D source;
out vec4 fragColor;
float noise(vec2 p){
 return fract(sin(dot(p,vec2(34.71,87.02)))*13615.83);
}
vec3 readPixel(vec2 p){return texture(source,clamp(p,vec2(0.001),vec2(0.999))).rgb;}
void main(){
 vec2 uv=FlutterFragCoord().xy/frame;
 vec2 offset=uv-0.5;
 float c=cos(angle),s=sin(angle);
 vec2 cover=mat2(abs(c),abs(s),abs(s),abs(c))*frame/extent;
 vec2 p=mat2(c,-s,s,c)*((offset-pan)*frame)/(max(cover.x,cover.y)*zoom*extent)+0.5;
 vec2 back=p;
 if(fit>.5){
 vec2 bounds=mat2(abs(c),abs(s),abs(s),abs(c))*extent;
 float scale=min(frame.x/bounds.x,frame.y/bounds.y);
 p=mat2(c,-s,s,c)*((offset-pan)*frame)/(scale*zoom*extent)+.5;
 }
 float border=max(abs(p.x-.5),abs(p.y-.5));
 bool outside=fit>.5&&border>.5;
 if(outside)p=back;
 float dist=length(offset*vec2(1.,frame.y/frame.x));
 int m=int(mode+0.5);
 float grain=noise(floor(uv*vec2(560.,560.*frame.y/frame.x)))-0.5;
 float blur=radius+(outside?.035:0.);
 vec2 orig=p;
 if(m==20)p=floor(p*78.)/78.;
 if(m==24)p.x+=sin(uv.x*170.)*.011;
 if(m==25)blur+=.024*smoothstep(.0,.6,dist);
 if(m==26)blur+=.032*smoothstep(.0,.4,abs(offset.y));
 if(m==4){p+=grain*0.023;blur+=0.008;}
 if(m==11) blur+=0.022*smoothstep(0.15,0.42,dist);
 if(m==12) blur+=0.027*smoothstep(0.47,0.98,uv.y);
 vec3 rgb=readPixel(p);
 if(blur>0.00001||m==5){
   vec3 sum=rgb;
   for(int i=1;i<=24;i++){
     float t=float(i)*2.39996;
     sum+=readPixel(p+vec2(cos(t),sin(t))*sqrt(float(i)/24.)*(blur+0.018*step(4.9,mode)*step(mode,5.1)));
   }
   rgb=m==5?rgb+sum*sum*0.00074:sum/25.;
 }
 vec3 clean=readPixel(orig);
 if(m==4||m==5||m==11||m==12||m==20||m>=24)rgb=mix(clean,rgb,strength);
 vec2 stepSize=1.5/extent;
 if(sharp>0.)rgb+=sharp*(4.*clean-readPixel(p+stepSize.xy)-readPixel(p-stepSize.xy)-readPixel(p+vec2(stepSize.x,-stepSize.y))-readPixel(p+vec2(-stepSize.x,stepSize.y)));
 rgb*=exp2(exposure);
 rgb+=vec3(.11,-.18,.11)*tint;
 float lum=clamp(dot(rgb,vec3(.21,.72,.07)),0.,1.);
 rgb+=highlights*lum*lum*.53+shadows*(1.-lum)*(1.-lum)*.53;
 vec3 weights=vec3(0.2126,0.7152,0.0722);
 rgb=mix(vec3(dot(weights,rgb)),rgb,saturation);
 rgb=(rgb-0.5)*contrast+0.5+light+heat*vec3(.19,.028,-.21);
 float y=clamp(dot(rgb,weights),0.,1.);
 vec3 neutral=rgb;
 if(m==1)rgb=vec3(smoothstep(.32,.98,y));
 if(m==2)rgb=mix(darkInk,brightInk,y);
 if(m==3)rgb+=grain*.29;
 if(m==6)rgb+=vec3(.92,.32,.12)*pow(1.-uv.x,4.)*smoothstep(.1,.85,uv.y);
 if(m==7)rgb*=.27+.73*smoothstep(.21,.29,length(fract(uv*frame/frame.x*89.)-.5)+y*.31);
 if(m==8)rgb=mix(rgb,vec3(.99,.82,.91),.32);
 if(m==9)rgb=mix(rgb,mix(darkInk,brightInk,uv.y),.36);
 if(m==10)rgb*=1.-.76*smoothstep(.17,.68,length(offset));
 if(m==13)rgb=vec3(y);
 if(m==14)rgb=vec3(1.23,1.04,.81)*y;
 if(m==15)rgb=rgb*vec3(.91,.77,.64)+vec3(.12,.08,.10);
 if(m==16)rgb=rgb*1.23-.12+mix(vec3(-.08,.09,.12),vec3(.14,.02,-.1),y);
 if(m==17)rgb=rgb*.68+.18;
 if(m==18)rgb.rb=vec2(readPixel(p+vec2(.012,0)).r,readPixel(p-vec2(.012,0)).b);
 if(m==19)rgb+=vec3(.19,.1,.29)*(grain+uv.y-.5);
 if(m==21)rgb=mix(rgb,vec3(y),smoothstep(.22,.67,length(normalize(max(rgb,vec3(.01)))-normalize(brightInk))));
 if(m==22)rgb=rgb*.87+vec3(.13,.11,.07)+.14*grain+.017*sin(uv.y*910.);
 if(m==23)rgb=mix(rgb,brightInk,.44);
 rgb=mix(neutral,rgb,strength);
 if(fit>1.5)rgb=mix(rgb,mix(readPixel(vec2(.5,.08)),readPixel(vec2(.5,.92)),uv.y)*.57,smoothstep(.41,.5,border));
 float alpha=1.;
 if(foreground>.5){
 vec3 sky=(readPixel(vec2(.05,.06))+readPixel(vec2(.95,.06)))*.5;
 alpha=smoothstep(.32,.58,length(clean-sky))*smoothstep(.06,.18,uv.y);
 }
 fragColor=vec4(clamp(rgb*(1.-shade),0.,1.)*alpha,alpha);
}
