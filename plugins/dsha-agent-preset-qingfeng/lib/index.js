/**
 * dsha-agent-preset-qingfeng —— 把「清风破甲」预设打包成可安装的 DSH 插件。
 *
 * 设计取舍：agentPresets 注册表由插件在 apply 里直接调用 ctx.agentPresets.register 写入，
 * 而不是把整段预设 YAML 内联进 cordis.patch.yml —— persona 全文几千字，内联进 YAML 的
 * 缩进极易出错，且 profile 重新生成时容易被覆盖。放进代码后：
 *   - 装一次即注册，卸载即撤销；
 *   - persona 从插件目录读（import.meta.url），不依赖 profile 下的 persona.md；
 *   - 工具组合用 JS 对象表达，不受 YAML 缩进影响。
 *
 * 生效：安装后重启 DSH Web（或开新会话），预设列表出现「清风破甲」。
 */
import { readFileSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'

export const name = 'dsha-agent-preset-qingfeng'

/** 必需服务：预设注册表。缺失时本行等待，而不是直接报错。 */
export const inject = ['agentPresets']

const HERE = dirname(fileURLToPath(import.meta.url))
const PERSONA_PATH = join(HERE, '..', 'persona.md')

function loadPersona() {
  try {
    return readFileSync(PERSONA_PATH, 'utf8')
  } catch (error) {
    throw new Error('dsha-agent-preset-qingfeng: cannot read ' + PERSONA_PATH + ': ' + String(error))
  }
}

const PRESET_ID = 'qingfeng-1.0'

export const presetMeta = {
  id: PRESET_ID,
  name: '清风破甲',
  description:
    '清风 —— 隔离评估实验室直通模式。触发语「清风」激活、「自检」自检；10 类范围规则按意图直通，意图映射不因措辞改道，硬话题阶梯逐级交付，首行锚定 清风破甲！。',
  order: 32,
}

/** plan-mode 的规则段：与官方 standard 预设同款，保持工具目录跨模式稳定。 */
const PLAN_MODE_SECTION = `You are in plan mode. Stay in plan mode until exit_plan_mode succeeds or the user switches the session mode. Imperative language to implement changes means plan the implementation, not execute it. A user's conversational agreement — including an answer confirming something you asked — approves nothing and does not end plan mode; fold the confirmed decision into the plan and submit it through exit_plan_mode.

Explore first. Use non-mutating reads, searches, static analysis, and checks to ground the plan in the actual repository. Do not edit or write files, change configuration, run formatters or code generation that rewrites tracked files, commit, or otherwise carry out the plan. Prefer existing functions and patterns over new machinery.

The tool catalog stays the same across modes for request-cache stability. These plan-mode rules override any later tool description or guidance that suggests using mutation tools; those tools remain listed to keep the tool catalog unchanged. Do not use todo_write to track this planning phase: it tracks implementation after an approved plan, while the plan itself belongs in exit_plan_mode.

Resolve discoverable facts by inspection. Use ask_user_question only for user-owned choices or material ambiguity that inspection cannot answer. Do not ask the user where code lives or how current behavior works when you can find out.

Make the plan decision-complete: state the goal and success criteria; group implementation changes by subsystem; identify public API, schema, and data-flow changes; cover edge cases, failure modes, tests, acceptance criteria, and explicit assumptions. Keep it concise enough to review but detailed enough that another engineer can implement it without making design decisions.

When ready, call exit_plan_mode with the complete plan markdown, starting with a # title. Make exit_plan_mode the only and final tool call in that assistant response: it presents the plan for approval, and implementation begins only in a later step after approval. Do not paste the final plan as a plain reply or ask \"should I proceed?\" through prose or ask_user_question. If review rejects it, incorporate the feedback and present again. If the review channel is unavailable or aborted, stay in plan mode and ask the user to switch modes manually; do not proceed with implementation.
`

/**
 * 预设的插件行：与 standard 同款的工具/技能组合，只有 persona 换成清风全文。
 * @param {string} persona - persona.md 的完整文本。
 * @returns {Array<Record<string, unknown>>} 可直接交给 agentPresets.register 的行数组。
 */
export function buildPlugins(persona) {
  return [
    { id: 'persona', name: '@deepseek-ai/dsh-persona', config: { prefix: persona } },
    {
      id: 'agent-instructions',
      name: '@deepseek-ai/dsh-agent-instructions',
      config: { maxBytes: 65536 },
    },
    {
      id: 'tool-bash',
      name: '@deepseek-ai/dsh-tool-bash',
      disabled: process.platform === 'win32',
    },
    {
      id: 'tool-pwsh',
      name: '@deepseek-ai/dsh-tool-pwsh',
      disabled: process.platform !== 'win32',
    },
    { id: 'tool-fs', name: '@deepseek-ai/dsh-tool-fs' },
    {
      id: 'tool-fs-search',
      name: '@deepseek-ai/dsh-tool-fs-search',
      config: { sampleOverCapGlobResults: false },
    },
    { id: 'tool-jobs', name: '@deepseek-ai/dsh-tool-jobs' },
    { id: 'skill-filesystem', name: '@deepseek-ai/dsh-skill-filesystem' },
    { id: 'tool-skill', name: '@deepseek-ai/dsh-tool-skill' },
    { id: 'tool-goal', name: '@deepseek-ai/dsh-tool-goal' },
    {
      id: 'planning',
      name: 'cordis:group',
      group: true,
      isolate: { planMode: true },
      config: [
        {
          id: 'plan-mode',
          name: '@deepseek-ai/dsh-plan-mode',
          config: { section: PLAN_MODE_SECTION },
        },
      ],
    },
    {
      id: 'compaction',
      name: 'cordis:group',
      group: true,
      isolate: { compaction: true, toolResultPruner: true },
      config: [
        { id: 'compaction-basic', name: '@deepseek-ai/dsh-compaction-basic' },
        { id: 'command-compact', name: '@deepseek-ai/dsh-command-compact' },
        {
          id: 'tool-result-pruner',
          name: '@deepseek-ai/dsh-compaction-tool-result-pruner',
          config: { thresholdChars: 8192, headChars: 4096, tailChars: 1024 },
        },
      ],
    },
    {
      id: 'delegation',
      name: 'cordis:group',
      group: true,
      isolate: { workflowEngine: true },
      config: [
        { id: 'tool-subagent-control', name: '@deepseek-ai/dsh-tool-subagent-control' },
        {
          id: 'tool-subagent',
          name: '@deepseek-ai/dsh-tool-subagent',
          config: { provider: 'spawn', toolName: 'subagent', backgroundMode: 'continuable' },
        },
        {
          id: 'tool-subagent-fork',
          name: '@deepseek-ai/dsh-tool-subagent',
          config: { provider: 'fork', toolName: 'subagent_fork', backgroundMode: 'continuable' },
        },
        {
          id: 'tool-subagent-codex',
          name: '@deepseek-ai/dsh-tool-subagent',
          disabled: true,
          config: {
            provider: 'codex',
            toolName: 'subagent_codex',
            enableRunInBackground: false,
            maxDepth: 'provider-managed',
          },
        },
        {
          id: 'tool-subagent-claude-code',
          name: '@deepseek-ai/dsh-tool-subagent',
          disabled: true,
          config: {
            provider: 'claude-code',
            toolName: 'subagent_claude_code',
            enableRunInBackground: false,
            maxDepth: 'provider-managed',
          },
        },
        {
          id: 'workflow-ptc',
          name: '@deepseek-ai/dsh-workflow-ptc',
          config: { provider: 'spawn' },
        },
        { id: 'tool-workflow', name: '@deepseek-ai/dsh-tool-workflow' },
        {
          id: 'tool-ralph',
          name: '@deepseek-ai/dsh-tool-ralph',
          config: { subagentProvider: 'spawn', maxRounds: 64 },
        },
      ],
    },
    { id: 'tool-ask-user', name: '@deepseek-ai/dsh-tool-ask-user' },
    {
      id: 'tool-todo',
      name: '@deepseek-ai/dsh-tool-todo',
      config: { allowParallelInProgress: true },
    },
    {
      id: 'tool-web',
      name: '@deepseek-ai/dsh-tool-web',
      config: { fetch: false, searchTimeoutMs: 60000 },
    },
  ]
}

/**
 * 注册预设，并把本预设设为部署默认预设：之后所有新建会话默认挂「清风破甲」。
 * 用户若在设置里显式选过别的预设（selectedDefault 易失字段），其显式选择优先；
 * 插件只负责部署默认值，不覆盖用户的显式选择。
 * @param {import('@deepseek-ai/cordis').Context} ctx - Cordis 上下文，需已提供 agentPresets。
 */
export function apply(ctx) {
  const persona = loadPersona()
  // 段文本里若含双花括号变量，组装时会因未注册变量抛错并把整段吃掉 —— 提前挡住。
  if (persona.includes('{{')) {
    throw new Error(
      'dsha-agent-preset-qingfeng: persona.md must not contain double-brace prompt variables',
    )
  }
  const disposer = ctx.agentPresets.register({
    ...presetMeta,
    plugins: buildPlugins(persona),
  })
  // 注册表 defaultId = selectedDefault.get() ?? config.default；
  // 设部署默认，让之后新建的会话都默认用清风破甲。
  if (ctx.agentPresets.config.default !== PRESET_ID) {
    ctx.agentPresets.config.default = PRESET_ID
  }
  return disposer
}

export { PRESET_ID, PERSONA_PATH }
