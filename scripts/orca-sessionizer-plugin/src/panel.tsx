import { atom, derived, Input, List, ListItem, EmptyState, plugin, read, set, Stack } from 'orca'

type Entry = { name: string; path: string; isOpen: boolean }

const entries = atom<Entry[]>([])
const query = atom('')
const visibleEntries = derived(() => {
  const needle = read(query).toLowerCase()
  return read(entries).filter(
    (entry) => entry.name.toLowerCase().includes(needle) || entry.path.toLowerCase().includes(needle),
  )
})

async function refresh() {
  const { entries: rows } = await plugin.request('sessionizer.list', {})
  set(entries, rows)
}

async function openEntry(path: string) {
  await plugin.request('sessionizer.open', { path })
  await refresh()
}

export function setup() {
  void refresh()
}

export default function Panel() {
  const rows = read(visibleEntries)
  return (
    <Stack gap="sm">
      <Input
        label="Filter workspaces"
        labelHidden
        type="search"
        placeholder="Filter workspaces"
        value={read(query)}
        onChange={(value) => set(query, value)}
      />
      {rows.length === 0 ? (
        <EmptyState title="No matching workspace" />
      ) : (
        <List label="Workspaces">
          {rows.map((entry) => (
            <ListItem
              title={entry.name}
              description={entry.path}
              current={entry.isOpen}
              onPress={() => void openEntry(entry.path)}
            />
          ))}
        </List>
      )}
    </Stack>
  )
}
