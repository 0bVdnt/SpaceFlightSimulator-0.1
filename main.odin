package main

import "core:fmt"
import "core:math"
import "core:strings"
import rl "vendor:raylib"

Ship :: struct {
	position: rl.Vector2,
	velocity: rl.Vector2,
	rotation: f32,
}

Planet :: struct {
	position: rl.Vector2,
	mass:     f32,
	radius:   f32,
}

SIM_STEPS     :: 5000  // How many steps into the future to predict
SIM_TIMESTEP  :: 0.2  // How large each simulation step is

main :: proc() {
	screenWidth :: 800
	screenHeight :: 600

	G: f32 = 0.1 // The gravitational constant -> temporary
	SAFE_LANDING_SPEED: f32 = 1 // max speed for a safe landing
	landed := false // track landing state
	ATMOSPHERE_HEIGHT: f32 = 75.0 // from the surface of the planet
	
	// Create the game window
	rl.InitWindow(screenWidth, screenHeight, "Odyssey Space Saga")
	defer rl.CloseWindow() // This runs at the end to clean up the window
	// Set game frame rate to run at 60 fps
	rl.SetTargetFPS(60)
	
	playerInitPos := rl.Vector2{screenWidth / 4, screenHeight / 2}
	playerInitVelo := rl.Vector2{0, -2.0}
	// Create Ship instance
	player := Ship {
		position = playerInitPos,
		velocity = playerInitVelo,
		rotation = 0.0,
	}

	// Create planet instance
	planet := Planet {
		position = {screenWidth / 2, screenHeight / 2},
		mass     = 10000.0,
		radius   = 50.0,
	}


	// Camera instance
	camera := rl.Camera2D {
		target   = player.position, // Make the camera follow the player
		offset   = {screenWidth / 2, screenHeight / 2}, // Place the player in the centre of the screen
		rotation = 0.0,
		zoom     = 1.0, // Start with no zoom
	}

	// Game loop
	for !rl.WindowShouldClose() {
		// Trajectory Prediction:
		// Create an array to store the points of our future path
		path: [SIM_STEPS]rl.Vector2
		rotationRadian: f32
		planetDist: f32
		if (!landed) {
			// Updation logic
			// Get vector from player to planet
			playerToPlanet := rl.Vector2 {
				planet.position.x - player.position.x,
				planet.position.y - player.position.y,
			}
			// Dist between planet and the spaceship
			planetDist = rl.Vector2Length(playerToPlanet)
			// To avoid div by zero
			if planetDist < 1.0 {
				planetDist = 1.0
			}

			// Check for collision in planet and player
			if planetDist < planet.radius {
				// // Deflect player in the opposite direction after collision
				// player.velocity = -player.velocity
				speed := rl.Vector2Length(player.velocity) // Speed at impact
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

			// Force calculation (using newton's laws): F = G * m1 * m2 / d^2
			// (Assuming ship to be of unit mass)
			force := G * planet.mass / (planetDist * planetDist)

			// Find the direction to the planet
			direction := rl.Vector2{playerToPlanet.x / planetDist, playerToPlanet.y / planetDist}

			// Apply this force to the velocity of the ship
			player.velocity.x += direction.x * force
			player.velocity.y += direction.y * force

			altitude := planetDist - planet.radius;
			if altitude < ATMOSPHERE_HEIGHT {
				speed := rl.Vector2Length(player.velocity)
				dragMagnitude := speed * speed * 0.2; // Temporary Drag constant

				if speed > 0 {
					dragForce_x := (-player.velocity.x / speed) * dragMagnitude
					dragForce_y := (-player.velocity.y / speed) * dragMagnitude
					// Apply drag to slow the ship down 
					player.velocity.x += dragForce_x
					player.velocity.y += dragForce_y
				}
			}
			
			// Based on player input
			rotationRadian = player.rotation * rl.DEG2RAD
			if rl.IsKeyDown(rl.KeyboardKey.RIGHT) {
				player.rotation += 2.0 // Rotate to right
			}
			
			if rl.IsKeyDown(rl.KeyboardKey.LEFT) {
				player.rotation -= 2.0 // Rotate leftwards
			}
			
			if rl.IsKeyDown(rl.KeyboardKey.UP) {
				// Acceleration based on rotation
				acceleration := rl.Vector2 {
					math.sin(rotationRadian) * 0.1,
					-math.cos(rotationRadian) * 0.1,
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
			for i in 0..<SIM_STEPS {
				// 1. Calculate gravity on the ghost ship
				ghostToPlanet := rl.Vector2{planet.position.x - ghost_pos.x, planet.position.y - ghost_pos.y}
				distance := rl.Vector2Length(ghostToPlanet)
				if distance < 1.0 { distance = 1.0 }
		
				force := G * planet.mass / (distance * distance)
				direction := rl.Vector2{ghostToPlanet.x / distance, ghostToPlanet.y / distance}
		
				// 2. Update ghost's velocity (scaled by our timestep)
				ghost_vel.x += direction.x * force * SIM_TIMESTEP
				ghost_vel.y += direction.y * force * SIM_TIMESTEP
		
				// 3. Update ghost's position
				ghost_pos.x += ghost_vel.x * SIM_TIMESTEP
				ghost_pos.y += ghost_vel.y * SIM_TIMESTEP
		
				// 4. Store the new position in our path array
				path[i] = ghost_pos
			}

			// Deceleration
			// player.velocity.x *= 0.99
			// player.velocity.y *= 0.99

			// // Screen Wrapping
			// if player.position.x > screenWidth {player.position.x = 0}
			// if player.position.x < 0 {player.position.x = screenWidth}
			// if player.position.y > screenHeight {player.position.y = 0}
			// if player.position.y < 0 {player.position.y = screenHeight}

			camera.target = player.position

			// Use mouse wheel to zoom
			camera.zoom += rl.GetMouseWheelMove() * 0.05
			if camera.zoom > 3.0 {camera.zoom = 3.0}
			if camera.zoom < 0.1 {camera.zoom = 0.1}
		}
		// Drawing
		rl.BeginDrawing()
		defer rl.EndDrawing()
		// Make background black
		rl.ClearBackground(rl.BLACK)

		// Start drawing in camera mode
		rl.BeginMode2D(camera)
			// The planet !!!
			rl.DrawCircleV(planet.position, planet.radius, rl.MAROON)
			// The spaceship !!!
			// The shape of the ship
			p1_init := rl.Vector2{0, -20}
			p2_init := rl.Vector2{-15, 15}
			p3_init := rl.Vector2{15, 15}
			p1_rotated := rl.Vector2 {
				p1_init.x * math.cos(rotationRadian) - p1_init.y * math.sin(rotationRadian),
				p1_init.x * math.sin(rotationRadian) + p1_init.y * math.cos(rotationRadian),
			}
			p2_rotated := rl.Vector2 {
				p2_init.x * math.cos(rotationRadian) - p2_init.y * math.sin(rotationRadian),
				p2_init.x * math.sin(rotationRadian) + p2_init.y * math.cos(rotationRadian),
			}
			p3_rotated := rl.Vector2 {
				p3_init.x * math.cos(rotationRadian) - p3_init.y * math.sin(rotationRadian),
				p3_init.x * math.sin(rotationRadian) + p3_init.y * math.cos(rotationRadian),
			}
			p1_final := rl.Vector2{p1_rotated.x + player.position.x, p1_rotated.y + player.position.y}
			p2_final := rl.Vector2{p2_rotated.x + player.position.x, p2_rotated.y + player.position.y}
			p3_final := rl.Vector2{p3_rotated.x + player.position.x, p3_rotated.y + player.position.y}

			rl.DrawTriangle(p1_final, p2_final, p3_final, rl.BLUE)
			// We pass a slice of our path array to this function
			rl.DrawLineStrip(&path[0], SIM_STEPS, rl.DARKGRAY)		
		rl.EndMode2D()

		speed := rl.Vector2Length(player.velocity)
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
