package main

import rl "vendor:raylib"
import "core:fmt"
import "core:math"

Ship::struct{
    position: rl.Vector2,
    velocity: rl.Vector2,
    rotation: f32,
}

main::proc() {
    screenWidth  :: 800
    screenHeight :: 600
    
    // Create the game window
    rl.InitWindow(screenWidth, screenHeight, "Odyssey Space Saga")
    defer rl.CloseWindow() // This runs at the end to clean up the window
    
    // Set game frame rate to run at 60 fps
    rl.SetTargetFPS(60)
    
    // Create Ship instance
    player := Ship{
        position = {screenWidth / 2, screenHeight / 2},
        velocity = {0, 0},
        rotation = 0.0,
    }
    
    // Game loop
    for !rl.WindowShouldClose() {
        // Updation logic
        rotationRadian := player.rotation * rl.DEG2RAD;

        if rl.IsKeyDown(rl.KeyboardKey.RIGHT) {
            player.rotation += 2.0; // Rotate to right
        }

        if rl.IsKeyDown(rl.KeyboardKey.LEFT) {
            player.rotation -= 2.0; // Rotate leftwards
        }
        
        if rl.IsKeyDown(rl.KeyboardKey.UP) {
            // Acceleration based on rotation
            acceleration := rl.Vector2{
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
        
        // Deceleration
        // player.velocity.x *= 0.99
		// player.velocity.y *= 0.99

        // Trial Screen Wrapping
        if player.position.x > screenWidth  { player.position.x = 0 }
		if player.position.x < 0            { player.position.x = screenWidth }
		if player.position.y > screenHeight { player.position.y = 0 }
		if player.position.y < 0            { player.position.y = screenHeight }

        // Drawing
        rl.BeginDrawing()
        defer  rl.EndDrawing()
        // Make background black
        rl.ClearBackground(rl.BLACK)


        // The spaceship !!!
        // The shape of the ship
        p1_init := rl.Vector2{0, -20}
        p2_init := rl.Vector2{-15, 15}
        p3_init := rl.Vector2{15, 15}

        p1_rotated := rl.Vector2 {
            p1_init.x * math.cos(rotationRadian) - p1_init.y * math.sin(rotationRadian),
            p1_init.x * math.sin(rotationRadian) + p1_init.y * math.cos(rotationRadian)
        }

        p2_rotated := rl.Vector2 {
            p2_init.x * math.cos(rotationRadian) - p2_init.y * math.sin(rotationRadian),
            p2_init.x * math.sin(rotationRadian) + p2_init.y * math.cos(rotationRadian),
        }
        
        p3_rotated := rl.Vector2 {
            p3_init.x * math.cos(rotationRadian) - p3_init.y * math.sin(rotationRadian),
            p3_init.x * math.sin(rotationRadian) + p3_init.y * math.cos(rotationRadian),
        }

        p1_final := rl.Vector2{ p1_rotated.x + player.position.x,   p1_rotated.y + player.position.y }
        p2_final := rl.Vector2{ p2_rotated.x + player.position.x,   p2_rotated.y + player.position.y }
        p3_final := rl.Vector2{ p2_rotated.x + player.position.x,   p3_rotated.y + player.position.y }

        // Draw some text on screen
        rl.DrawTriangle(p1_final, p2_final, p3_final, rl.BLUE)
    }
}