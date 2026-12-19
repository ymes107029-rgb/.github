shader_type canvas_item;
// 樹木隨風擺動（頂部擺動較大）。頂點 y 越負代表越高。
uniform float strength = 1.0;
uniform float speed = 1.3;
void vertex() {
	float h = clamp(-VERTEX.y / 48.0, 0.0, 1.0);
	VERTEX.x += sin(TIME * speed + MODEL_MATRIX[3].x * 0.031 + MODEL_MATRIX[3].y * 0.017) * strength * h;
}
