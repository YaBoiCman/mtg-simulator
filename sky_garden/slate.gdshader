shader_type spatial;
render_mode unshaded;
varying vec2 pos;
void vertex(){pos=VERTEX.xz;}
float grain(vec2 p){
    vec3 v=fract(p.xyx*0.1031);
    v+=dot(v,v.yzx+33.33);
    return fract((v.x+v.y)*v.z);
}
float line(float d,float w,float aa){return 1.0-smoothstep(w,w+aa,abs(d));}
void fragment(){
    vec2 p=pos;
    float r=length(p);
    float aa=max(0.001,fwidth(r));
    float a=atan(p.y,p.x+0.00001);
    float border=min(1.18-abs(p.x),0.78-abs(p.y));
    float rings=line(r-0.25,0.001,aa)+line(r-0.27,0.001,aa)+line(r-0.63,0.001,aa);
    float star=line(r-0.035-0.13*pow(abs(cos(4.0*a)),9.0),0.002,aa);
    float frame=line(border-0.023,0.002,aa)+line(border-0.039,0.001,aa);
    vec3 base=mix(vec3(0.009,0.025,0.049),vec3(0.023,0.115,0.128),smoothstep(0.0,0.58,border));
    base*=0.94+0.12*grain(floor(p*240.0));
    ALBEDO=mix(base,vec3(0.69,0.44,0.17),clamp(frame*0.68+rings*0.19+star*0.48,0.0,1.0));
}
