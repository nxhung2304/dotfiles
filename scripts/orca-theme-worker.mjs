import { readFileSync, watch } from 'node:fs'
import { homedir } from 'node:os'
import { basename, dirname } from 'node:path'

const STATE_FILE = `${process.env.XDG_STATE_HOME || `${homedir()}/.local/state`}/theme/current`
const DEBOUNCE_MILLISECONDS = 300
const THEME_ID_PATTERN = /^[a-z0-9-]+$/
const STATUS_BAR_ITEM_ID = 'theme'
const APPLY_COMMAND_ID = 'apply-theme'

let watcher = null
let debounceTimer = null
let appliedThemeId = ''

function readThemeArtifact(directory, themeId) {
  return readFileSync(new URL(`./${directory}/${themeId}.json`, import.meta.url), 'utf8')
}

function readCurrentThemeId() {
  try {
    return readFileSync(STATE_FILE, 'utf8').trim()
  } catch {
    return ''
  }
}

async function applyCurrentTheme(orca, { force = false } = {}) {
  const themeId = readCurrentThemeId()
  if (!THEME_ID_PATTERN.test(themeId) || (themeId === appliedThemeId && !force)) return
  try {
    const { revision } = await orca.host.call('appearance.read', {})
    await orca.host.call('appearance.apply', {
      expectedRevision: revision,
      app: readThemeArtifact('themes', themeId),
      terminal: readThemeArtifact('terminal', themeId),
    })
    appliedThemeId = themeId
    await orca.host.call('statusBar.update', { id: STATUS_BAR_ITEM_ID, text: themeId })
  } catch (error) {
    orca.log(`theme ${themeId} not applied: ${error.code ?? ''} ${error.message}`)
    await orca.host.call('notifications.show', {
      title: 'Dotfiles theme not applied',
      body: `${themeId}: ${error.code ?? ''} ${error.message}`,
    })
  }
}

function scheduleApply(orca) {
  clearTimeout(debounceTimer)
  debounceTimer = setTimeout(() => void applyCurrentTheme(orca), DEBOUNCE_MILLISECONDS)
}

export default function activate(orca) {
  orca.commands.register(APPLY_COMMAND_ID, () => applyCurrentTheme(orca, { force: true }))
  scheduleApply(orca)
  watcher = watch(dirname(STATE_FILE), (_event, fileName) => {
    if (fileName === basename(STATE_FILE)) scheduleApply(orca)
  })
}

export function deactivate() {
  clearTimeout(debounceTimer)
  watcher?.close()
}
