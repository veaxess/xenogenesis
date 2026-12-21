shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, filter_nearest;
uniform vec2 origin;
uniform vec2 view_size;
uniform vec2 aim;
uniform float power;
uniform vec2 bank;
uniform float solar_height;
uniform float daylight;
uniform float reach;
uniform float cutoff;
uniform sampler2D walls : filter_nearest, repeat_disable;
uniform float tile_size;

float hash(vec2 p) {
    vec3 q = fract(p.xyx * vec3(.1031,.1030,.0973));
    q += dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f*f*(3.0-2.0*f);
    return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);
}
// Traverse tile boundaries up to the first wall, leaving a lit rim on its face.
float visibility(vec2 ray, float distance_px) {
    vec2 start = origin/tile_size;
    vec2 cell = floor(start);
    vec2 delta = tile_size/max(abs(ray), vec2(.00001));
    vec2 side = (step(vec2(0.),ray)-sign(ray)*fract(start))*delta;
    for (int i=0; i<16; i++) {
        float t = min(side.x,side.y);
        if (t >= 1.) break;
        vec2 axis = step(side, side.yx);
        cell += axis*sign(ray);
        if (texelFetch(walls,ivec2(cell),0).r > .5) {
            if (any(notEqual(cell, floor(start+ray/tile_size)))) return 0.;
            return 1.-smoothstep(6.,22.,(1.-t)*distance_px);
        }
        side += axis*delta;
    }
    return 1.;
}
void fragment() {
    vec2 v = (UV-.5)*view_size;
    vec2 p = origin+v;
    float d = length(v);
    float facing = dot(v,aim)/max(d,.001);
    float nearby = 1.-smoothstep(56.,138.,d);
    float beam = power*smoothstep(cutoff-.032,cutoff+.032,facing)*(1.-smoothstep(reach*.75,reach,d));
    float sight = max(nearby,beam);
    if (sight > 0.) sight *= visibility(v,d);
    float grit = hash(floor(p)+floor(TIME*14.))-.5;
    float grime = noise(p*.024)*.16+noise(p*.13)*.12;
    vec3 base = texture(scene,SCREEN_UV).rgb * (.78+grime);
    vec3 dusk = vec3(1.18,.65,.46);
    vec3 sun = mix(dusk,vec3(1.26,1.18,1.08),smoothstep(.0,.58,solar_height));
    vec3 night = base*(vec3(.20,.25,.34)+exp(-d*.015)*.78)*sight;
    float work_light = 1.-smoothstep(18.,116.,length(p-bank));
    if (work_light > 0.) {
        night += (base+.12)*vec3(.42,.97,.85)*work_light*visibility(v,d);
    }
    vec3 col = mix(night,base*sun,daylight);
    col += vec3(1.,.94,.78)*beam*sight*(base*1.26+.115)*(1.-.84*daylight);
    float edge = smoothstep(.32,.76,length(UV-.5));
    col *= 1.-edge*mix(.64,.24,daylight);
    COLOR = vec4(col+grit*.033*max(daylight,sight),1.);
}
