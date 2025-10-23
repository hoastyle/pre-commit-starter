# UV集成示例 - Pre-commit Starter

**创建日期**: 2025-10-24
**版本**: v2.0.0-beta
**目标**: 提供完整的UV集成使用示例，降低学习成本

---

## 📚 示例总览

本目录包含4个完整的UV集成示例，涵盖从零开始到复杂迁移的各种场景。每个示例都提供详细的步骤指南、配置文件和性能对比数据。

### 🎯 示例列表

| 示例 | 场景 | 难度 | 预计时间 | 性能提升 |
|------|------|------|----------|---------|
| [01-blank-project](./01-blank-project/) | 空白项目UV集成 | ⭐ 简单 | 5-10分钟 | 10倍 ⚡ |
| [02-existing-project-migration](./02-existing-project-migration/) | 现有项目UV迁移 | ⭐⭐ 中等 | 15-20分钟 | 100倍 🚀 |
| [03-flask-integration](./03-flask-integration/) | Flask项目集成 | ⭐⭐ 中等 | 20-30分钟 | 30倍 ⚡ |
| [04-multi-language-project](./04-multi-language-project/) | 多语言项目集成 | ⭐⭐⭐ 高级 | 30-45分钟 | 24倍 ⚡ |

---

## 🚀 快速导航

### 按使用场景选择

```
我想...
│
├─ 🆕 从零开始新项目
│  └─ 👉 [示例1: 空白项目UV集成](./01-blank-project/)
│
├─ 🔄 迁移现有pip项目到UV
│  └─ 👉 [示例2: 现有项目UV迁移](./02-existing-project-migration/)
│
├─ 🌐 在Web框架项目中使用
│  └─ 👉 [示例3: Flask项目集成](./03-flask-integration/)
│
└─ 🌍 多语言混合项目
   └─ 👉 [示例4: 多语言项目集成](./04-multi-language-project/)
```

### 按技能水平选择

- **初学者**: 从示例1开始，了解基础UV集成
- **中级用户**: 尝试示例2或3，学习迁移和实际应用
- **高级用户**: 直接查看示例4，了解复杂场景

---

## 📋 前置要求

### 通用要求

所有示例都需要以下环境：

```bash
# 系统要求
- 操作系统: Linux/macOS/Windows WSL
- Git: 2.0+
- Python: 3.8+

# 工具要求
- UV: 0.1.0+ (可选，示例中会指导安装)
- Pre-commit: 最新版本
```

### 安装UV (可选)

如果还没有安装UV，可以使用以下命令：

```bash
# Linux/macOS
curl -LsSf https://astral.sh/uv/install.sh | sh

# 或使用pip安装
pip install uv

# 验证安装
uv --version
```

**注意**: UV是可选的。如果不安装，脚本会自动回退到传统pip方式。

---

## ⚡ 性能对比总览

使用UV可以显著提升pre-commit工具的安装速度：

### 场景对比表

| 场景类型 | 传统pip | UV方式 | 速度提升 | 示例编号 |
|---------|---------|--------|---------|----------|
| **空白项目首次安装** | ~5分钟 | ~30秒 | 10倍 ⚡ | 示例1 |
| **缓存复用部署** | ~5分钟 | ~3秒 | 100倍 🚀 | 示例2 |
| **Flask项目集成** | ~6分钟 | ~12秒 | 30倍 ⚡ | 示例3 |
| **多语言项目** | ~8分钟 | ~20秒 | 24倍 ⚡ | 示例4 |

### 性能优化原理

UV之所以快，主要因为：

1. **并行下载**: UV同时下载多个包，pip是串行的
2. **智能缓存**: UV跨项目共享缓存，避免重复下载
3. **Rust实现**: UV使用Rust编写，性能远超Python的pip
4. **优化算法**: 高效的依赖解析算法

---

## 📖 示例详解

### 示例1: 空白项目UV集成

**场景**: 从零开始创建一个新Python项目，使用UV集成pre-commit

**适用对象**:
- 新项目启动
- 学习UV基础用法
- 快速原型开发

**核心步骤**:
1. 创建项目目录和Git仓库
2. 使用setup_precommit_smart.sh自动部署
3. 验证UV环境检测
4. 运行首次pre-commit检查

**性能亮点**: 首次安装仅需30秒（传统pip需5分钟）

[👉 查看完整示例](./01-blank-project/)

---

### 示例2: 现有项目UV迁移

**场景**: 将已有的使用pip的项目迁移到UV环境

**适用对象**:
- 现有项目优化
- 团队工作流升级
- CI/CD速度优化

**核心步骤**:
1. 分析现有项目配置（requirements.txt, setup.py）
2. 创建pyproject.toml
3. 迁移依赖配置
4. 集成pre-commit（智能合并现有配置）
5. 验证迁移结果

**性能亮点**: 缓存复用后部署仅需3秒（传统pip需5分钟）

[👉 查看完整示例](./02-existing-project-migration/)

---

### 示例3: Flask项目集成

**场景**: 在Flask Web应用中集成pre-commit和UV

**适用对象**:
- Web应用开发
- 实际生产环境
- 团队协作项目

**核心步骤**:
1. Flask项目结构分析
2. 配置UV环境（包含Flask依赖）
3. 自定义pre-commit配置（Flask特定规则）
4. 集成到开发工作流
5. 性能测试和验证

**性能亮点**: Flask项目部署从6分钟降到12秒（30倍提升）

[👉 查看完整示例](./03-flask-integration/)

---

### 示例4: 多语言项目集成

**场景**: Python + C++ + Shell混合项目的pre-commit集成

**适用对象**:
- 复杂项目架构
- 多语言团队
- 大型代码库

**核心步骤**:
1. 多语言项目结构分析
2. 配置多语言pre-commit规则
3. UV环境配置（Python部分）
4. 集成C++和Shell检查工具
5. 完整工作流验证

**性能亮点**: 多语言项目部署从8分钟降到20秒（24倍提升）

[👉 查看完整示例](./04-multi-language-project/)

---

## 🔧 通用最佳实践

### Dry-run验证

所有示例都强烈建议先使用Dry-run模式验证：

```bash
# 零风险验证部署
./setup_precommit_smart.sh --dry-run /path/to/your/project

# 检查报告包括：
# - Python版本兼容性
# - UV环境检测结果
# - 工具依赖验证
# - 潜在冲突警告
```

### 智能配置合并

如果项目已有`.pre-commit-config.yaml`，脚本会：

1. **自动检测**: 发现现有配置文件
2. **智能合并**: 保留所有现有repos和自定义规则
3. **去重优化**: 基于repo URL自动去重
4. **版本提示**: 检测并提示版本冲突

### 自动回滚机制

部署过程中如果出错，会自动：

1. **捕获错误**: trap ERR自动检测
2. **恢复配置**: 从备份自动恢复
3. **清理环境**: 移除临时文件
4. **保护数据**: 零数据丢失风险

---

## 🐛 故障排除

### 常见问题

**Q1: UV未安装，脚本会失败吗？**

A: 不会。脚本会检测UV是否可用，如果没有会自动回退到传统pip方式。你可以：
- 选择现在安装UV（脚本会提供指导）
- 使用`--no-uv`强制使用pip
- 使用`--use-uv`强制使用UV（如果未安装会报错）

**Q2: 如何验证UV环境类型？**

A: 使用环境检测脚本：

```bash
./detect_uv_environment.sh /path/to/project

# 输出环境类型：
# - uv-complete: 完整UV环境（uv.lock + pyproject.toml[tool.uv]）
# - uv-partial: 部分UV环境（仅pyproject.toml[tool.uv]）
# - traditional: 传统pip环境
```

**Q3: 性能提升不明显怎么办？**

A: 检查以下因素：
- **首次运行**: 首次需要下载工具，后续会快很多
- **网络速度**: 确保网络连接稳定
- **缓存状态**: 使用`uv cache info`查看缓存
- **UV版本**: 确保使用UV 0.1.0+最新版本

**Q4: 如何清理UV缓存？**

A: 使用UV缓存管理命令：

```bash
# 查看缓存信息
uv cache info

# 清理所有缓存
uv cache clean

# 清理特定包缓存
uv cache clean <package-name>
```

### 获取帮助

如果遇到问题：

1. **查看示例文档**: 每个示例都有详细的故障排除章节
2. **运行Dry-run**: 使用`--dry-run`获取详细诊断信息
3. **查看完整指南**: [docs/TROUBLESHOOTING.md](../docs/TROUBLESHOOTING.md)
4. **检查日志**: 查看pre-commit和UV的详细日志
5. **提交Issue**: 在GitHub上报告问题

---

## 📚 相关资源

### 项目文档

- [README.md](../README.md) - 项目总览和快速开始
- [USAGE.md](../docs/USAGE.md) - 详细使用说明
- [DEPLOY.md](../docs/DEPLOY.md) - 部署指南
- [TROUBLESHOOTING.md](../docs/TROUBLESHOOTING.md) - 故障排除指南

### UV相关

- [UV官方文档](https://github.com/astral-sh/uv)
- [UV性能对比](https://astral.sh/blog/uv)
- [UV迁移指南](https://docs.astral.sh/uv/guides/integration/pip/)

### Pre-commit相关

- [Pre-commit官方文档](https://pre-commit.com/)
- [Pre-commit Hook库](https://github.com/pre-commit/pre-commit-hooks)

---

## 🎓 学习路径

### 推荐学习顺序

```
第1天: 基础入门
└─ 示例1 (30分钟)
   ├─ 了解UV基础概念
   ├─ 学习pre-commit集成
   └─ 运行首个UV项目

第2天: 实际应用
└─ 示例2 + 示例3 (1小时)
   ├─ 学习迁移策略
   ├─ 了解配置合并
   └─ 掌握Flask集成

第3天: 高级应用
└─ 示例4 (1小时)
   ├─ 多语言项目结构
   ├─ 复杂配置管理
   └─ 性能优化技巧
```

### 技能矩阵

| 技能 | 示例1 | 示例2 | 示例3 | 示例4 |
|------|:----:|:----:|:----:|:----:|
| UV基础使用 | ✅ | ✅ | ✅ | ✅ |
| 项目迁移 | - | ✅ | ✅ | ✅ |
| 配置合并 | - | ✅ | ✅ | ✅ |
| Web框架集成 | - | - | ✅ | - |
| 多语言支持 | - | - | - | ✅ |
| 性能优化 | ✅ | ✅ | ✅ | ✅ |

---

## 🤝 贡献

欢迎贡献新的示例或改进现有示例！

**贡献方式**:
1. Fork项目仓库
2. 创建新的示例目录
3. 编写详细的README和配置文件
4. 提交Pull Request

**示例要求**:
- 步骤清晰可复现
- 提供before/after对比
- 包含性能测试数据
- 添加故障排除章节

---

**最后更新**: 2025-10-24
**维护者**: Pre-commit Starter Team
**版本**: v2.0.0-beta

享受UV带来的极速体验！ 🚀
