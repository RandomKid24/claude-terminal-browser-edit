import { expect, mock, test } from 'claude-code/testing'

const PANE = {
  plugin: 'terminal-browser',
  surface: 'terminal',
  component: 'Pane',
  requestId: 'browser',
  props: {
    title: 'browser',
    isFocused: false,
    bodyColumns: 80,
    placement: 'dock',
    scroll: { offset: 0, bodyRows: 24 },
    view: {},
  },
} as const

const FRAME = { shm: '/frame-1', format: 'rgba', width: 800, height: 480, generation: 1, cols: 80, rows: 24 }
const PNG = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=='

const done = (stdout: string) => ({
  value: { exitCode: 0, stdout, stderr: '', isStdoutTruncated: false, isStderrTruncated: false },
})

for (const [platform, expected] of [
  ['wsl', { png: PNG }],
  ['linux', { shm: '/frame-1', format: 'rgba', width: 800, height: 480, generation: 1 }],
] as const) {
  test(`a frame reaches a terminal on ${platform}`, async ($, on) => {
    const clock = mock.clock(on)
    let polls = 0
    on('session.info', () => ({ value: { platform } }) as never)
    on('fs.exists', () => ({ value: false }))
    on('ui.open', () => ({ value: { isPlaced: true } }))
    on('process.run', (_, e) => {
      if (e.argv.includes('capabilities')) return done('{"capabilities":["embedding","image-frames"]}')
      if (e.argv.includes('launch')) return done('{"port":1,"token":"t"}')
      expect(e.argv.slice(2)).toEqual(['/frame-1', 'rgba', '800', '480'])
      return done(PNG)
    })
    on('http.fetch', () => {
      polls += 1
      const text = JSON.stringify({ version: 1, frame: FRAME, title: '', url: null, alive: true, error: null, inbox: 0 })
      return { value: { ok: polls === 1, status: polls === 1 ? 200 : 503, headers: {}, text } } as never
    })

    await $.tool.call({ tool: 'mcp__terminal-browser__open', url: 'http://localhost:3000' } as never)
    await clock.advance(1)

    const ui = await $.ui.mount(PANE)
    const image = await ui.find({ type: 'Image' })
    expect((image?.props as { source?: unknown } | undefined)?.source).toEqual(expected)
    await ui.unmount()
  })
}
