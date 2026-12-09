import type { OrcaWorkerApi } from 'orca/worker'

const PICKER_COMMAND = '"$HOME/dotfiles/scripts/orca-sessionizer"; exit'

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
}
