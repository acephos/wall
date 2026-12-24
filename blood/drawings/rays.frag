// The five curtains along each ray: how low each hangs, how bright it is and how soon it fades; the last number is what they spread into the air.
out vec4 fragColor;
void main() {
    vec3 s[5]; float air;
    curtains(rays.x + rays.y * gl_FragCoord.x / RAYS, s, air);
    int row = int(gl_FragCoord.y);
    fragColor = row == 0 ? vec4(s[0], s[3].x) : row == 1 ? vec4(s[1], s[3].y) : row == 2 ? vec4(s[2], s[3].z) : vec4(s[4], air);
}
