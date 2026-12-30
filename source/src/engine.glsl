// One unit of stroke is 180 crank degrees.
uniform float cycleStroke, density;
vec2 cylinder; // zero-based index and delay in half revolutions
const float pitch=2.14;
float stroke;
float station;
mat3 eyeTransform;
mat3 engineNormal;
const float PI = TAU*.5;
const float shaftY = -1.52;
const float crank = .54;
const float rod = 1.80;
const float roof = 1.36;
const float bore = .718;
const vec3 steel = vec3(.38,.60,.90);
const vec3 ice = vec3(.69,.87,1.);
const vec3 brass = vec3(1.,.51,.19);
const vec3 aqua = vec3(.08,.84,1.);
const vec3 fire = vec3(1.,.22,.04);

vec2 polar(float a) { return vec2(cos(a),sin(a)); }
float band(float x, float width) { return 1.-smoothstep(.0,width,abs(x)); }
float edge(float v) { return band(min(v,1.-v),.07); }
float polish(float x) { return .25+.48*band(x+.54,.47)+.86*band(x-.28,.21)+.38*band(x-.82,.13); }

// Annular surface normal to the crankshaft, with two polished rims.
vec3 bearing(float u,float v,float inner,float outer,float z,inout vec3 color) {
    vec2 d=polar(TAU*u);
    color *= .38+.31*abs(d.x)+.8*edge(v);
    return vec3(d*mix(inner,outer,v),z);
}

// One throw per cylinder. The two webs connect adjacent main journals
// through the offset crankpin. Only the last journal carries a flywheel.
vec3 crankshaft(float id,float u,float v,float angle,out vec3 color) {
    vec2 d=polar(TAU*u);
    float side=v<.5?-1.:1.;
    float t=fract(2.*v);
    vec3 p;
    color=steel;
    if(id<.032 && cylinder.x==3.) {
        float a=TAU*u;
        float r=.88+.16*v+.032*step(.5,fract(72.*u));
        if(id<.012) {
            a=TAU*(floor(9.*u)+.18*fract(9.*u))/9.;
            r=.17+.72*v;
        }
        p=vec3(r*polar(a),pitch*.5+.086+.15*fract(id*15731.));
        color=ice*(.56+.64*edge(v));
    } else if(id<.058) {
        float end=.5*pitch;
        if(cylinder.x==3. && side>0.) end+=.24;
        float z=mix(.47,end,t);
        float ring=band(z-.82,.13);
        p=vec3(d*(.143+.063*ring),side*z);
        color=mix(steel*.94,brass*.83,ring);
        if(cylinder.x==0. && side<0. && id<.024) {
            p=vec3(d*(.45+.03*cos(6.*PI*t)),-pitch*.5-.24*t);
            if(id<.008) p.xy*=sqrt(fract(id*15731.));
            color=ice*(.54+.92*edge(t));
        }
    } else if(id<.135) {
        float face=fract(id*15731.);
        float z=side*mix(.236,.478,face);
        if(id<.103) {
            float a=(2.*u-1.)*1.03;
            float r=.245+.554*t;
            if(id<.075) r=.754+.045*t;
            p=vec3(r*sin(a),-r*cos(a),z);
            color=steel*(.73+1.43*edge(t)+1.2*edge(u)+.68*edge(face));
        } else {
            p=vec3((2.*u-1.)*(.282-.1*t),mix(-.36,crank,t),z);
            color=steel*(.93+1.2*edge(u)+.83*edge(face));
        }
    } else {
        p=vec3(.132*d+vec2(0.,crank),mix(-.26,.26,v));
        color=brass*(.45+.4*edge(v));
    }
    p.xy=rotate(-angle)*p.xy;
    p.y+=shaftY;
    return p;
}

vec3 connectingRod(float id,float u,float v,vec2 pin,float wrist,out vec3 color) {
    vec2 axis=(vec2(0.,wrist)-pin)/rod;
    vec2 right=vec2(axis.y,-axis.x);
    vec3 p;
    color=ice;
    float z=fract(id*15731.);
    if(id<.203) {
        float width=.074+.073*pow(1.-v,5.)+.026*pow(v,5.);
        float x=2.*u-1.;
        p=vec3(width*x,mix(.16,rod-.08,v),.18-.125*z+.032*smoothstep(.55,.79,abs(x)));
        color=steel*(.22+.42*smoothstep(.54,.77,abs(x))+.44*edge(u));
    } else if(id<.228) {
        color=(id<.22?ice:brass)*.66;
        p=id<.22?bearing(u,v,.129,.213,.228,color):bearing(u,v,.094,.129,.234,color);
        p.z-=.16*z;
    } else {
        p=vec3(.091*polar(TAU*u),mix(-.105,.255,v));
        color=brass*.85;
    }
    p.xy=pin+right*p.x+axis*p.y;
    return p;
}

vec3 piston(float id,float u,float v,float wrist,out vec3 color) {
    vec3 p;
    float a=TAU*u;
    vec2 d=vec2(sin(a),cos(a));
    float front=dot(engineNormal*vec3(d.x,0.,d.y),vec3(0.,0.,1.));
    color=ice;
    if(id<.301) {
        float r=.68;
        float h=mix(-.218,.298,v);
        p=vec3(r*d.x,h,r*d.y);
        float hole=length(p.xy);
        float groove=step(.127,h)*step(h,.268)*step(.69,fract((h-.127)/.047));
        color=steel*(.21+1.2*polish(d.x)+.84*edge(v))*(1.-.94*groove);
        color*=smoothstep(.127,.151,hole)*(.06+.94*smoothstep(-.05,.34,front));
        if(h<-.046) color*=smoothstep(.0,.026,.55+.12*cos(16.*h)-abs(p.x));
    } else if(id<.332) {
        // Three compression rings and the crown.
        float ring=floor(v*4.);
        p=vec3(.689*d.x,.136+.047*ring+.016*fract(v*4.),.689*d.y);
        color=(ring<.5?brass:ice)*(.24+.54*polish(d.x))*smoothstep(-.14,.3,front);
        if(ring>2.5) {
            p=vec3(d.x,.0,d.y)*(.688*sqrt(fract(v*4.)));
            p.y=.308;
            color=ice*.42;
        }
    } else if(id<.355) {
        color=id<.348?ice:brass;
        p=id<.348?bearing(u,v,.102,.15,.687,color):bearing(u,v,.066,.102,.691,color);
        float side=fract(id*15731.)<.5?-1.:1.;
        p.z*=side;
        color*=.1+.36*smoothstep(-.1,.6,engineNormal[2].z*side);
    } else {
        p=vec3(.078*polar(TAU*u),mix(-.678,.678,v));
        color=brass*.32;
    }
    p.y+=wrist;
    return p;
}

// Centre line of a port, from the valve seat to the outside of the head.
vec2 port(float s) {
    float bend=min(1.,s*1.85);
    return vec2(.36+1.79*s,roof+.49*bend*(2.-bend));
}

vec3 duct(float u,float v,float side,float id,out vec3 color) {
    vec2 q=port(v), tangent=normalize(port(v+.002)-port(v-.002));
    vec2 n=vec2(-tangent.y,tangent.x);
    float a=TAU*u;
    float r=.174+.024*sin(PI*v)+.043*smoothstep(.95,.969,v);
    vec3 p=vec3(q+r*cos(a)*n,sin(a)*r);
    if(id>.718) {
        p.xy=q+n*r*sign(u-.5);
        p.z=.02*fract(2.*u);
        color=mix(steel,side<0.?aqua:brass,.58)*(.64+.26*edge(v));
    } else {
        color=steel*(.15+.22*step(sin(a),0.)+.36*edge(v));
        if(v>.952) color=ice*(.85+.9*band(v-.969,.007));
        if(id<.677) {
            p.x=1.86+.038*u;
            p.y=roof+.49+.238*cos(TAU*v);
            p.z=.238*sin(TAU*v);
            color=steel*(.8+.65*edge(u));
        }
    }
    p.x*=side;
    return p;
}

// Keep the silhouette legible through rotation. Each point has a fixed
// threshold, so changing density reveals a stable subset of the same shell.
float shellVisibility(vec3 p,vec3 normal,float id) {
    vec3 eye=normalize((modelViewMatrix*vec4(eyeTransform*vec3(p.xy,p.z+station),1.)).xyz);
    float facing=abs(dot(eye,engineNormal*normal));
    float rim=1.-smoothstep(.02,.53,facing);
    float keep=mix(density*density,1.-pow(1.-density,4.),rim);
    float seed=fract(id*15731.);
    return smoothstep(.0,.08,keep*1.08-seed)*(.25+.75*rim+.37*density);
}

// Continuous crankcase and head. Only the ends of the bank have covers.
vec3 housing(float id,float u,float v,out vec3 color,out vec3 normal) {
    vec2 d=polar(TAU*u);
    float side=u<.5?-1.:1.;
    float t=fract(2.*u);
    float z=(v-.5)*pitch;
    vec3 p;
    color=steel;
    if(id<.451) {
        normal=vec3(0.,1.,0.);
        p=vec3(.98*(2.*u-1.),-.49+.05*fract(id*8231.),z);
        color=ice*(.48+1.14*edge(u));
    } else if(id<.487) {
        if(id>.479 && (cylinder.x==0. || cylinder.x==3.)) {
            float end=cylinder.x==0.?-1.:1.;
            normal=vec3(0.,0.,end);
            p=vec3(d.y<0.?.96*d*sqrt(v):vec2(.96*(4.*u-1.),v*1.04),end*pitch*.5);
            color*=.81+1.15*band(length(p.xy)-.31,.055);
        } else if(id<.469) {
            normal=vec3(d.x,-abs(d.y),0.);
            p=normal*.968;
            p.z=z;
            color*=.75+.92*edge(v);
        } else {
            normal=vec3(side,0.,0.);
            p=vec3(side*.968,1.04*t,z);
            color*=.52+1.2*edge(t)+.72*edge(v);
        }
        p.y+=shaftY;
    } else {
        // Filleted top and bottom rails run the length of the head.
        normal=vec3(side,0.,0.);
        p=vec3(side*.97,mix(1.27,2.38,t),z);
        color*=.45+1.05*edge(t);
        if(id>.505) {
            normal=vec3(0.,side,0.);
            p=vec3(.97*(2.*t-1.),side<0.?1.27:2.38,z);
            color=ice*(.44+1.04*edge(t));
            if(id<.51) {
                p.x=sign(t-.5)*.97;
                color=steel*1.6;
            }
        }
        if(id>.513 && (cylinder.x==0. || cylinder.x==3.)) {
            float end=cylinder.x==0.?-1.:1.;
            normal=vec3(0.,0.,end);
            p=vec3((2.*u-1.)*.97,1.27+1.11*v,end*pitch*.5);
            color=steel*(.62+1.1*edge(v)+1.4*edge(u));
        }
    }
    return p;
}

vec3 block(float id,float u,float v,out vec3 color,out float alpha) {
    vec3 p, normal;
    float a=TAU*u;
    vec2 d=polar(a);
    normal=vec3(d.x,0.,d.y);
    color=steel;
    if(id<.39) {
        // Full liner and its two retaining bands.
        float h=mix(-.51,roof,v);
        if(id<.368) h=(v<.5?-.51:roof-.068)+.068*fract(v*2.);
        p=.755*normal;
        p.y=h;
        color*=.81+.35*polish(d.x)+.8*edge(v);
    } else if(id<.445) {
        // The cooling fins wrap around the barrel. Most points trace the rims.
        float row=floor(11.*v);
        float t=fract(11.*v);
        float r=1.018-.036*cos(.6283*row);
        if(id<.429) {
            p=r*normal;
            p.y=.036*t;
            color=ice*(.78+.5*edge(t));
        } else {
            p=mix(.755,r,t)*normal;
            p.y=.016;
            color*=.61;
        }
        p.y+=-.39+.152*row;
    } else {
        p=housing(id,u,v,color,normal);
    }
    alpha=shellVisibility(p,normal,id);
    if(id>=.445 && id<.487) alpha=mix(alpha,sqrt(alpha),.65);
    return p;
}

// The cam turns at half crank speed. Lift follows the same lobe that we draw.
float camLift(float angle) { return .185*pow(max(0.,cos(angle*2.)),2.)*step(abs(angle),PI*.25); }

vec3 valveTrain(float id,float u,float v,float side,out vec3 color) {
    float phase=stroke-(side<0.?.5:3.5);
    float cam=mod(phase*PI*.5+PI,TAU)-PI;
    float lift=camLift(cam);
    float a=TAU*u;
    vec2 d=polar(a);
    vec3 p;
    if(id<.546) {
        p=vec3(.037*d.x,v*.81-lift,.037*d.y);
        color=ice*(.17+.27*polish(d.x));
    } else if(id<.569) {
        float r=.185*sqrt(v);
        p=vec3(r*d.x,.065*pow(1.-v,4.)-lift,r*d.y);
        color=ice*(.18+.37*edge(v));
    } else if(id<.599) {
        float helix=TAU*6.*v;
        float radius=.101+.014*d.x;
        p=vec3(radius*cos(helix),mix(.398,.757-lift,v)+.014*d.y,radius*sin(helix));
        color=steel*(.36+.32*sin(helix))+.015;
    } else if(id<.613) {
        p=vec3(.126*d.x,.756+.044*v-lift,.126*d.y);
        color=brass*(.24+.29*polish(d.x));
    } else {
        float lobe=camLift(mod(a+PI,TAU)-PI);
        float r=.15+lobe;
        p=vec3(rotate(-cam)*vec2(sin(a),-cos(a))*mix(.074,r,v),.03);
        if(id>.637) {
            p=vec3(.073*polar(a)*sqrt(v),.06);
            color=brass*.62;
        } else color=steel*(.38+.96*edge(v));
        p.z+=.18*(fract(id*15731.)-.5);
        if(id>.635) {
            p=vec3(.075*d,pitch*(v-.5));
            color=brass*.85;
        }
        p.y+=.95;
    }
    p.xy=rotate(-.33)*p.xy+vec2(.36,roof);
    p.x*=side;
    return p;
}

vec3 plug(float u,float v,out vec3 color) {
    float h=.89*v;
    float r=h<.11?.019:h<.39?.076:h<.52?.125:h<.8?.077:.043;
    r+=h>.13&&h<.39?.008*sin(200.*h):.0;
    r+=h>.54&&h<.8?.014*sin(114.*h):.0;
    vec2 d=polar(TAU*u);
    color=(h>.54&&h<.8?ice:brass)*(.32+.45*polish(d.x));
    return vec3(d.x*r,roof-.086+h,d.y*r);
}

// Follow a parcel from the intake port into two rolling vortices, then out
// through the exhaust. Motion is reversible when scrubbing the crank angle.
vec3 charge(float u,float v,float id,float crown,out vec3 color,out float alpha) {
    float life = (id-.74)/.252;
    float seed = fract(127.37*life);
    float side = u<.5?-1.:1.;
    float spin = TAU*fract(2.*u);
    float room = roof-crown;
    float enter = stroke-(.043+.907*v);
    float leave = 3.04+.88*fract(life*81.3)-stroke;
    float age = min(enter,leave);
    float dir = enter<leave?-1.:1.;
    float flame = smoothstep(1.966,2.025,stroke);
    float cool = smoothstep(2.28,3.54,stroke);

    // Curl the jet down the centre, then roll it out along the crown.
    float swirl = (3.4+1.24*seed)*enter + 2.45*life + side*.47 + .42*sin(spin);
    float r = .29+.59*life+.11*cos(3.*swirl+spin);
    float z = .54*sin(spin)*(.28+.7*seed);
    float x = side*.425*(1.+1.13*r*sin(swirl)) + .095*sin(2.*swirl+spin);
    float h = .485+.466*r*cos(swirl)+.052*sin(spin+5.*life);
    h = clamp(h,.016,.984);
    vec3 chamber = vec3(clamp(x,-.97,.97)*sqrt(bore*bore-z*z),crown+room*h,z);
    // The ignition kernel expands from the electrode. Fold hot streaks into
    // the cooler gas instead of translating the intake vortices unchanged.
    float spreadTime=smoothstep(1.95,2.33,stroke);
    float burn=stroke-2.;
    float turbulence=sin(spin+6.*v+4.*burn)+.47*sin(14.*life-7.*burn+spin);
    float curlAngle=8.*life-1.6+3.1*burn+.44*turbulence+.33*side;
    float radius=.51-.34*life+.11*sin(spin-3.*burn);
    float flameX=side*(.42+radius*sin(curlAngle))+.084*turbulence;
    float flameY=.48-radius*cos(curlAngle)+.068*turbulence;
    // Keep an upward tongue of fire connected to the plug during expansion.
    float core=smoothstep(.71,.95,v)*(1.-smoothstep(2.44,2.96,stroke));
    flameX=mix(flameX,.21*sin(spin+5.*life)+.12*sin(7.*burn+life*3.),core);
    flameY=mix(flameY,.17+.8*life,core);
    vec3 plume=vec3(clamp(flameX,-.98,.98)*sqrt(bore*bore-z*z),
                    crown+room*clamp(flameY,.028,.97),z);
    chamber=mix(chamber,plume,spreadTime);
    // Stream tubes narrow under each valve head.
    float travel = -age*3.2;
    float spread = (.046+.107*seed)*(.32+.68*smoothstep(-.04,.39,travel));
    vec2 flow = port(max(0.,travel));
    float gap = smoothstep(-.12,.025,age)*(1.-smoothstep(.105,.28,age));
    vec2 jet = vec2(.36*dir,roof)+vec2(-dir*.33,-room*.86)*smoothstep(0.,.31,age);
    vec2 center = age<0.?vec2(dir*flow.x,flow.y):jet;
    float curl = spin+travel*5.+.67*sin(stroke*9.+life*3.);
    vec2 normal = mix(vec2(1.,0.),vec2(0.,1.),smoothstep(0.,.42,travel));
    vec3 stream = vec3(center+normal*spread*cos(curl),spread*sin(curl)+.018);
    stream.x+=dir*side*.208*gap;
    vec3 p = mix(stream,chamber,smoothstep(.10,.42,age));
    p.y=mix(p.y,clamp(p.y,crown+.006,roof-.004),smoothstep(-.01,.04,age));
    alpha = smoothstep(0.,.12,stroke)*(1.-smoothstep(3.82,4.,stroke));
    alpha *= 1.-smoothstep(.88,1.27,travel);

    float wave = length((p-vec3(0.,roof-.076,0.))*vec3(1.,.72,1.));
    float front = 2.98*(stroke-1.966) - wave + .075*sin(18.*p.x+spin);
    float lit = smoothstep(-.072,.048,front);
    float sparkle = .38+.95*pow(seed,3.);
    float wisps = .48+.7*pow(.5+.5*cos(16.*life+.62*sin(swirl)),3.);
    vec3 mist = mix(vec3(.018,.47,1.),vec3(.22,1.,1.),seed);
    mist = mix(mist,vec3(.38,.22,1.),.62*smoothstep(1.,2.,stroke));
    vec3 hot = mix(vec3(1.,.067,.006),vec3(1.,.68,.105),.5+.5*sin(6.*life+1.6*spin));
    hot = mix(hot,vec3(.84,.165,.056),cool);
    hot += vec3(.39,.73,.53)*band(front,.23);
    hot = mix(hot,vec3(.34,.38,.55),.66*smoothstep(3.22,4.,stroke));
    float density = mix(.23,.66,smoothstep(.2,1.28,room));
    float light = mix(.86,density,smoothstep(.025,.25,age));
    color= mix(mist,hot,lit)*light*sparkle*wisps;
    color*= 1.+flame*(1.-smoothstep(2.36,2.83,stroke))*(.84+.7*core);
    return p;
}

vec3 spark(float u,float v,float crown,out vec3 color,out float alpha) {
    float burst = smoothstep(1.938,1.985,stroke)*(1.-smoothstep(2.08,2.31,stroke));
    alpha=burst;
    color=mix(vec3(.82,.83,1.),vec3(1.,.46,.06),v)*1.6;
    float a=TAU*u;
    float d=v*v*(.05+.19*burst);
    return vec3(d*sin(a),max(crown,roof-.065-d*abs(cos(a))),.075*cos(3.*a)*v);
}

vec3 enginePoint(float id,vec2 indexAndPhase,mat3 orientation,float perspectiveScale,
                 out float order,out vec3 color,out float alpha) {
    cylinder=indexAndPhase;
    eyeTransform=orientation*perspectiveScale;
    engineNormal=normalMatrix*orientation;
    float u=position.x, v=position.y;
    float side=u<.5?-1.:1.;
    float s=fract(2.*u);
    station=(cylinder.x-1.5)*pitch;
    stroke=mod(cycleStroke+4.-cylinder.y,4.);
    float angle=PI*stroke;
    vec2 pin=vec2(crank*sin(angle),shaftY+crank*cos(angle));
    float wrist=pin.y+sqrt(rod*rod-pin.x*pin.x);
    vec3 p;
    alpha=1.;
    if(id<.16) {
        p=crankshaft(id,u,v,angle,color);
        order=.04;
    }
    else if(id<.235) { p=connectingRod(id,u,v,pin,wrist,color); order=.23; }
    else if(id<.36) { p=piston(id,u,v,wrist,color); order=.4; }
    else if(id<.52) { p=block(id,u,v,color,alpha); order=.55; }
    else if(id<.645) { p=valveTrain(id,s,v,side,color); order=.68; }
    else if(id<.67) { p=plug(u,v,color); order=.78; }
    else if(id<.74) { p=duct(s,v,side,id,color); order=.86; }
    else if(id<.992) { p=charge(u,v,id,wrist+.308,color,alpha); order=.94; }
    else {p=spark(u,v,wrist+.308,color,alpha); order=.97;}
    if(id<.74) {
        float warmth=smoothstep(1.96,2.09,stroke)*(1.-smoothstep(2.2,3.35,stroke));
        float nearGas=exp(-2.6*abs(p.y-roof)) + .55*exp(-9.*abs(p.y-wrist-.31));
        color*=mix(vec3(1.),vec3(2.4,.89,.45),min(1.,warmth*nearGas));
    }
    if(id>=.16 && id<.235) {
        p.z-=.12;
        color*=id>.203?.65:1.26;
    }
    if(id>.52 && id<.74) color*=.83;
    if(id>=.235 && id<.301) color*=1.24;
    p.z+=station;
    order=.86*order+.04*cylinder.x;
    return orientation*p;
}
