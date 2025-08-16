package main

import rl "vendor:raylib"

main::proc() {
    screenwidth  :: 800
    screenHeight :: 600

    // Create the game window
    rl.InitWindow(screenwidth, screenHeight, "Odyssey Space Saga")
    defer rl.CloseWindow() // This runs at the end to clean up the window

    // Set game frame rate to run at 60 fps
    rl.SetTargetFPS(60)

    // Game loop
    for !rl.WindowShouldClose() {
        rl.BeginDrawing()

        // Make background black
        rl.ClearBackground(rl.BLACK)

        // Draw some text on screen
        rl.DrawText("Space journey of a lifetime !!!", 180, 280, 30, rl.RAYWHITE)
        
        rl.EndDrawing()
    }
}
