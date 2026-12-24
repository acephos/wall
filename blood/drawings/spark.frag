in vec3 v_spark;
out vec4 fragColor;
void main() { fragColor = vec4(vec3(1.0, 0.93, 0.78) * exp(-dot(v_spark.xy, v_spark.xy) * 0.12) * v_spark.z, 0.0) * qt_Opacity; }
