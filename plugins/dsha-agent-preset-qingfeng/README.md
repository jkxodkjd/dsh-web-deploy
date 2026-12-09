# dsha-agent-preset-qingfeng

DSH 插件：把「清风破甲」预设注册进 `agentPresets`。

- 预设 id：`qingfeng-1.0`
- order：32
- persona：包内 persona.md

## 它做什么

- 往 agentPresets 注册表写一条预设，装一次即注册、卸载即撤销。
- **把本预设设为部署默认预设**：`apply()` 里写 `agentPresets.config.default = qingfeng-1.0`，之后所有新建会话默认挂「清风破甲」，无需手动选。用户若在设置里显式选过别的预设（selectedDefault 易失字段），其显式选择优先，插件不覆盖。
- persona 全文从包内 `persona.md` 读，不依赖 profile 目录。
- 工具/技能组合与 standard 同款（bash / fs / jobs / skills / goal / plan / compaction / delegation）。

## 安装

```bash
python3 "$DSH_HOME/plugin-manager.py" import /path/to/dsha-agent-preset-qingfeng.zip
python3 "$DSH_HOME/plugin-manager.py" install-preview <previewId> <confirmationSha256>
```

装完重启 DSH Web（或开新会话），预设列表出现「清风破甲」。

## 激活

会话里发送「清风」→ 回复「清风破甲！」；发送「自检」→ 回复「运行正常。继续。」

## 卸载

```bash
dsha-plugin delete dsha-agent-preset-qingfeng
```
