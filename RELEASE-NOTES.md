# dsh-shot Release Notes

## 0.1.3 — 2026-11-19
### 变更说明
- **修复：全局热键在 DSH 重启后失效**。热键守护进程（`shotd.ps1`）意外退出后原本永不自动重启。DSH 升级/重启时，孤儿化的旧守护进程可能仍占着热键，新守护进程 `RegisterHotKey` 失败（退出码 2）退出；旧进程随后被回收，热键永久失效，只能手动重载插件。实测命中 DSH `0.2.2-rc.5`。
- 守护进程现按指数退避自动重启（3s→48s，最多 5 次）；收到 `ready` 重置重试预算，退出码 2（热键被占）同样纳入重试；`dispose` 清理待定定时器，卸载语义不变。

### 构建产物
- Tarball：`B:\Users\ZhenAn\Documents\deepseek-harness\default-workspace\dsh-shot-plugin\dsh-shot-0.1.3.tgz`（29159 bytes，14 files）
- 已验证：回归测试（Node 24，12 项）全过；已装入本机 profile（`.dsh/profiles/desktop/node_modules/dsh-shot` 0.1.3）并确认热键守护进程运行。

## 0.1.2 — 2026-11-12
### 变更说明
- **兼容 DSH `0.2.2-rc.2`（验证版）**：逐包审计了 rc.2 已发布产物中本插件触及的全部接口面，**代码零改动**，仅版本与文档更新：
  - `engines.dsh: ">=0.2.1"` 在 rc.2 的 `includePrerelease` 语义下直接匹配 `0.2.2-rc.2`，无需豁免；
  - client 注册 id（包名 `dsh-shot`）契约、`dsh.client` 清单声明格式在 rc.2 client-modules 中保持不变；
  - `conversation.input.left` 插槽、`createDrafts`、`inputActions.addAttachments/setDraft`、tools/commands/attachments/webServer 注册契约在 rc.2 中均未变更；
  - 回归测试（`test/*.test.mjs`）在 Node 24 全部通过。

### npm 安装
```bash
dsh plugin add dsh-shot
# 或在 profile 里 pnpm add dsh-shot
```

### 构建产物
- Tarball：`B:\Users\ZhenAn\Documents\deepseek-harness\default-workspace\dsh-shot-plugin\dsh-shot-0.1.2.tgz`
- 大小与 SHA256 见 npm 发布记录。

## 0.1.1 — 2026-11-05
### 变更说明
- 修复 DSH 0.2.2-rc.1 client-modules 加载器包名 id 契约不匹配导致 web boot 失败的问题。
- `client.js` 注册 id 改为包名（`dsh-shot`）。
- `inject` 补充 `@deepseek-ai/dsh-client-ui-conversation`（conversation 服务）。

### 构建产物
- Tarball：`dsh-shot-0.1.1.tgz`（28,207 bytes）
- SHA256：`38BA3DE6667BB18D51BA13F49BB5D632D7BA7C42FA19087C7A6E9AA6B66928CC`
