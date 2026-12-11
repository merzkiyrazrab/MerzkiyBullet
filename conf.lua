function love.conf(t)
    t.identity = "merzkiy-bullet"
    t.version = "11.5"
    t.console = false

    t.window.title = "Merzkiy Bullet  •  merzkiyrazrab"
    -- Ландшафт: 960x540 (16:9), масштабируется под экран.
    t.window.width = 960
    t.window.height = 540
    t.window.resizable = true
    t.window.fullscreen = false
    t.window.vsync = 1
    t.window.msaa = 0
    t.window.highdpi = false

    t.modules.joystick = false
    t.modules.physics = false
    t.modules.video = false
end
