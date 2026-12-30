// Axial coordinates run from the intake on the left to the exhaust on the right.
vec3 axial(float x,float r,float a) { return vec3(x,r*polar(a)); }
float polish(float a) { return .39+.73*pow(abs(cos(a+.48)),6.)+.34*abs(sin(a)); }

vec3 blades(float x,float hub,float tip,float bladesCount,float spin,float chord,
            float u,float span,float w,vec3 metal,out vec3 color) {
    float blade=floor(u*bladesCount), across=fract(u*bladesCount);
    float pitch=TAU/bladesCount;
    float a=spin+pitch*(blade+.44*span*span+(across-.5)*(.74-.22*span));
    float r=mix(hub,tip,span);
    x+=chord*((across-.5)*(.37+.62*span)+.19*span*span+.06*w);
    float glint=pow(.5+.5*cos(a+2.7*span-1.6*across),6.);
    color=metal*(.22+.41*glint+.67*rim(across)+.59*rim(span));
    color+=frost*band(across-.075,.063)*(.38+glint);
    return axial(x,r,a);
}

vec3 intake(float part,float u,float v,float w,float fan,out vec3 color) {
    float a=TAU*u;
    if(part<.54) return blades(-3.76,.49,2.035,18.,fan,.21,u,v,w,frost,color);
    if(part<.65) {
        float d=sqrt(v);
        float spiral=band(sin(.5*(a-fan)-5.*d),.14);
        color=steel*(.24+.74*rim(v))+frost*spiral*2.86;
        return axial(-4.57+.92*v,.54*d,a);
    }
    if(part<.86) {
        // Rolled inlet lip with a dark line separating the two polished edges.
        float b=PI*v;
        color=mix(steel,frost,w)*polish(a)*(.72+1.12*rim(v)+.95*band(v-.42,.08));
        return axial(-4.-.24*sin(b),2.16+.103*cos(b),a);
    }
    float d=2.24-.24*v;
    float seam=band(fract(u*32.)-.5,.053);
    color=steel*(.14+.72*seam+1.72*rim(v))*polish(a);
    return axial(-4.+1.18*v,d,a);
}

vec3 compressor(float part,float u,float v,float w,float spin,out vec3 color) {
    float a=TAU*u;
    if(part<.57) {
        float stage=floor(5.*part/.57);
        float tip=1.47-.119*stage;
        return blades(-2.95+.49*stage,.41+.042*stage,tip,21.+stage*2.,
                      spin+stage*.38,.31,u,v,w,mix(azure,frost,.18+.093*stage),color);
    }
    if(part<.83) {
        float stage=floor((part-.57)*5./.26);
        float d=1.5-.119*stage;
        color=mix(azure,frost,w*w)*(.61+1.23*rim(v))*polish(a);
        return axial(-2.99+.49*stage+.122*v,d,a);
    }
    if(part<.91) {
        color=steel*(.26+.32*polish(a)+.72*band(sin(16.*v),.24));
        return axial(-3.61+3.03*v,.36+.26*v,a+spin);
    }
    // Fixed guide vanes between the moving rows.
    float station=floor((part-.91)*4./.09);
    return blades(-2.70+.49*station,.495,1.33-.117*station,14.,.2,.11,u,v,w,bronze*.85,color);
}

vec3 hotSection(float part,float u,float v,float w,float spin,float fan,out vec3 color) {
    float a=TAU*u;
    if(part<.27) {
        // Annular combustor liner, perforations and injector collars.
        float holes=band(fract(18.*u)-.5,.18)*band(fract(5.*v)-.5,.27);
        float r=.94+.146*sin(PI*v);
        color=mix(bronze,flame,v)*(.24+.78*rim(v)+1.52*holes)*polish(a);
        color+=bronze*.92*band(abs(v-.5)-.38,.034);
        return axial(-.70+1.49*v,r,a);
    }
    if(part<.60) {
        float stage=floor((part-.27)*3./.33);
        return blades(.91+stage*.42,.36,1.05+stage*.058,22.+stage*2.,
                      stage<1.?spin:fan,.27,u,v,w,mix(bronze,frost,.15*stage),color);
    }
    if(part<.76) {
        float stage=floor((part-.60)*3./.16);
        color=mix(bronze,frost,.86)*polish(a)*(.61+1.04*rim(v));
        return axial(.84+.42*stage+.13*v,1.08+stage*.058,a);
    }
    if(part<.93) {
        float seam=band(fract(24.*u)-.5,.115);
        float d=mix(1.235,.789,v)+.035*seam;
        color=mix(steel,bronze,v)*(.32+1.03*seam+1.25*rim(v))*polish(a);
        color+=frost*band(v-.88,.052);
        return axial(1.93+1.05*v,d,a);
    }
    color=bronze*(.41+.36*rim(v));
    return axial(1.87+1.36*v,.43*sqrt(1.-v),a);
}

// Bypass streamlines and the transparent nacelle leave the core visible.
vec3 casing(float part,float u,float v,float w,out vec3 color) {
    float a=TAU*u;
    if(part<.25) {
        return blades(-3.18,.54,1.99,10.,0.,.21,u,v,w,steel,color);
    }
    float r=2.005-.45*v-.11*sin(v*PI);
    if(part<.52) {
        float end=step(.479,part);
        float lane=floor(u*24.);
        color=steel*(.44+.56*end);
        return axial(-2.82+3.65*v,r+.02*w,TAU*(lane+.05*fract(24.*u))/24.);
    }
    if(part<.75) {
        color=steel*(.84+1.37*rim(v))*polish(a);
        return axial(.76+.135*v,1.55+.025*w,a);
    }
    color=steel*polish(a)*.21;
    return axial(-2.82+3.65*v,r,a);
}

vec3 airflow(float u,float v,float w,float travel,float thrust,out vec3 color,
             out float alpha,inout float radius) {
    // Each particle keeps its streamline through intake, compression and ignition.
    float age=fract(u+travel*(.96+.08*w));
    float x=-7.4+age*15.;
    float capture=smoothstep(-6.48,-3.8,x);
    float compression=smoothstep(-3.53,-.68,x);
    float lit=smoothstep(-.64,.01,x);
    float exitJet=smoothstep(2.62,3.12,x);
    float lane=floor(19.*v);
    float filament=(lane+.12*fract(v*19.))/19.;
    float a=TAU*mix(filament,v,capture)+.36*capture+2.8*compression+2.*smoothstep(.6,2.,x);
    float inlet=2.19+.78*sin(7.*lane)+.16*w;
    float d=mix(inlet,mix(.62,2.,w),capture);
    d=mix(d,.61+.29*w,compression);
    color=mix(azure,aqua,w);
    alpha=smoothstep(-7.4,-5.7,x)*(.46+.39*w);
    color*=1.33-.58*capture;
    if(w>.68) {
        // Cold air around the compressor rolls back around the exhaust.
        float outer=(w-.68)/.32;
        float bypass=1.24+.29*outer+.42*(1.-smoothstep(-2.9,-.6,x));
        d=mix(d,bypass,smoothstep(-3.8,-2.62,x));
        d-=.25*smoothstep(1.,3.55,x);
        color=mix(azure,steel,outer);
        alpha*=1.-smoothstep(.95,4.+outer,x);
    } else {
        float stream=w/.68;
        float swirl=sin(9.*a-4.*x+running*4.);
        d+=.09*swirl*lit;
        d=mix(d,.39+.51*stream,smoothstep(.72,1.7,x));
        d=mix(d,.16+.55*stream,smoothstep(1.89,2.99,x));
        color=mix(color,mix(flame,bronze,.54+.46*swirl),lit);
        color+=vec3(.54,.21,.03)*band(x-.18,.58);
        if(x>2.62) {
            float s=max(0.,x-2.95);
            float shock=.5+.5*cos(6.7*s-.4);
            float spread=.54+.075*s+.14*sin(5.*s)*exp(-s);
            d=mix(d,spread*sqrt(stream),exitJet);
            d+=s*(.047*swirl+.04*sin(a*3.+running*5.));
            float heat=(1.-stream)*.72+.35*shock-.19*s;
            vec3 fire=mix(flame,vec3(1.,.46,.06),smoothstep(-.22,.7,heat));
            fire=mix(fire,vec3(.72,.86,1.),smoothstep(.29,.83,heat));
            color=mix(color,fire*(1.5+1.67*shock),exitJet);
            float lengthJet=3.33+1.19*thrust-1.11*stream+.46*swirl;
            alpha*=1.-smoothstep(.66,lengthJet,s);
            radius+=exitJet*(.14+.7*(1.-stream));
        }
    }
    color*=mix(1.,.51,smoothstep(-3.92,-3.3,x)*(1.-smoothstep(1.81,2.77,x)));
    color*=.81+.47*pow(.5+.5*cos(TAU*(u*16.+v)),6.);
    return axial(x,d,a);
}

vec3 mechanism(float id,float u,float v,float w,out vec3 color,out float order,
               inout float alpha,inout float radius) {
    float thrust=jetThrust();
    float motor=jetMotor();
    float fan=motor*1.64, spin=motor*2.68;
    vec3 p;
    if(id<.264) p=intake(id/.264,u,v,w,fan,color);
    else if(id<.463) p=compressor((id-.264)/.199,u,v,w,spin,color);
    else if(id<.633) p=hotSection((id-.463)/.17,u,v,w,spin,fan,color);
    else if(id<.693) p=casing((id-.633)/.06,u,v,w,color);
    else p=airflow(u,v,w,.47*motor,thrust,color,alpha,radius);

    // The test beam picks out metal at the active cross-section, leaving
    // the intake streams and flame at their original brightness.
    if (id<.693 && assembly>.71) {
        vec2 scan=jetScan(motor);
        float beam=scan.y*band(p.x-scan.x,.15);
        color+=beam*mix(aqua,bronze,smoothstep(-.4,1.1,scan.x))*(.42+.59*w);
    }

    order=id<.693 ? clamp(.05+.9*(p.x+4.4)/8.4,0.,1.) : .86+.13*w;
    // Attenuate the core behind the fan disc, also when dragging the view.
    vec3 eye=vec3(normalMatrix[0].z,normalMatrix[1].z,normalMatrix[2].z);
    eye.xy=rotate(-.086-bank)*eye.xy;
    eye.xz=rotate(-jetYaw())*eye.xz;
    if(eye.x<-.04) {
        vec2 through=p.yz+eye.yz*((-3.76-p.x)/eye.x);
        if(p.x>-3.50) alpha*=.075+.925*smoothstep(1.87,2.13,length(through));
        if(p.x>-3.9) alpha*=.06+.94*smoothstep(.45,.58,length(through));
    }
    return jetPose(p);
}
