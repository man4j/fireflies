// A loose volume in the same rotating frame as the subject.
uniform int moteMode;
uniform float time, assembly, scale, glow;
uniform bool jellyfish, manta, school;
uniform float wideScale;
varying vec3 tint;
varying float halo, opacity;

const float tau = 6.2831853;
float edgeFade(float u) {
    return smoothstep(0.,.14,min(u,1.-u));
}

// Travel relative to the tracking camera. Use distance, not speed * time,
// so a change of pace never jumps the whole water column.
vec3 swimDistance(float t) {
    if (jellyfish) {
        float phase=strokeClock(t);
        float travel=1.36*phase+.41*surge(phase);
        // Keep the side-to-side turn across the mean heading during the glide.
        float bend=-.14*cos(.48*t)-.036*cos(1.07*t);
        return vec3(.85,.45,-.27)*travel
             + vec3(-.46*bend,.89*bend,-.14*cos(.57*t));
    }
    if (manta) {
        float swim=.48*t;
        float beat=mantaBeat(swim);
        float travel=1.58*swim-.19*cos(beat);
        return vec3(.40,.59,.70)*travel
             + vec3(.17*sin(.54*swim),.16*sin(beat-1.65),-.09*cos(.69*swim));
    }
    float run=dolphinSpeed*t+.79*sin(dolphinPace(t));
    return .9*min(1.,wideScale)*vec3(run,.09*sin(.91*t),0.);
}

// Four taps along one trajectory give hot embers a short, tapered tail.
vec3 sparkSeed(float n) {
    vec3 p=fract(n*vec3(.1031,.1030,.0973));
    p+=dot(p,p.yzx+33.33);
    return fract((p.xxy+p.yzz)*p.zyx);
}

void main() {
    vec2 span=14./vec2(projectionMatrix[0][0],projectionMatrix[1][1]);
    float width=max(span.x,span.y*.78);
    vec3 p;
    float size;
    if(moteMode==1) {
        float phase=tau*position.x;
        float z=position.z;
        float fade;
        if (school) {
            // The shoal turns in place while the surrounding plankton settles.
            float fall=fract(position.y-time*(.007+.012*z));
            p=vec3((position.x-.5)*span.x*1.52,(fall-.5)*span.y*1.48,(z-.54)*width);
            p.x+=.28*sin(.38*time+1.4*p.y+phase)+.12*sin(.71*time+5.*p.z);
            p.y+=.14*cos(.48*time+phase*3.+p.z);
            p.z+=.28*sin(.33*time+phase);
            fade=edgeFade(fall);
        } else {
            float drift=.78+.22*fract(51.34*z);
            vec3 extent=vec3(span.x*1.52,span.y*1.48,width);
            vec3 cell=fract(position-drift*swimDistance(time)/extent);
            p=(cell-vec3(.5,.5,.54))*extent;
            p+=vec3(.10*sin(.38*time+phase),.08*cos(.48*time+phase*3.),.14*sin(.33*time+phase));
            fade=edgeFade(cell.x)*edgeFade(cell.y)*edgeFade(cell.z);
        }
        float glint=fract(z*283.7);
        float pulse=.68+.32*sin(time*(.52+.71*z)+position.y*72.);
        tint=mix(vec3(.11,.47,.94),vec3(.48,1.,.89),glint);
        tint=mix(tint,vec3(.48,.33,1.),.62*smoothstep(.4,.96,position.y));
        opacity=fade*pulse*(.28+.58*glint);
        size=.91+1.41*glint+1.63*pow(glint,18.);
    } else {
        vec3 seed=sparkSeed(float(gl_VertexID/4)+1.);
        float trail=float(gl_VertexID%4)/3.;
        float t=time-(moteMode==2 ? .015 : .024)*trail;
        float phase=tau*seed.x;
        float heat=fract(seed.y*184.61);
        float lift=fract(seed.z+t*(.11+.13*heat));
        float hot;
        if(moteMode==2) {
            // Venom strides along +Z. Wind carries sparks past his shoulders.
            p=vec3((seed.x-.5)*width*1.38,(seed.y-.5)*span.y*1.35,(.5-lift)*width*1.55);
            p.x+=.35*sin(phase+2.7*t)+.18*sin(1.7*p.z-t);
            p.y+=.22*cos(phase+2.*t)+.39*lift;
            hot=.9-.62*lift;
        } else {
            // A bed of embers below the wyvern feeds a rising, cooling plume.
            float height=lift*(.54+.46*lift);
            p=vec3((seed.x-.5)*width*1.53,(height-.5)*span.y*1.37,(seed.y-.5)*width*1.34);
            p.x+=.39*sin(phase+lift*6.+1.4*t)+.24*sin(2.*t+p.z);
            p.z+=.28*cos(phase+lift*8.-1.15*t);
            hot=1.-height;
        }
        float flicker=.65+.35*sin(t*(4.+4.*heat)+phase);
        tint=mix(vec3(1.72,.085,.011),vec3(2.15,1.08,.24),hot*(.42+.58*heat));
        opacity=edgeFade(lift)*(.22+.78*heat)*flicker*(.52+.78*hot)*(1.-.91*trail);
        size=(1.15+1.96*heat)*(1.-.46*trail);
    }
    vec4 view=modelViewMatrix*vec4(p,1.);
    view.z=-7.+(view.z+7.)*(moteMode==1 ? .57 : .46)*min(1.,9./width);
    gl_Position=projectionMatrix*view;
    float depth=clamp(7./max(.1,-view.z),.52,2.);
    opacity*=smoothstep(.15,.83,assembly)*min(1.,depth);
    halo=1.+3.5*glow;
    gl_PointSize=halo*max(1.,size*scale*depth);
}
