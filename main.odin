package main

import "core:fmt"
import "core:math"
import "core:strings"
import rl "vendor:raylib"

// Custom f64 vector
Vector2_f64 :: struct { x, y: f64}

Ship :: struct {
	position: Vector2_f64,
	velocity: Vector2_f64,
	rotation: f32,
}

Planet :: struct {
	position: Vector2_f64,
	mass:     f64,
	radius:   f64,
}

SIM_STEPS     :: 5000  // How many steps into the future to predict
SIM_TIMESTEP  :: 2.0   // How large each simulation step is

Vector2_f64Length :: proc(v: Vector2_f64) -> f64 { // Manual Vector2Length for f64
	return math.sqrt(v.x*v.x + v.y*v.y);
}

// p1_init := rl.Vector2{0, -20}
// 			p2_init := rl.Vector2{-15, 15}
// 			p3_init := rl.Vector2{15, 15}
// 			p1_rotated := rl.Vector2 {
// 				p1_init.x * math.cos(rotationRadian) - p1_init.y * math.sin(rotationRadian),
// 				p1_init.x * math.sin(rotationRadian) + p1_init.y * math.cos(rotationRadian),
// 			}
// 			p2_rotated := rl.Vector2 {
// 				p2_init.x * math.cos(rotationRadian) - p2_init.y * math.sin(rotationRadian),
// 				p2_init.x * math.sin(rotationRadian) + p2_init.y * math.cos(rotationRadian),
// 			}
// 			p3_rotated := rl.Vector2 {
// 				p3_init.x * math.cos(rotationRadian) - p3_init.y * math.sin(rotationRadian),
// 				p3_init.x * math.sin(rotationRadian) + p3_init.y * math.cos(rotationRadian),
// 			}
// 			p1_final := rl.Vector2{p1_rotated.x + player.position.x, p1_rotated.y + player.position.y}
// 			p2_final := rl.Vector2{p2_rotated.x + player.position.x, p2_rotated.y + player.position.y}
// 			p3_final := rl.Vector2{p3_rotated.x + player.position.x, p3_rotated.y + player.position.y}

main :: proc() {
	screenWidth :: 800
	screenHeight :: 600
	
	// Create the game window
	rl.InitWindow(screenWidth, screenHeight, "Odyssey Space Saga")
	defer rl.CloseWindow() // This runs at the end to clean up the window
	// Set game frame rate to run at 60 fps
	rl.SetTargetFPS(60)
	
	playerInitPos := Vector2_f64{-2_000_000, 0} // 1000 km away
	playerInitVelo := Vector2_f64{0, 250} // Orbital Velocity in m/s
	
	// Create Ship instance
	player := Ship {
		position = playerInitPos,
		velocity = playerInitVelo,
		rotation = 90.0,
	}
	
	// Create planet instance
	planet := Planet { // A planet similar to size of a moon
		position = {0, 0},
		mass     = 1.29e22,
		radius   = 10000,
	}
	
	G: f64 = 6.674e-11 // The gravitational constant
	SAFE_LANDING_SPEED: f64 = 5.0 // max speed for a safe landing (m/s)
	ATMOSPHERE_HEIGHT: f64 = 80_000 // from the surface of the planet
	THRUSTER_STRENGTH: f64 = 20.0
	
	landed := false // track landing state

	// Camera instance
	camera := rl.Camera2D {
		target   = {f32(player.position.x), f32(player.position.y)}, // Make the camera follow the player
		offset   = {screenWidth / 2, screenHeight / 2}, // Place the player in the centre of the screen
		rotation = 0.0,
		zoom     = 0.0005, // Start very zoomed out
	}

	// Game loop
	for !rl.WindowShouldClose() {
		// Trajectory Prediction:
		// Create an array to store the points of our future path
		// path: [SIM_STEPS]Vector2_f64
		planetDist: f64

		if !landed {
			// Updation logic
			// Get vector from player to planet
			playerToPlanet := Vector2_f64 {
				planet.position.x - player.position.x,
				planet.position.y - player.position.y,
			}
			// Dist between planet and the spaceship
			planetDist = Vector2_f64Length(playerToPlanet)
			// To avoid div by zero
			if planetDist < 1.0 {
				planetDist = 1.0
			}

			// Check for collision in planet and player
			if planetDist < planet.radius {
				// // Deflect player in the opposite direction after collision
				// player.velocity = -player.velocity
				speed := Vector2_f64Length(player.velocity) // Speed at impact
				if speed <= SAFE_LANDING_SPEED {
					// Landing successful
					landed = true;
				}
				else {
					// Crashed and reset to initial state
					player.position = playerInitPos
					player.velocity = playerInitVelo
					player.rotation = 90.0
				}
			}
		// Gravity
			// Force calculation (using newton's laws): F = G * m1 * m2 / d^2
			// (Assuming ship to be of unit mass)
			force := G * planet.mass / (planetDist * planetDist)
			// Find the direction to the planet
			direction := Vector2_f64{playerToPlanet.x / planetDist, playerToPlanet.y / planetDist}
			// Apply this force to the velocity of the ship
			player.velocity.x += direction.x * force
			player.velocity.y += direction.y * force
		
		// Atmospheric Drag
			altitude := planetDist - planet.radius;
			if altitude < ATMOSPHERE_HEIGHT {
				speed := Vector2_f64Length(player.velocity)
				dragMagnitude := speed * speed * 0.0000002; // Drag constant

				if speed > 0 {
					dragForce_x := (-player.velocity.x / speed) * dragMagnitude
					dragForce_y := (-player.velocity.y / speed) * dragMagnitude
					// Apply drag to slow the ship down 
					player.velocity.x += dragForce_x
					player.velocity.y += dragForce_y
				}
			}

		// Player input
			// Based on player input
			if rl.IsKeyDown(rl.KeyboardKey.RIGHT) {
				player.rotation += 2.0 // Rotate to right
			}
			if rl.IsKeyDown(rl.KeyboardKey.LEFT) {
				player.rotation -= 2.0 // Rotate leftwards
			}
			if rl.IsKeyDown(rl.KeyboardKey.UP) {
				rotationRadian := player.rotation * rl.DEG2RAD
				// Acceleration based on rotation
				acceleration := Vector2_f64{
					math.sin(f64(rotationRadian)) * THRUSTER_STRENGTH,
					-math.cos(f64(rotationRadian)) * THRUSTER_STRENGTH,
				}
				// Add acceleration to velocity
				player.velocity.x += acceleration.x
				player.velocity.y += acceleration.y
			}

			// Update position based on velocity
			player.position.x += player.velocity.x
			player.position.y += player.velocity.y
			
		
			// Create the "ghost ship" with the player's current state
			ghost_pos := player.position
			ghost_vel := player.velocity
		
			// Run the prediction loop
			// for i in 0..<SIM_STEPS {
			// 	ghostToPlanet := Vector2_f64{planet.position.x - ghost_pos.x, planet.position.y - ghost_pos.y}
			// 	distGhost := Vector2_f64Length(ghostToPlanet)
			// 	if distGhost < 1.0 { distGhost = 1.0 }
			// 	forceGhost := G * planet.mass / (distGhost * distGhost)
			// 	direction := Vector2_f64{ghostToPlanet.x / distGhost, ghostToPlanet.y / distGhost}
			// 	ghost_vel.x += direction.x * forceGhost * SIM_TIMESTEP
			// 	ghost_vel.y += direction.y * forceGhost * SIM_TIMESTEP
			// 	ghost_pos.x += ghost_vel.x * SIM_TIMESTEP
			// 	ghost_pos.y += ghost_vel.y * SIM_TIMESTEP
			// 	path[i] = ghost_pos
			// }

			// Deceleration
			// player.velocity.x *= 0.99
			// player.velocity.y *= 0.99

			// // Screen Wrapping
			// if player.position.x > screenWidth {player.position.x = 0}
			// if player.position.x < 0 {player.position.x = screenWidth}
			// if player.position.y > screenHeight {player.position.y = 0}
			// if player.position.y < 0 {player.position.y = screenHeight}

		// Camera
			camera.target = {f32(player.position.x), f32(player.position.y)}
			camera.zoom += rl.GetMouseWheelMove() * camera.zoom * 0.1 // Zoom relative to current zoom level
			if camera.zoom < 0.00001 {camera.zoom = 0.00001}
		}
		path: [SIM_STEPS]Vector2_f64
		// Standard gravitational parameter (mu) - makes equations cleaner
		mu := G * planet.mass;

		// 1. Get state vectors relative to the planet
		r_vec := player.position; // Since planet is at {0,0}
		v_vec := player.velocity;

		r := math.sqrt(r_vec.x*r_vec.x + r_vec.y*r_vec.y);
		v_sq := v_vec.x*v_vec.x + v_vec.y*v_vec.y;

		// 2. Calculate orbital elements
		// Specific angular momentum (h)
		h := r_vec.x*v_vec.y - r_vec.y*v_vec.x;

		// Eccentricity vector (e_vec)
		e_vec_x := (v_sq/mu - 1/r)*r_vec.x - (r_vec.x*v_vec.x + r_vec.y*v_vec.y)/mu * v_vec.x;
		e_vec_y := (v_sq/mu - 1/r)*r_vec.y - (r_vec.x*v_vec.x + r_vec.y*v_vec.y)/mu * v_vec.y;
		
		eccentricity := math.sqrt(e_vec_x*e_vec_x + e_vec_y*e_vec_y);

		// Semi-major axis (a)
		semi_major_axis := 1 / (2/r - v_sq/mu);

		if eccentricity < 1 { // We can only draw elliptical orbits
			// 3. Calculate ellipse geometry for drawing
			semi_minor_axis := semi_major_axis * math.sqrt(1 - eccentricity*eccentricity);
			
			// Center of the ellipse
			center_x := -eccentricity * semi_major_axis * (e_vec_x / eccentricity);
			center_y := -eccentricity * semi_major_axis * (e_vec_y / eccentricity);
			
			// Angle of the ellipse
			angle := math.atan2(e_vec_y, e_vec_x);

			// 4. Generate points along the calculated ellipse
			for i in 0..<SIM_STEPS {
				theta := f64(i) / f64(SIM_STEPS) * 2 * math.PI;
				
				// Point on a standard ellipse
				x := semi_major_axis * math.cos(theta);
				y := semi_minor_axis * math.sin(theta);
				
				// Rotate and translate the point to its correct position
				rotated_x := x * math.cos(angle) - y * math.sin(angle) + center_x;
				rotated_y := x * math.sin(angle) + y * math.cos(angle) + center_y;
				
				path[i] = {rotated_x, rotated_y};
			}
		}
		
	// Drawing
		rl.BeginDrawing()
		defer rl.EndDrawing()
		rl.ClearBackground(rl.BLACK) // Make background black

	// Start drawing in camera mode
		rl.BeginMode2D(camera)
			path_f32: [SIM_STEPS]rl.Vector2
			for i in 0..<SIM_STEPS { // Convert path to f32 for drawing
				path_f32[i] = {f32(path[i].x), f32(path[i].y)}
			}
			rl.DrawLineStrip(&path_f32[0], SIM_STEPS, rl.DARKGRAY)
			
		// The planet !!!
			planet_pos_f32 := rl.Vector2{f32(planet.position.x), f32(planet.position.y)}
			rl.DrawCircleV(planet_pos_f32, f32(planet.radius), rl.MAROON)
		
		// The spaceship !!!
			rotationRadian := player.rotation * rl.DEG2RAD
			// p1 := rl.Vector2{0, 20} // Ship model size - Independant of physics scale
			// p1_rotation_x := p1.x * math.cos(rotationRadian) - p1.y * math.sin(rotationRadian)
			// p1_rotatoin_y := p1.x * math.sin(rotationRadian) + p1.y * math.cos(rotationRadian)
			// rl.DrawTriangle(p1_final, p2_final, p3_final, rl.BLUE)
			
			// The shape of the ship - A circle temporarily for simplicity
			player_pos_f32 := rl.Vector2{f32(player.position.x), f32(player.position.y)}
			rl.DrawCircleV(player_pos_f32, 10, rl.BLUE)

		rl.EndMode2D()

		speed := Vector2_f64Length(player.velocity)
        altitude := planetDist - planet.radius
		altitudeColor := rl.WHITE

		if altitude < ATMOSPHERE_HEIGHT {
			altitudeColor = rl.ORANGE // Warning: Into the atmosphere of the planet
		}
		// Things that shouldn't move with camera
		if landed {
            rl.DrawText("Congratulations !!! Landing Successful !!!", 80, 250, 30, rl.GREEN)
        }
		rl.DrawText(rl.TextFormat("Zoom: %.2f", camera.zoom), 10, 10, 20, rl.WHITE)
		rl.DrawText(rl.TextFormat("Speed: %.2f", speed), 10, 40, 20, rl.WHITE)
        rl.DrawText(rl.TextFormat("Altitude: %.2f", altitude), 10, 70, 20, rl.WHITE)
	}
}
