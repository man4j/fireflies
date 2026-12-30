uniform float bank;

// A slow colour wave runs through both strands, with a second, narrower
// highlight moving through the pairs in the opposite direction.
vec3 opal(float h) {
    vec3 cyan=vec3(.024,.89,1.), indigo=vec3(.19,.16,1.);
    vec3 rose=vec3(1.,.075,.51), honey=vec3(1.,.61,.21);
    h=fract(h);
    vec3 c=mix(cyan,indigo,smoothstep(.04,.31,h));
    c=mix(c,rose,smoothstep(.31,.55,h));
    c=mix(c,honey,smoothstep(.57,.74,h));
    return mix(c,cyan,smoothstep(.74,.97,h));
}

vec3 mechanism(float id,float u,float v,float w,out vec3 color,out float order,
               inout float alpha,inout float radius) {
    float side=step(.5,id);
    float part=fract(2.*id);
    const float steps=25.;
    float t=fract(u+37.13*w);
    float slot=floor(t*(steps+1.));
    bool bridge=part>=.46 && part<.72;
    bool node=part>=.72 && part<.80;
    bool drift=part>=.80;
    if(bridge || node) t=slot/steps;
    if(drift) t+=.046*sin(TAU*t*.5)*sin(running*.8+TAU*v);
    order=.02+.93*t+(bridge ? .05 : 0.);

    // Transport the local cross-section along a gently bending centreline.
    float s=t-.5;
    float bend=TAU*s-.36*running, sway=4.3*s+.41*running;
    vec3 center=vec3(11.45*s,.36*sin(bend),.61*cos(sway));
    vec3 tangent=normalize(vec3(11.45,.36*TAU*cos(bend),-2.623*sin(sway)));
    vec3 y=normalize(vec3(-tangent.y,tangent.x,0.));
    vec3 z=cross(tangent,y);
    float phase=TAU*(steps/10.5)*s+.45*running+.14*sin(.74*running)+side*PI;
    vec2 cs=polar(phase);
    vec3 radial=y*cs.x+z*cs.y, across=z*cs.x-y*cs.y;
    vec3 normal=normalize(tangent*1.58-across);
    float r=1.19+.03*sin(14.*t-.78*running);
    float hue=.96*t-.051*running+.42*side+.032*sin(phase);
    float pulse=pow(.5+.5*cos(TAU*(1.34*t+.136*running)),22.);
    vec3 p=center+r*radial;
    if(bridge) {
        // Each coloured half of a rung meets its partner at a small pearl.
        float along=.032+.95*v;
        vec2 crossSection=polar(TAU*w);
        float thick=.026+.025*band(v-.48,.45);
        p=center+r*along*radial+thick*(crossSection.x*tangent+crossSection.y*across);
        float bead=band(v-.065,.062);
        color=opal(hue+.07*sin(2.4*slot));
        color=mix(color,vec3(.98,.94,1.),.24+.56*bead);
        alpha=.72+.22*bead;
        radius=.93+.22*bead;
    } else if(node) {
        vec2 circle=polar(TAU*w)*sqrt(max(0.,4.*v*(1.-v)));
        bool end=slot==0. || slot==steps;
        p+=(end ? .18 : .14)*(radial*(2.*v-1.)+tangent*circle.x+across*circle.y);
        color=mix(opal(hue),vec3(1.),end ? .41 : .21);
        alpha=end ? 1. : .78;
        radius=end ? 1.36 : 1.;
    } else {
        // Several fine fibres wind around each backbone. Loose motes follow
        // the same moving frame, keeping the space between the turns open.
        float a=TAU*v;
        float d=.115*sqrt(w);
        if(part>=.984) {
            // A diffuse aura from a few wide, low-intensity particles.
            radius=5.+4.*v;
            alpha=.085*glow;
        } else if(drift) {
            a+=running*(.37+.52*w);
            d=.18+1.18*w*w;
            alpha=.42+.39*(1.-w);
            float glint=.5+.5*cos(running*1.72+53.*w);
            radius=.95+2.18*glint*pow(fract(w*87.),8.);
        } else if(part<.24) {
            a=TAU*(floor(v*5.)/5.+3.6*t)-.61*running+.29*(w-.5);
            d=.124+.014*sin(47.*v);
            radius=1.08;
        }
        vec2 spiral=polar(a);
        p+=d*(radial*spiral.x+normal*spiral.y);
        color=opal(hue+.075*spiral.x);
        alpha*=.80+.24*spiral.y;
    }
    p.xy=rotate(bank)*p.xy;
    center.xy=rotate(bank)*center.xy;
    float front=(normalMatrix*(p-center)).z;
    color*=.32+.66*smoothstep(-1.3,1.3,front);
    color+=pulse*(.41*color+vec3(.105,.095,.135));
    radius*=1.+.15*pulse;
    // At low counts spread the light across a larger point to retain its hue.
    if(exposure>1.) {
        radius*=sqrt(exposure);
        color/=exposure;
    }
    return p;
}
