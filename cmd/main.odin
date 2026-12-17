#+feature dynamic-literals
package main

import ast "../src/ast/"
import lexer "../src/lexer/"
import "core:fmt"
import "core:math"
import "core:strings"
import rl "vendor:raylib"


eval :: proc(expr: ^ast.Expr, ident_value: map[string]f64) -> f64 {
	switch e in expr {
	case ast.BinOp:
		lhs, rhs := eval(e.lhs, ident_value), eval(e.rhs, ident_value)
		switch e.op {
		case .Add:
			return lhs + rhs
		case .Sub:
			return lhs - rhs
		case .Mul:
			return lhs * rhs
		case .Div:
			if rhs == 0 {
				return math.nan_f64()
			}
			return lhs / rhs
		case .Pow:
			return math.pow_f64(lhs, rhs)
		}
	case ast.UnLOp:
		switch e.op {
		case .Minus:
			return -eval(e.expr, ident_value)
		}
	case ast.Term:
		switch t in e {
		case string:
			return ident_value[t]
		case f64:
			return t
		}
	case ast.FnDecl, ast.VarDecl:
		return 0
	}
	return 0
}

DEFAULT_WIDTH :: 800
DEFAULT_HEIGHT :: 800

BG_COLOR :: rl.Color{0x17, 0x16, 0x16, 0x00}
FG_COLOR :: rl.Color{0xa3, 0xa3, 0xa3, 0xff}
SF_COLOR :: rl.Color{0x38, 0x38, 0x38, 0xff}
THICK_COLOR :: rl.Color{0x5c, 0x5c, 0x5c, 0xff}

App :: struct {
	width:                        i32,
	height:                       i32,
	line_thickness:               f32,
	grid_factor:                  f32,
	num_of_greatest_grid_squares: f32,
	camera:                       rl.Camera2D,
}

LINE_THICKNESS_NUMERATOR :: 3
MAX_PIXELS_DISTANCE_BETWEEN_GREATEST_GRID_SQUARES :: 300
MIN_PIXELS_DISTANCE_BETWEEN_GREATEST_GRID_SQUARES :: 168

app_init :: proc(app: ^App) {
	app.width = rl.GetScreenWidth()
	app.height = rl.GetScreenHeight()
	app.num_of_greatest_grid_squares = compute_num_of_greatest_grid_squares(f32(app.width))
	camera := rl.Camera2D {
		target   = {0, 0},
		offset   = {f32(app.width / 2), f32(app.height / 2)},
		rotation = 0,
		zoom     = 100,
	}
	app.camera = camera
	app.line_thickness = max(LINE_THICKNESS_NUMERATOR / app.camera.zoom, 0.005)
	compute_grid_factor(app)
}

compute_num_of_greatest_grid_squares :: proc(w: f32) -> f32 {
	return w / 125
}

compute_grid_factor :: proc(app: ^App) {
	bottom_left, top_right := get_worlds_current_edge_points(app^)
	app.grid_factor = (top_right.x - bottom_left.x) / app.num_of_greatest_grid_squares
}

compute_distance_between_two_closest_greatest_grid_squares :: proc(app: App) -> f32 {
	distance :=
		rl.GetWorldToScreen2D({0, 0}, app.camera).x -
		rl.GetWorldToScreen2D({app.grid_factor, 0}, app.camera).x
	return distance
}

app_prepare :: proc(app: ^App) {
	handle_input(app)
	if d := compute_distance_between_two_closest_greatest_grid_squares(app^);
	   d > MAX_PIXELS_DISTANCE_BETWEEN_GREATEST_GRID_SQUARES ||
	   d < MIN_PIXELS_DISTANCE_BETWEEN_GREATEST_GRID_SQUARES {
		app.num_of_greatest_grid_squares = compute_num_of_greatest_grid_squares(f32(app.width))
		compute_grid_factor(app)
	}
	rw, rh := rl.GetScreenWidth(), rl.GetScreenHeight()
	app.width = rw
	app.height = rh
	app.camera.offset = {f32(app.width / 2), f32(app.height / 2)}
	app.line_thickness = LINE_THICKNESS_NUMERATOR / app.camera.zoom
}

draw_axis :: proc(app: App) {
	tl, br := get_worlds_current_edge_points(app)
	rl.DrawLineEx({0, tl.y}, {0, br.y}, app.line_thickness, FG_COLOR)
	rl.DrawLineEx({tl.x, 0}, {br.x, 0}, app.line_thickness, FG_COLOR)
}

// returns bottom left and top right points
get_worlds_current_edge_points :: proc(app: App) -> (rl.Vector2, rl.Vector2) {
	return rl.GetScreenToWorld2D(
		{0, 0},
		app.camera,
	), rl.GetScreenToWorld2D({f32(app.width), f32(app.height)}, app.camera)
}

draw_grid :: proc(app: App) {
	tl, br := get_worlds_current_edge_points(app)
	starting_point: rl.Vector2
	starting_point.x = math.floor(tl.x / app.grid_factor) * app.grid_factor
	starting_point.y = math.floor(tl.y / app.grid_factor) * app.grid_factor
	place_number :: proc(app: App, point: rl.Vector2, value: f64, color: rl.Color) {
		text := fmt.aprintf("%.6g", value)
		defer delete(text)
		cstr_text := strings.clone_to_cstring(text)
		defer delete(cstr_text)
		text_size := rl.MeasureTextEx(
			rl.GetFontDefault(),
			cstr_text,
			10 / app.camera.zoom,
			1 / app.camera.zoom,
		)
		rl.DrawTextEx(
			rl.GetFontDefault(),
			cstr_text,
			{point.x - text_size.x / 2, point.y - text_size.y / 2},
			20 / app.camera.zoom,
			1 / app.camera.zoom,
			color,
		)
	}
	for x, i := f64(starting_point.x), 0;
	    x <= f64(br.x);
	    x, i = f64(starting_point.x) + f64(i) * f64(app.grid_factor), i + 1 {
		rl.DrawLineEx({f32(x), tl.y}, {f32(x), br.y}, app.line_thickness, THICK_COLOR)
	}
	for y, i := f64(starting_point.y), 0;
	    y <= f64(br.y);
	    y, i = f64(starting_point.y) + f64(i) * f64(app.grid_factor), i + 1 {
		rl.DrawLineEx({tl.x, f32(y)}, {br.x, f32(y)}, app.line_thickness, THICK_COLOR)
	}
	for x, i := f64(starting_point.x), 0;
	    x <= f64(br.x);
	    x, i = f64(starting_point.x) + f64(i) * f64(app.grid_factor), i + 1 {
		place_number(app, {f32(x), 0}, x, rl.RAYWHITE)
	}
	for y, i := f64(starting_point.y), 0;
	    y <= f64(br.y);
	    y, i = f64(starting_point.y) + f64(i) * f64(app.grid_factor), i + 1 {
		place_number(app, {0, f32(y)}, y, rl.RAYWHITE)
	}
}

app_draw :: proc(app: App, expr: ^ast.Expr) {
	rl.BeginDrawing()
	{
		rl.ClearBackground(BG_COLOR)
		rl.BeginMode2D(app.camera)
		draw_grid(app)
		draw_axis(app)
		if expr != nil {
			draw_graph(app, expr, rl.DARKGREEN)
		}
		rl.EndMode2D()
	}
	render_fps_counter()
	rl.EndDrawing()
}


draw_graph :: proc(app: App, expr: ^ast.Expr, color: rl.Color) {
	step := 1 / f64(app.camera.zoom)
	iv := make(map[string]f64)
	bl, tr := get_worlds_current_edge_points(app)
	x0, x1 := f64(bl.x), f64(bl.x) + step
	i := 0
	for ; x1 <= f64(tr.x); x0, x1 = x1, f64(bl.x) + f64(i) * f64(step) {
		iv["x"] = x0
		y0 := -eval(expr, iv)
		iv["x"] = x1
		y1 := -eval(expr, iv)
		rl.DrawLineEx({f32(x0), f32(y0)}, {f32(x1), f32(y1)}, app.line_thickness, color)
		i += 1
	}
}

handle_zoom :: proc(app: ^App) {
	mouse_position := rl.GetMousePosition()
	mouse_wheel_move := rl.GetMouseWheelMove()
	zoom_speed: f32 = 8
	if mouse_wheel_move != 0 {
		if rl.IsKeyDown(.LEFT_CONTROL) {
			zoom_speed *= 3
		}
		if app.camera.zoom <= 1 || app.camera.zoom + mouse_wheel_move * zoom_speed <= 1 {
			if mouse_wheel_move > 0 {
				app.camera.zoom *= zoom_speed
			} else {
				app.camera.zoom /= zoom_speed
				app.camera.zoom = max(app.camera.zoom, 1e-10)
			}
		} else {
			app.camera.zoom += mouse_wheel_move * zoom_speed
		}
		direction_vector := mouse_position - app.camera.offset
		unit_vector := direction_vector / rl.Vector2Length(direction_vector)
		delta_vector := (unit_vector * zoom_speed) / app.camera.zoom
		if mouse_wheel_move > 0 {
			app.camera.target += delta_vector
		} else {
			app.camera.target.x += delta_vector.x
			app.camera.target.y -= delta_vector.y
		}
	}
}

handle_input :: proc(app: ^App) {
	handle_zoom(app)
	mouse_delta := rl.GetMouseDelta()
	if rl.IsMouseButtonDown(rl.MouseButton.LEFT) {
		delta := mouse_delta / -app.camera.zoom
		app.camera.target += delta
		rl.SetMouseCursor(rl.MouseCursor.POINTING_HAND)
	} else {
		rl.SetMouseCursor(rl.MouseCursor.DEFAULT)
	}
	if rl.IsKeyPressed(.R) {
		app.camera.target = {0, 0}
	}
}

render_fps_counter :: proc() {
	tmp := fmt.aprintf("%d", rl.GetFPS())
	s := strings.clone_to_cstring(tmp)
	defer delete(tmp)
	defer delete(s)
	fs: f32 = 40
	ts := rl.MeasureTextEx(rl.GetFontDefault(), s, fs, 1)
	rl.DrawTextEx(rl.GetFontDefault(), s, {f32(rl.GetScreenWidth()) - ts.x, 0}, fs, 1, rl.GREEN)
}

STEP :: 2

main :: proc() {
	rl.SetConfigFlags({.WINDOW_RESIZABLE, .VSYNC_HINT, .WINDOW_UNFOCUSED, .MSAA_4X_HINT})
	rl.InitWindow(DEFAULT_WIDTH, DEFAULT_HEIGHT, "graphs")
	rl.SetTargetFPS(120)
	app := App{}
	app_init(&app)
	expr_string := "-2*x^2 + 3+2x"
	tokens := lexer.parse(expr_string)
	expr := ast.build(tokens[:])
	for !rl.WindowShouldClose() {
		app_prepare(&app)
		app_draw(app, expr)
	}
}

num_to_rl_color :: proc(n: u32) -> rl.Color {
	return transmute(rl.Color)n
}
