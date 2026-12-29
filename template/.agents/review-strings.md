# Review strings

Use the text for `review.language` as written. Use English if that language has no column.

| Key | en | ru |
|---|---|---|
| `summary.title` | 🤖 Review | 🤖 Ревью |
| `summary.risk` | Risk in this round: {risk} | Риск по этому раунду: {risk} |
| `risk.high` | 🚨 High | 🚨 Высокий |
| `risk.low` | ⚠️ Low | ⚠️ Низкий |
| `risk.minimal` | ✅ Minimal | ✅ Минимальный |
| `summary.iteration` | 🔁 Iteration {n} · {sha} | 🔁 Итерация {n} · {sha} |
| `summary.counts` | 🔴 **Blocking: {b}** · 🟡 Medium: {m} · Low for the agent: {l} | 🔴 **Блокирующих: {b}** · 🟡 Средней важности: {m} · Мелких для агента: {l} |
| `summary.where` | Where | Где |
| `summary.what` | What | Что |
| `summary.checked` | What was checked | Что проверено |
| `summary.coverage` | Range `{from}…{to}` · files: {files} · inline limit: {limit} | Диапазон `{from}…{to}` · файлов: {files} · лимит inline: {limit} |
| `reply.fixed` | ✅ **Fixed** · `{sha}` | ✅ **Исправлено** · `{sha}` |
| `reply.rejected` | ❌ **Does not hold up** | ❌ **Не подтвердилось** |
| `reply.obsolete` | ⏭️ **No longer applies** | ⏭️ **Уже неактуально** |
| `reply.deferred` | 💬 **Needs the author's decision** | 💬 **Нужно решение автора** |
| `reply.decided` | 📌 **The author's decision** | 📌 **Решение автора** |
| `loop.no_files` | No files were selected for review at `{sha}`. No approval was recorded; a human must review the diff and the {open} open threads. | На `{sha}` нет отобранных для ревью файлов. Одобрение не выставлено; человек должен проверить diff и открытые треды ({open}). |
