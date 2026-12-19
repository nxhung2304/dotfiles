import { execFile } from 'node:child_process'
import { homedir } from 'node:os'
import { promisify } from 'node:util'
import type { OrcaWorkerApi } from 'orca/worker'

const runFile = promisify(execFile)

const SESSIONIZER_SCRIPT = `${homedir()}/dotfiles/scripts/orca-sessionizer`
const PICKER_COMMAND = '"$HOME/dotfiles/scripts/orca-sessionizer"; exit'
const SCRIPT_ENV = {
  ...process.env,
  PATH: `${process.env.PATH ?? ''}:/opt/homebrew/bin:/usr/local/bin:/Applications/Orca.app/Contents/Resources/bin`,
}
const OPEN_MARK = '●'
const MARK_PREFIX = /^[●○]\s+/

async function listEntries() {
  const { stdout } = await runFile(SESSIONIZER_SCRIPT, ['--list'], { env: SCRIPT_ENV })
  return stdout
    .split('\n')
    .filter(Boolean)
    .map((line) => {
      const [label, path] = line.split('\t')
      return { name: label.replace(MARK_PREFIX, ''), path, isOpen: label.startsWith(OPEN_MARK) }
    })
}

async function openEntry(path: string) {
  if (!path.startsWith('/')) throw new Error('path must be absolute')
  await runFile(SESSIONIZER_SCRIPT, [path], { env: SCRIPT_ENV })
}

export default function activate(orca: OrcaWorkerApi): void {
  orca.commands.register('open-sessionizer', async () => {
    const context = await orca.host.call('workspace.readContext', {})
    if (!context?.workspaceId) return

    const { terminalId } = await orca.host.call('terminal.create', {
      workspaceId: context.workspaceId,
      title: 'Open project',
      command: PICKER_COMMAND,
    })
    await orca.host.call('terminal.focus', { terminalId })
  })

  orca.panels.handle('sessionizer.list', async () => ({ entries: await listEntries() }))

  orca.panels.handle('sessionizer.open', async (input: { path: string }) => {
    await openEntry(input.path)
    return { opened: true }
  })
}
