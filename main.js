const {
    app,
    BrowserWindow,
    screen,
    globalShortcut,
    Tray,
    Menu
} = require('electron')
const path = require('path')
const fs = require('fs')

let settingsWindow
let overlayWindow
let tray

const configPath = path.join(__dirname, 'config.json')
const envPath = path.join(__dirname, '.env')

// Простое чтение .env без внешних зависимостей.
function loadEnv() {
    if (!fs.existsSync(envPath)) return

    const lines = fs.readFileSync(envPath, 'utf8').split(/\r?\n/)

    for (const line of lines) {
        const trimmed = line.trim()

        if (!trimmed || trimmed.startsWith('#')) continue

        const eq = trimmed.indexOf('=')
        if (eq === -1) continue

        const key = trimmed.slice(0, eq).trim()
        let value = trimmed.slice(eq + 1).trim()

        if (
            (value.startsWith('"') && value.endsWith('"')) ||
            (value.startsWith("'") && value.endsWith("'"))
        ) {
            value = value.slice(1, -1)
        }

        if (!(key in process.env)) process.env[key] = value
    }
}

// Ссылка на виджет: сначала из .env, потом из config.json (его сохраняют настройки).
function getOverlayUrl() {
    if (process.env.MEMEALERTS_URL) return process.env.MEMEALERTS_URL

    if (fs.existsSync(configPath)) {
        try {
            const config = JSON.parse(fs.readFileSync(configPath, 'utf8'))
            if (config.url) return config.url
        } catch (e) {}
    }

    return ''
}

function createOverlay(url){
    if (!url) return

    const { width, height } =
        screen.getPrimaryDisplay().bounds

    overlayWindow = new BrowserWindow({

        width,
        height,

        x: 0,
        y: 0,

        icon: path.join(__dirname, 'assets', 'icon.ico'),

        frame: false,
        transparent: true,

        alwaysOnTop: true,
        skipTaskbar: true,

        focusable: false,

        resizable: false,

        hasShadow: false,

        webPreferences: {
            backgroundThrottling: false
        }
    })

    overlayWindow.setAlwaysOnTop(true, 'screen-saver')

    overlayWindow.setIgnoreMouseEvents(
        true,
        { forward: true }
    )

    overlayWindow.loadURL(url)
}

function createSettings(){

    settingsWindow = new BrowserWindow({

    width: 900,
    height: 600,

    icon: path.join(__dirname, 'assets', 'icon.ico'),

frame:false,

titleBarStyle:'hidden',

    minWidth: 700,
    minHeight: 500,

    resizable: true,

    backgroundColor: '#0b0b0b',

    webPreferences:{
        nodeIntegration:true,
        contextIsolation:false
    }

})

    settingsWindow.loadFile('settings.html')

settingsWindow.on('close', (event) => {

    if (!app.isQuiting) {

        event.preventDefault()

        settingsWindow.hide()

    }

})

    settingsWindow.webContents.on(
    'will-navigate',
    (event,url)=>{

        event.preventDefault()

        if(url==="app://launch"){

            const overlayUrl = getOverlayUrl()

            if(
                overlayWindow &&
                !overlayWindow.isDestroyed()
            ){
                overlayWindow.close()
            }

            createOverlay(overlayUrl)
        }

        if(url==="app://stop"){

            if(
                overlayWindow &&
                !overlayWindow.isDestroyed()
            ){
                overlayWindow.close()
            }

        }
    }
)
}

function createTray() {

    tray = new Tray(
    path.join(
        __dirname,
        'tray.png'
    )
)

    const menu =
        Menu.buildFromTemplate([

        {
            label: 'Открыть настройки',
            click() {

                if (settingsWindow) {

                    settingsWindow.show()
                    settingsWindow.focus()

                }

            }
        },

        {
            label: 'Закрыть оверлей',
            click() {

                if (
                    overlayWindow &&
                    !overlayWindow.isDestroyed()
                ) {
                    overlayWindow.close()
                }

            }
        },

        {
            type: 'separator'
        },

        {
    label: 'Выход',
    click() {

        app.isQuiting = true

        app.quit()

    }
}

    ])

    tray.setToolTip(
        'MemeAlerts Overlay'
    )

    tray.setContextMenu(
        menu
    )
tray.on('double-click', () => {

    if (settingsWindow) {

        settingsWindow.show()
        settingsWindow.focus()

    }

})
}
app.whenReady().then(() => {

    loadEnv()

    Menu.setApplicationMenu(null)

    createTray()

    globalShortcut.register(
        'Control+Shift+F12',
        () => {

            if (
                overlayWindow &&
                !overlayWindow.isDestroyed()
            ) {
                overlayWindow.close()
            }

        }
    )

    createSettings()

})

app.on('window-all-closed', () => {
    app.quit()
})
