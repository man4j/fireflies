// The same particles take turns being bark, coals, flame, embers and the night sky.
float hashFire(float n) {
    vec3 p=fract(n*vec3(.1031,.1030,.0973));
    p+=dot(p,p.yzx+33.33);
    return fract((p.x+p.y)*p.z);
}

float flicker(float t) {
    return .52*sin(t*5.7)+.31*sin(t*9.3+1.4)+.17*sin(t*15.1);
}

// Two crossed layers, with shorter, tilted pieces leaning into the fire.
void timber(float index,out vec3 a,out vec3 b,out float r) {
    if(index<1.)      { a=vec3(-2.2,.36, .51); b=vec3( 1.53,.39,-1.49); r=.36; }
    else if(index<2.) { a=vec3(-1.78,.41,1.96); b=vec3( 2.32,.41,-.49); r=.41; }
    else if(index<3.) { a=vec3(-1.9,.95,-1.42); b=vec3(.57,1.04,2.13); r=.37; }
    else if(index<4.) { a=vec3(-.39,1.,-1.94); b=vec3(2.03,1.09,1.65); r=.37; }
    else if(index<5.) { a=vec3(-2.46,.32,1.65); b=vec3(.43,1.96,-.38); r=.32; }
    else              { a=vec3(2.49,.31,1.03); b=vec3(-.29,1.93,-.62); r=.3; }
}

// Soft occlusion by nearer logs keeps the coals visible through gaps in the stack.
float transmission(vec3 p,vec3 eye,float own) {
    float cover=0.;
    for(int i=0;i<6;i++) {
        if(float(i)==own) continue;
        vec3 a,b;
        float r;
        timber(float(i),a,b,r);
        vec3 axis=b-a;
        vec3 projected=axis-eye*dot(axis,eye);
        float t=clamp(dot(p-a,projected)/max(.001,dot(projected,projected)),0.,1.);
        vec3 d=a+t*axis-p;
        float depth=dot(eye,d);
        cover=max(cover,smoothstep(0.,r,depth)*(1.-smoothstep(.76*r,r,length(d-eye*depth))));
    }
    return 1.-.94*cover;
}

vec3 firewood(float index,float u,float v,float w,vec3 eye,out vec3 color) {
    vec3 a,b;
    float r;
    timber(index,a,b,r);
    vec3 axis=normalize(b-a);
    vec3 side=normalize(cross(axis,vec3(0,1,0)));
    float angle=TAU*v;
    vec3 normal=cos(angle)*side+sin(angle)*cross(side,axis);
    bool cut=u<.16;
    float along=cut ? step(.08,u) : (u-.16)/.84;
    float rad=cut ? sqrt(w) : 1.;
    float grain=angle*13.+sin(angle*5.+index)+.58*sin(5.*along+angle*3.);
    float ridge=sin(grain)+.4*sin(2.7*grain+along*6.);
    vec3 p=mix(a,b,along)+normal*(rad*r*(1.+.046*ridge+.023*sin(angle*3.)));
    p+=axis*(.018*sin(angle*7.+index)*rad);
    float heat=1.-smoothstep(.45,2.38,length(p.xz));
    float light=.18+.82*max(0.,dot(normal,normalize(vec3(0.,2.2,0.)-p)));
    if(cut) {
        float ring=band(fract(4.*rad+.15*sin(angle*3.)+.1*sin(angle*6.))-.5,.14);
        float split=band(sin(angle*2.5+index+.13*sin(rad*8.)),.12)*smoothstep(.28,.65,rad);
        color=vec3(.9,.38,.115)*(.21+.83*ring+1.72*smoothstep(.86,.99,rad))*(1.-split);
    } else {
        float crack=band(fract(grain/TAU+.04*sin(along*37.+index))-.5,.085);
        float coal=heat*heat*(.16+1.4*crack+.29*band(sin(29.*along+ridge),.23));
        float seam=band(fract(grain*.16)-.5,.13);
        color=vec3(1.,.34,.068)*(.6*light+.15)*(.53+.33*ridge+1.18*rim(along)+.52*seam);
        color+=vec3(.65,.31,.095)*band(dot(eye,normal),.26);
        color+=coal*vec3(1.64,.18,.006);
        color+=vec3(.07,.105,.23)*max(0.,-normal.y)*(.7-.26*ridge);
    }
    float facing=cut ? dot(eye,axis)*(2.*along-1.) : dot(eye,normal);
    color*=mix(.12,1.,smoothstep(-.18,.1,facing));
    color*=.97+.16*flicker(running+.16*p.x)+.08*sin(4.*running-p.z);
    return p;
}

// A parcel keeps the heat and lift of its source as it travels up a folding sheet.
vec3 flame(float lane,float u,float v,float w,float lift,out vec3 color,out float alpha,out float radius) {
    float seed=hashFire(lane+17.)*TAU;
    float x=(lane-5.)*.31;
    float life=.85+.32*sin(seed)+.12*abs(x);
    float age=fract(u+running/life);
    float birth=running-life*age;
    float heat=.5+.5*flicker(birth+seed);
    float h=age*(3.46-1.28*abs(x)+1.4*(heat-.45)+.5*(w-.5))*lift;
    float phase=TAU*v+.87*sin(4.4*birth+seed)+1.6*age;
    float width=(.2+.21*w)*(.84+.25*sin(8.*birth+seed))*(1.-.81*age);
    vec2 p=vec2(x,.51*cos(seed))*(1.-.58*age)+width*polar(phase);
    p.x+=.22*sin(4.1*birth+seed)+.16*sin(h*3.-running*4.3+seed);
    p.y+=.21*cos(4.7*birth-seed);
    p+=age*(.49*polar(birth*3.1)+.26*polar(h*2.7-4.1*running+seed));
    p+=.05*sin(p.yx*12.+h*6.-running*7.);
    float temp=clamp(1.05-age-.17*abs(x)+.26*(heat-.5)+.22*(w-.5),0.,1.);
    color=mix(vec3(.91,.029,.003),vec3(1.26,.37,.017),smoothstep(.1,.64,temp));
    color=mix(color,vec3(1.23,.99,.38),smoothstep(.55,.96,temp));
    color=mix(vec3(.25,.22,.93),color,smoothstep(.0,.14,age+.07*w));
    alpha=smoothstep(.0,.11,age)*(1.-smoothstep(.39+.28*heat,1.,age))*(.48+.38*heat);
    radius=1.06+.37*w;
    return vec3(p.x,.91+.3*cos(x*2.)+.22*sin(seed)+h,p.y);
}

// Consecutive points sample the same ember slightly earlier to leave a short trail.
vec3 spark(float trail,float height,out vec3 color,out float alpha,out float radius) {
    float k=floor(float(gl_VertexID)/8.);
    float seed=hashFire(k)*TAU;
    float reach=hashFire(k+341.);
    float life=1.35+3.45*reach;
    float clock=running-.075*trail;
    float age=fract(clock/life+hashFire(k+71.));
    float t=age*life;
    float h=mix(2.7,height*1.14,reach*(.42+.58*reach))*age*(1.14-.14*age);
    float fan=cos(17.*seed);
    float x=sin(seed)*1.48+(.46*fan+.16)*t+.24*sin(seed+3.1*t);
    x+=.56*age*sin(1.7*clock-h*.62)+.075*sin(7.*t+seed);
    float z=cos(seed)+.32*sin(t*3.+seed)+.25*t*sin(seed*9.);
    float blink=(.68+.32*cos(seed+9.*t))*(.84+.52*flicker(clock-t));
    alpha=smoothstep(0.,.12,age)*(1.-smoothstep(.68,1.,age))*blink*(1.-.94*trail);
    color=mix(vec3(2.9,1.52,.23),vec3(2.4,.51,.035),age);
    radius=(1.03+1.02*hashFire(k+618.))*(1.-.55*trail);
    // Keep the high trails readable against the blue stars on small screens.
    radius*=mix(1.,1.24*max(1.,inversesqrt(mechLight)),smoothstep(.21,.56,h/height));
    return vec3(x,.68+h,z);
}

vec3 mechanism(float id,float u,float v,float w,out vec3 color,out float order,
               inout float alpha,inout float radius) {
    // Fit the sky to the viewport independently of the size of the logs.
    vec2 frame=14./(mechScale*vec2(projectionMatrix[0][0],projectionMatrix[1][1]));
    float center=.5*projectionMatrix[2][1]*frame.y;
    // Ease back after assembly and stay wide through dispersal. The distant
    // sky moves less than the logs, leaving room above the rising embers.
    float pullback=smoothstep(5.,16.,running);
    float zoom=1.-.28*pullback;
    vec3 p;
    // Orbit the camp and sky together, leaving the free swarm's camera untouched.
    mat2 orbit=rotate(.034*(running-11.));
    vec3 viewDir=vec3(modelViewMatrix[0].z,modelViewMatrix[1].z,modelViewMatrix[2].z);
    vec3 eye=viewDir;
    eye.yz=rotate(-.275)*eye.yz;
    eye.xz=eye.xz*orbit;
    float own=-1.;
    if(id<.32) {
        own=floor(6.*id/.32);
        p=firewood(own,u,v,w,eye,color);
        radius=1.16;
        order=.04+.14*p.y+.055*(p.x+2.6);
    } else if(id<.41) {
        float a=TAU*u;
        float r=.25+1.6*sqrt(v);
        bool scatter=id>.368;
        if(scatter) r=1.5+v*v*min(8.,frame.x*.63);
        vec2 xz=r*polar(a);
        float hot=.5+.5*sin(7.*xz.x+4.*sin(4.*xz.y)+1.3*sin(13.*xz.x));
        p=vec3(xz.x,scatter ? .03*w : .12+.27*hot*w,xz.y);
        color=mix(vec3(.48,.015,.004),vec3(1.7,.32,.01),hot*hot)*(.7+.4*flicker(running+xz.x));
        radius=1.38;
        if(scatter) {
            float falloff=1.-smoothstep(1.6,4.8,r);
            color=mix(vec3(.085,.18,.54),vec3(.62,.136,.024),falloff);
            alpha=(.35+.46*w)*(.91+.24*flicker(running-.1*r));
            radius=.78+1.23*falloff;
        }
        order=.04+.24*v;
    } else if(id<.768) {
        float lift=min(1.72,frame.y*.13)*(1.+.13*pullback);
        p=flame(floor((id-.41)*11./.358),u,v,w,lift,color,alpha,radius);
        order=.34+.37*u;
    } else if(id<.808) {
        p=spark(float(gl_VertexID%8)/7.,frame.y,color,alpha,radius);
        order=.68+.31*u;
    } else {
        // Wrap the star field around the camp, curving inwards near the zenith.
        float azimuth=TAU*u;
        float y=v*.98-.24;
        if(id>.928) y=.38+.14*sin(3.*azimuth+.7)+.16*(v+w-1.);
        float phase=TAU*w;
        float distanceXZ=frame.x*(.68+.26*w)*(1.-.32*max(0.,y));
        vec2 ring=orbit*polar(azimuth)*distanceXZ;
        p=vec3(ring.x,frame.y*y,ring.y)*(1.-.09*pullback);
        p.y+=center-.045*pullback*frame.y;
        p.xy+=.055*polar(running*.36+phase);
        float glint=pow(fract(89.3*w),13.);
        float pulse=.68+.32*sin(running*(1.1+w)+u*73.);
        color=mix(vec3(.035,.22,1.),vec3(.31,.18,.99),v);
        color=mix(color,vec3(.28,.75,1.),glint)*pulse;
        float skySize=max(1.,.75/mechSize)*max(1.,inversesqrt(mechLight));
        radius=(1.04+2.55*glint)*skySize;
        // Keep stars on the far side of the fire even when dragged by hand.
        float behind=smoothstep(0.,.36,-dot(viewDir,p)/distanceXZ);
        alpha=behind*smoothstep(-.24,.17,y)*(.74+1.06*glint);
        order=.14+.74*v;
        return p;
    }
    if(p.y<2.32) alpha*=transmission(p,eye,own);
    p.xz=orbit*p.xz;
    p.yz=rotate(.275)*p.yz;
    p*=zoom;
    if(id<.768) radius*=zoom;
    p.y+=center-(.286+.055*pullback)*frame.y;
    return p;
}
