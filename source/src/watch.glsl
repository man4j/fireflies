uniform vec3 watchTime; // local hours, minutes, continuous seconds
uniform vec4 wheels[7]; // centre, signed tooth count, initial phase
const vec3 gold=vec3(1.,.51,.115), pale=vec3(1.,.84,.49);
const vec3 copper=vec3(1.,.265,.075), steel=vec3(.44,.67,1.);
const vec3 blue=vec3(.09,.36,1.), ruby=vec3(1.,.018,.085);

float gleam(float a) {
    return .69+.26*cos(a*2.-.7)+.83*pow(abs(cos(a+.29)),12.);
}

// Rim, teeth, cutout spokes and axle, sampled in the rotating wheel's frame.
vec3 gear(int index,float part,float u,float v,float w,float drive,out vec3 color) {
    vec4 wheel=wheels[index];
    float teeth=abs(wheel.z), r=.025*teeth;
    float angle=wheel.w+drive/wheel.z;
    vec3 metal=index==0 || index==4 || index==2 ? gold : copper;
    if(index==6) metal=steel;
    float a=TAU*u+angle;
    float d=r, z=-.24+.12*w;
    if(part<.32) {
        // A narrower tip leaves space for the mating tooth.
        a=TAU*(floor(u*teeth)+(fract(u*teeth)-.5)*(.62-.34*v))/teeth+angle;
        d+=.095*(v-.5);
        color=mix(metal,pale,.28+.44*v)*(.64+.6*rim(v));
    } else if(part<.58) {
        d-=.048+.103*v;
        color=metal*(.38+.96*rim(v));
    } else if(part<.87) {
        float spokes=teeth>32.?6.:5.;
        float width=fract(spokes*u);
        a=angle+TAU*floor(u*spokes)/spokes;
        d=mix(.085,r-.13,v);
        vec2 spoke=vec2(d,(width-.5)*(.074+.085*rim(v)));
        color=metal*(.42+.59*rim(width));
        return vec3(wheel.xy+rotate(a)*spoke,z);
    } else {
        d=.085+.076*v;
        z=-.34+.48*w;
        color=gold*(.09+.18*rim(v));
    }
    color*=index==6 ? .24 : .54+.33*gleam(a);
    return vec3(wheel.xy+d*polar(a),z);
}

// The case has a machined lip, a recessed minute track and a fluted crown.
vec3 bezel(float part,float u,float v,float w,out vec3 color) {
    float a=TAU*u;
    float d=3., z=.44;
    if(part<.31) {
        d=2.91+.135*v;
        z+=.06*sin(PI*v);
        color=mix(gold,pale,v)*gleam(a)*(.42+1.45*rim(v));
    } else if(part<.60) {
        d=3.05+.032*cos(132.*a);
        z=mix(-.51,.45,v);
        color=mix(steel,pale,.16)*(.26+1.03*rim(v)+.52*band(v-.18,.055))*gleam(a);
    } else if(part<.76) {
        d=2.53+.044*v;
        color=steel*.64;
    } else if(part<.93) {
        float mark=floor(60.*u);
        bool hour=mod(mark,5.)==0.;
        a=(mark+(fract(60.*u)-.5)*(hour?.37:.11))*TAU/60.;
        d=2.86-v*(hour?.244:.092);
        color=hour ? pale*1.45 : steel*.49;
        if(hour && abs(fract(60.*u)-.5)<.2 && v>.13 && v<.86) color=gold*.7;
        if(mark==15.) color*=.6;
    } else {
        float r=.255+.023*cos(24.*a);
        if(v<.29) r=.126;
        if(v>.89) r*=sqrt(max(0.,(1.-v)/.11));
        color=mix(gold,pale,w)*(.43+.61*rim(v)+.2*cos(24.*a));
        return vec3(3.+v*.45,r*polar(a));
    }
    return vec3(d*polar(a),z);
}

vec3 tourbillon(float part,float u,float v,float w,float phase,out vec3 color) {
    float sway=1.56*sin(TAU*2.*watchTime.z);
    float cage=-phase;
    float a=TAU*u;
    float d=.86, z=.12+.05*w;
    if(part<.27) {
        // Balance rim with paired regulating weights.
        a+=cage+sway;
        float stud=step(.73,fract(12.*u));
        d+=.072*v+.046*stud;
        color=mix(gold,pale,stud)*(.56+.63*rim(v));
    } else if(part<.48) {
        float bar=fract(3.*u);
        a=cage+sway+TAU*floor(3.*u)/3.+(bar-.5)*.084/(.2+v);
        d=.09+.78*v;
        color=gold*(.26+.54*rim(bar));
    } else if(part<.76) {
        // The inner end follows the balance and the outer end stays on the cage.
        a=cage+TAU*5.*u+sway*(1.-u);
        d=.13+.63*u+.016*v;
        z=.245;
        color=mix(blue,vec3(.24,.96,1.),u)*1.13;
    } else if(part<.94) {
        a=cage+TAU*floor(3.*u)/3.+.24*sin(PI*v)+(fract(3.*u)-.5)*.107/(.19+v);
        d=.085+.906*v;
        z=.34;
        color=steel*.46;
    } else {
        d=.089*sqrt(v);
        z=.4;
        color=ruby*.5;
    }
    return vec3(wheels[0].xy+d*polar(a),z);
}

vec3 bridges(float part,float u,float v,float w,out vec3 color) {
    int index=1+int(min(5.,floor(u*6.)));
    vec2 center=wheels[index].xy;
    if(part<.45) {
        float t=fract(6.*u);
        vec2 dest=index==6 ? vec2(-.18,2.54) : 2.56*normalize(center);
        vec2 dir=normalize(dest-center);
        vec2 p=mix(center,dest,v)+vec2(-dir.y,dir.x)*((t-.5)*(.15+.19*rim(v))+.09*sin(PI*v));
        color=steel*(.23+1.34*rim(t));
        return vec3(p,.04+.055*w);
    }
    float a=TAU*fract(u*6.), d=.105+.085*v;
    color=gold*(.19+.45*rim(v));
    if(part>.79) {
        d=.085*sqrt(v);
        color=mix(ruby,vec3(1.,.35,.24),pow(w,9.))*.58;
    }
    return vec3(center+polar(a)*d,.17+.048*w);
}

vec3 hands(float part,float u,float v,float w,out vec3 color) {
    bool hour=part<.43, second=part>.81;
    float angle=hour ? watchTime.x/12. : watchTime.y/60.;
    if(second) angle=watchTime.z/60.;
    float len=hour?1.52:2.26;
    float width=(hour?.174:.12)*(1.-.52*v)*(1.-smoothstep(.88,1.,v));
    vec2 p=vec2((u-.5)*width,mix(-.28,len,v));
    color=abs(u-.5)>.33 || v<.3 || v>.86 ? pale*.87 : blue*.29;
    if(second) {
        p=vec2((u-.5)*.029,mix(-.48,2.45,v));
        color=ruby*1.34;
    }
    return vec3(rotate(-TAU*angle)*p,.54+part*.11+w*.018);
}

vec3 mechanism(float id,float u,float v,float w,out vec3 color,out float order,
               inout float alpha,inout float radius) {
    vec3 p;
    // Four escapement beats per second, one full cage revolution per minute.
    float ticks=watchTime.z*4.;
    float phase=TAU*(floor(ticks)+smoothstep(.0,.44,fract(ticks)))/240.;
    // Keep the hands legible above the overlapping wheels and balance spring.
    float gain=.62;
    if(id<.374) {
        int wheel=id<.082?0:id<.128?1:id<.183?2:id<.239?3:id<.317?4:id<.358?5:6;
        p=gear(wheel,fract(id*173.19),u,v,w,phase*42.,color);
        gain=.52;
    } else if(id<.617) {
        p=bezel((id-.374)/.243,u,v,w,color);
    } else if(id<.776) {
        p=tourbillon((id-.617)/.159,u,v,w,phase,color);
        gain=.38;
    } else if(id<.88) {
        p=bridges((id-.776)/.104,u,v,w,color);
    } else if(id<.938) {
        p=hands((id-.88)/.058,u,v,w,color);
        gain=.72;
        radius=1.03;
    } else if(id<.98) {
        // Blued rear plate, countersunk screws and barrel spring.
        float a=TAU*u;
        if(id<.96) {
            float r=2.24+.69*v;
            p=vec3(r*polar(a),-.50);
            color=steel*(.11+.36*rim(v)+.27*band(v-.18,.04));
        } else if(id<.968) {
            p=vec3(2.42*polar(TAU*(floor(12.*u)+.5)/12.)+.066*polar(TAU*v),.07);
            color=steel*.53;
        } else {
            p=vec3(wheels[4].xy+(.24+.67*u)*polar(TAU*4.*u-phase*42./44.),-.35);
            color=steel*.38;
        }
    } else {
        // Fine gold dust travels around the case.
        float a=TAU*u+.38*running, r=2.94+.72*v+.16*sin(4.*a+running);
        p=vec3(r*polar(a),1.35*sin(5.*a+TAU*w));
        color=mix(copper,pale,w);
        alpha=(.14+.52*pow(w,5.))*(.52+.48*cos(8.*a+TAU*v));
        radius=1.24;
    }
    color*=gain;
    order=clamp(.05+.74*length(p.xy)/3.+.14*(p.z+.4),0.,1.);
    float yaw=.85*sin(.115*running-1.72);
    p.xz=rotate(yaw)*p.xz;
    p.yz=rotate(.14)*p.yz;
    return p;
}
