import { execFile } from 'node:child_process'
import { fileURLToPath } from 'node:url'
import { promisify } from 'node:util'
import type { Plugin } from '@opencode/plugin'

const exec = promisify(execFile)

export default {
  id: 'agent-workflow',
  async setup(ctx) {
    async function run(
      sessionID: Parameters<typeof ctx.session.get>[0]['sessionID'],
      tool: string,
      input: unknown,
      post = false,
    ) {
      if (!['edit', 'write', 'patch'].includes(tool) && (post || tool !== 'shell')) return
      try {
        const {
          location: { directory: cwd },
        } = await ctx.session.get({ sessionID })
        const script = fileURLToPath(
          new URL(`../../.agents/hooks/${post ? 'lint-format' : 'remind'}.sh`, import.meta.url),
        )
        const payload = JSON.stringify({
          cwd,
          hook_event_name: post ? 'PostToolUse' : 'PreToolUse',
          tool_name: tool,
          tool_input: input,
        })
        const job = exec('bash', [script], { cwd })
        const inputWritten = new Promise<void>((resolve, reject) => {
          const stdin = job.child.stdin
          if (!stdin) return reject(new Error('Hook stdin is unavailable'))
          stdin.once('error', reject)
          stdin.end(payload, () => resolve())
        })
        const [{ stdout }] = await Promise.all([job, inputWritten])
        if (stdout.trim())
          await ctx.session.synthetic({
            sessionID,
            text: JSON.parse(stdout).hookSpecificOutput.additionalContext,
          })
      } catch (error) {
        try {
          await ctx.session.synthetic({ sessionID, text: `Hook failed: ${error}` })
        } catch (notificationError) {
          console.warn('Could not report hook failure:', notificationError)
        }
      }
    }
    await ctx.tool.hook('execute.before', (e) => run(e.sessionID, e.tool, e.input))
    await ctx.tool.hook('execute.after', async (e) => {
      if (e.status === 'completed') await run(e.sessionID, e.tool, e.input, true)
    })
  },
} satisfies Parameters<typeof Plugin.define>[0]
