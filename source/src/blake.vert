uniform highp usampler2D poses;
uniform vec3 clip;
uniform float stride, transparency;
attribute vec4 face;

vec3 vertexAt(int index) {
    int width=textureSize(poses,0).x;
    return vec3(texelFetch(poses,ivec2(index%width,index/width),0).xyz)*(4./65535.)-2.;
}
vec3 jointPoint(float v,int current,int next,float blend) {
    return mix(vertexAt(current+int(v)),vertexAt(next+int(v)),blend);
}

// Blake's two temples and brow in the baked walk. Build a local frame
// from the same interpolated vertices as the visor so it follows every tilt.
mat3 headFrame(int current,int next,float blend,out vec3 center) {
    vec3 left=jointPoint(8515.,current,next,blend);
    vec3 right=jointPoint(7236.,current,next,blend);
    vec3 brow=jointPoint(7186.,current,next,blend);
    center=.5*(left+right);
    vec3 x=normalize(right-left);
    vec3 y=normalize(cross(brow-center,x));
    return mat3(x,y,cross(x,y));
}

void crown(float u,float t,float light,out vec3 p,out vec3 color,out float radius) {
    float side=u<.5 ? -1. : 1.;
    float strand=fract(2.*u)*11.;
    float arc=sin(.5*TAU*t);
    float pulse=pow(max(0.,cos(TAU*(t-.5*stride))),14.);
    vec3 gold=vec3(1.,.67,.28), pink=vec3(1.,.13,.37), violet=vec3(.39,.14,1.);
    radius=.93+.32*pulse;
    if(strand<2.) {
        // Swept brow band and cutout.
        float a=t*TAU*.25;
        p=vec3(.086*sin(a),.006+t*.009+.019*arc,.094*cos(a));
        if(strand>1.) p.y+=.024*(1.-t);
        color=gold*(.72+.6*pulse);
    } else if(strand<6.) {
        // Open, tapered vanes sweeping back from each temple.
        float layer=floor((strand-2.)*.5);
        float edge=mod(floor(strand),2.);
        p.x=.081+(.051+.039*layer)*t+arc*(.038-.019*edge);
        p.y=.006+(.127-.065*layer)*t+arc*(.029*edge-.037);
        p.z=.016-(.082+.038*layer)*t-.018*arc;
        color=mix(gold,mix(pink,violet,layer),t)*(1.11+pulse);
        radius+=.42*smoothstep(.95,1.,t);
    } else if(strand<8.) {
        // Broken orbital filigree behind the head.
        float a=.075+2.065*t;
        float r=strand<7. ? .188 : .173;
        p=vec3(r*sin(a),.002+r*cos(a),-.085-.044*cos(a));
        color=strand<7. ? mix(mix(pink,gold,.46),gold,pulse)*(1.+pulse) : violet*(1.15+.86*pulse);
        if(strand>7. && fract(t*15.)>.62) color*=.06;
    } else if(strand<9.) {
        // Floating lozenge at the apex of the split orbit.
        float width=1.-abs(2.*t-1.);
        float facet=step(.73,fract(strand));
        p=vec3(.016*width*(1.-facet),.126+.065*t,-.041-.05*t+.016*facet*side*width);
        color=mix(mix(gold,pink,.54*width),violet,facet)*(1.+pulse);
        radius=.78;
    } else {
        // A pair of luminous streamers.
        float layer=floor(strand)-9.;
        float wave=TAU*stride-4.*t+side;
        p=vec3(.088+t*(.054+.024*layer+.023*sin(wave)),
               -.024-(.25+.048*layer)*t+.038*t*sin(wave+layer),
               -.012-(.35-.13*layer)*t*t);
        color=mix(pink,violet,t)*(.88+.91*pulse);
        radius+=.58*smoothstep(.96,1.,t);
    }
    p.x*=side;
    p+=.0025*vec3(light-.5,fract(strand)-.5,fract(light*37.)-.5);
}

void main() {
    float u=position.x, v=position.y, id=position.z;
    float light=fract(id*251.73), alpha=1., order, radius=1.;
    vec3 p,color;
    bool ground=id>=.92;
    bool loose=id<.065;
    float frame=fract(stride)*clip.y;
    int current=int(frame)*int(clip.x);
    int next=((int(frame)+1)%int(clip.y))*int(clip.x);
    vec3 pearl=vec3(1.,.72,.38), rose=vec3(1.,.13,.37), iris=vec3(.39,.14,1.);
    if(id<.024) {
        vec3 center;
        mat3 axes=headFrame(current,next,fract(frame),center);
        crown(u,v,light,p,color,radius);
        p=center+axes*p;
        order=clamp(.5-p.y*.55,0.,.24);
    } else if(!ground && id>=.55) {
        // Comet. The rest of each pose holds 33 knots per thread, waist to hem.
        float threads=(clip.x-clip.z)/33.;
        float thread=min(floor(u*threads),threads-1.);
        float t=id>.898 ? .99+.01*v : v;
        float row=min(31.,floor(t*32.));
        float knot=clip.z+thread*33.+row;
        p=mix(jointPoint(knot,current,next,fract(frame)),
              jointPoint(knot+1.,current,next,fract(frame)),t*32.-row);
        float a=TAU*(thread+.5)/threads;
        float fold=.5+.5*cos(12.*a+2.*t);
        float wave=fract(t-.5*stride+.094*sin(6.*a));
        float glint=pow(max(0.,cos(TAU*wave)),28.);
        bool trim=abs(thread+.5-threads*.5)<1. || mod(thread,12.)==0.;
        color=mix(rose,iris,smoothstep(.15,.83,t+.21*cos(3.*a)));
        color=mix(color,pearl,1.-smoothstep(.0,.32,t));
        color*=.28+.47*fold+.32*glint;
        if(trim) color=mix(rose,pearl,.4+.6*glint)*1.45;
        if(id>.898) color=mix(rose,pearl,fold)*(.45+.85*glint);
        if(id<.58) {
            // Light shed by the folds drifts up and trails behind.
            float age=fract(stride*.5+id*233.);
            p+=t*age*vec3(.25*sin(a),.31+.09*cos(a),-.4);
            color=pearl*sin(age*3.141593)*(.32+glint);
            radius=1.5;
        } else {
            radius=(trim ? 1.06 : .86)+.42*glint;
            // Scalloped line of beads above the hem.
            float lace=abs(t-.87-.071*cos(12.*a));
            float bead=1.-smoothstep(.0,.014,lace);
            color+=pearl*bead*(.61+1.3*glint);
            radius+=.52*bead;
        }
        order=.385+.61*t;
        loose=true;
    } else if(!ground) {
        vec3 a=jointPoint(face.x,current,next,fract(frame));
        vec3 b=jointPoint(face.y,current,next,fract(frame));
        vec3 c=jointPoint(face.z,current,next,fract(frame));
        p=mix(a,mix(b,c,anchor.y),sqrt(anchor.x));
        vec3 n=normalize(cross(b-a,c-a));
        vec3 normal=normalMatrix*n;
        float rim=1.-abs(normal.z);
        float key=max(0.,dot(normal,vec3(-.57,.79,.22)));
        int word=int(face.w), panel=word&7;
        float shade=.25+.68*key+.56*rim*rim;
        float ink=float((word>>3)&127)/127.;
        radius=.9;
        color=mix(vec3(.23,.27,1.),vec3(.17,.95,1.),smoothstep(-.8,.65,normal.x+.34*p.y))*shade;
        if(panel<3) {
            color=mix(vec3(.32,.23,.82),pearl,.44*rim*rim)*shade;
            color+=mix(rose,pearl,.6+.4*sin(11.*p.y-TAU*stride*.5))*ink*1.65*smoothstep(.12,.25,p.y);
            color*=1.24+.56*smoothstep(.0,.22,p.y);
            if(panel==2) color=pearl*1.35;
        }
        if(panel==3) color=mix(vec3(.72,.47,1.),pearl,key)*shade*.94;
        if(panel==4) color=pearl*2.;
        if(panel==5) color=vec3(.54,.24,.55)*shade;
        if(panel==6) color=vec3(.03,.16,.34)*shade;
        color*=mix(.04+.29*transparency,1.,smoothstep(-.1,.16,normal.z));
        if(loose) {
            float phase=TAU*u+time*1.3;
            p+=n*(.035+.17*v)+vec3(.048*cos(phase),.09*sin(phase),-.24*v);
            color=mix(iris,pearl,smoothstep(.72,.93,light))*(.22+.16*sin(phase));
            radius=1.+light*.36;
        }
        order=clamp(.5-p.y*.55,0.,1.);
    } else {
        // Match the runway speed to the backward travel of the planted toes.
        float z=fract(v-stride*(1.67/3.3));
        p=vec3((u-.5)*2.25,-.913,3.3*(z-.5));
        float edge=smoothstep(.0,.32,min(z,1.-z))*(1.-smoothstep(.23,1.08,abs(p.x)));
        alpha=edge*(.24+.52*light);
        color=mix(iris,rose,light)*.44;
        order=.94;
    }
    p*=2.02;
    p*=bodyScale;
    float pointSize=pointScale;
    float gain=bodyBrightness*exposure;
    const float distanceToCenter=7.;
    float arrival=1.;
    if(assembly<1.) {
        vec3 start=freeSwarm(time*.32+.75,id,smoothstep(.83,1.,id));
        p=orderedFlight(start,p,order,arrival);
    }
    vec4 view=modelViewMatrix*vec4(p,1.);
    view.z=mix(view.z,-7.+(view.z+7.)*7./(13.*bodyScale),arrival);
    float depth=clamp(distanceToCenter/-view.z,.45,1.8);
    gl_Position=projectionMatrix*view;
#ifdef DEPTH_PASS
    if(loose || ground || arrival<.97) gl_Position=vec4(2.,2.,2.,1.);
    else {
        float z=view.z-.036*(distanceToCenter/13.);
        gl_Position.z=(projectionMatrix*vec4(view.xy,z,1.)).z*view.z/z;
    }
    gl_PointSize=max(2.,pointSize*5.*depth);
    return;
#endif
    tint=color*gain*(.29+.51*light)*depth;
    halo=1.+2.75*glow;
    opacity=mix(1.,alpha,arrival);
#ifdef BEHIND_SURFACE
    opacity*=transparency;
#endif
    float size=max(1.,pointSize*(1.12+.92*light)*depth*mix(1.,radius,arrival));
    blendFreeLight(p,arrival,depth,size);
    gl_PointSize=halo*size;
}
