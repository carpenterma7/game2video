<!--
中文：感谢你的贡献！请按以下模板填写 PR 描述，便于 Reviewer 快速理解。
English: Thanks for your contribution! Please fill out the PR template for faster review.
-->

# PR 描述 / Pull Request Description

## 📝 变更说明 / What Changed

<!-- 简明描述本 PR 做了什么，为什么做 / Briefly describe what and why -->

## 🔗 关联 Issue / Related Issue

<!-- 格式：Closes #123 / Fixes #456 / Refs #789 -->

Closes #

## 🎯 变更类型 / Change Type

<!-- 请勾选适用项 / Check all that apply -->

- [ ] 🐛 Bug 修复 / Bug fix（不破坏现有功能 / non-breaking）
- [ ] ✨ 新功能 / New feature（不破坏现有功能 / non-breaking）
- [ ] 💥 破坏性变更 / Breaking change（修复或功能会导致现有功能不兼容 / fix or feature that would cause existing functionality to not work as expected）
- [ ] 📚 文档更新 / Documentation update
- [ ] 🎨 代码重构 / Refactor（无功能变化 / no functional change）
- [ ] ⚡ 性能优化 / Performance improvement
- [ ] 🧪 测试补充 / Test addition
- [ ] 🔧 构建/CI/开发环境 / Build/CI/DevOps
- [ ] 其他 / Other: <!-- 描述 / describe -->

## ✅ 自检清单 / Checklist

<!-- 提交前请确认以下各项 / Please confirm before submitting -->

- [ ] 我的代码遵循项目代码规范（[CONTRIBUTING.md](../CONTRIBUTING.md)）/ My code follows the project's code style (CONTRIBUTING.md)
- [ ] 我已执行本地自检 / I have performed local self-review
- [ ] 我已为复杂逻辑添加注释 / I have commented complex logic
- [ ] 我的变更不会产生新的警告 / My changes generate no new warnings
- [ ] 我已添加测试用例（新功能）/ I have added tests (for new features)
- [ ] 新旧测试全部通过 / New and existing tests pass locally
- [ ] 相关文档已更新 / Related documentation has been updated

## 🧪 测试情况 / Testing

<!-- 描述你如何测试的，以及测试结果 / How did you test, and what were the results -->

```bash
# 我运行的测试命令 / Test commands I ran:
python -m pytest tests/
cd frontend && npx tsc --noEmit
ruff check .
```

## 📸 截图/录屏 / Screenshots（UI 变更必须 / required for UI changes）

<!-- 如果是 UI 变更，请附上前后对比截图 / If UI changes, attach before/after screenshots -->

## 📋 变更摘要 / Changes Summary

<!-- 列出主要文件的变更 / List main file changes -->

-
-
-

## 💭 额外说明 / Additional Notes

<!-- 审查者需要特别注意的事项 / Things reviewers should pay attention to -->

---

<!--
中文：Review 注意事项 / For Reviewers:
- 确认 CI 全绿（lint/typecheck/test/build）
- 破坏性变更需要更新 CHANGELOG.md
- 新功能需要文档与示例
- 大改动（>500 行）建议拆分为多个小 PR

English:
- Ensure CI passes (lint/typecheck/test/build)
- Breaking changes require CHANGELOG.md update
- New features need docs and examples
- Large changesets (>500 lines) should be split into smaller PRs
-->
