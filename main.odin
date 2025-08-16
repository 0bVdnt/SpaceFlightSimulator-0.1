package main

import rl "vendor:raylib"
import "core:fmt"
import "core:math"

main::proc() {
    screenWidth  :: 800
    screenHeight :: 600

    // Create the game window
    rl.InitWindow(screenWidth, screenHeight, "Odyssey Space Saga")
    defer rl.CloseWindow() // This runs at the end to clean up the window

    // Set game frame rate to run at 60 fps
    rl.SetTargetFPS(60)

    // Rotation variable for the ship
    shipRotation: f32 = 0.0

    // Game loop
    for !rl.WindowShouldClose() {
        // Updation logic

        if rl.IsKeyDown(rl.KeyboardKey.RIGHT) {
            shipRotation += 2.0; // Rotate to right
        }

        if rl.IsKeyDown(rl.KeyboardKey.LEFT) {
            shipRotation -= 2.0; // Rotate leftwards
        }
        
        fmt.println(shipRotation);
        
        // Drawing
        rl.BeginDrawing()
        defer  rl.EndDrawing()

        // Make background black
        rl.ClearBackground(rl.BLACK)

        rotationRadian := shipRotation * rl.DEG2RAD;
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

        p1_final := rl.Vector2{p1_rotated.x + screenWidth / 2,   p1_rotated.y + screenHeight / 2 }
        p2_final := rl.Vector2{p2_rotated.x + screenWidth / 2,   p2_rotated.y + screenHeight / 2 }
        p3_final := rl.Vector2{p3_rotated.x + screenWidth / 2,   p3_rotated.y + screenHeight / 2 }

        // Draw some text on screen
        rl.DrawTriangle(p1_final, p2_final, p3_final, rl.BLUE)
    }
}
