[根目录](../../CLAUDE.md) > **pre-commit-starter**

# CLAUDE.md - Pre-commit Starter 模块

**变更记录 (Changelog):**
- 2025-10-23: 添加Dry-run模式功能，更新文档结构
- 2025-10-15: 初始版本创建，基于现有配置文档

---

## 模块职责

Pre-commit Starter是一个企业级代码质量检查系统，旨在帮助其他项目快速建立多语言代码质量检查体系。该模块专注于自动化代码格式化、验证和安全扫描，提供6层性能优化架构。

## 入口与启动

### 🚀 主要入口文件

- **`setup_precommit.sh`** - 一键部署脚本，将配置复制到其他项目
- **`run_tests_enhanced.sh`** - 完整测试验证脚本
- **`.pre-commit-config.yaml`** - 主配置文件，定义6层检查架构

### ⚡ 快速启动

```bash
# 在目标项目中部署pre-commit配置
./setup_precommit.sh /path/to/target/project

# 运行完整测试验证
./run_tests_enhanced.sh

# 手动运行所有检查
pre-commit run --all-files
```

## 对外接口

### 🔧 CLI工具接口

```bash
# 基本使用
./setup_precommit.sh [选项] [目标目录]

# 选项说明
-h, --help          显示帮助信息
-f, --force         强制覆盖现有配置
-s, --skip-install  跳过pre-commit工具安装

# 示例
./setup_precommit.sh ./my-project
./setup_precommit.sh --force /path/to/project
```

### 📋 配置接口

- **`.pre-commit-config.yaml`** - 主配置文件，定义检查规则和工具
- **`.markdownlint.yaml`** - Markdown格式化规则配置
- **`test_*.py`** - Python问题测试文件
- **`test_*.sh`** - Shell问题测试文件
- **`test_*.md`** - Markdown问题测试文件

## 关键依赖与配置

### 📦 核心依赖

| 工具类型 | 工具名称 | 版本要求 | 功能描述 |
|---------|---------|---------|----------|
| Python工具 | black | 23.12.1+ | 代码格式化 |
| Python工具 | flake8 | 6.1.0+ | 语法检查 |
| Python工具 | mypy | 1.8.0+ | 类型检查 |
| Python工具 | bandit | 1.7.5+ | 安全扫描 |
| C++工具 | clang-format | 16.0.6+ | 代码格式化 |
| Shell工具 | shellcheck | 0.9.0.6+ | 脚本检查 |
| 通用工具 | prettier | 3.0.3+ | YAML格式化 |

### 🔧 配置要求

- **Python**: 3.8+
- **Git**: 必须是Git仓库
- **系统**: Linux/macOS/Windows (WSL)

## 测试与质量

### 🧪 测试策略

#### 自动化测试
```bash
# 运行完整测试套件
./run_tests_enhanced.sh

# 测试特定文件类型
pre-commit run --files test_python_issues.py
pre-commit run --files test_shell_issues.sh
pre-commit run --files test_markdown_issues.md
```

#### 测试覆盖
- **Python代码**: 10种常见问题类型
- **Shell脚本**: 8种语法和最佳实践问题
- **Markdown**: 多种格式问题，支持自动修复
- **C++代码**: 格式化和头文件检查
- **YAML/JSON**: 语法验证

### 📊 质量指标

- **自动修复率**: >90% (格式问题)
- **检查时间**: <30秒 (完整检查)
- **语言支持**: 6种主要开发语言
- **排除规则**: 智能排除第三方库和生成文件

## 常见问题 (FAQ)

### ❓ 部署问题

**Q: 目标目录不是Git仓库怎么办？**
A: 脚本会提示建议先运行 `git init`，但不会强制要求。

**Q: 如何强制覆盖现有配置？**
A: 使用 `--force` 选项：`./setup_precommit.sh --force /path/to/project`

**Q: 跳过pre-commit工具安装？**
A: 使用 `--skip-install` 选项：`./setup_precommit.sh --skip-install /path/to/project`

### ❓ 使用问题

**Q: 首次运行很慢怎么办？**
A: 首次运行需要下载工具，请耐心等待。后续运行会使用缓存。

**Q: 如何跳过某些检查？**
A: 编辑 `.pre-commit-config.yaml` 中的 `exclude` 字段添加排除规则。

**Q: 如何添加新的语言支持？**
A: 在 `.pre-commit-config.yaml` 中添加新的repo和hook配置。

### ❓ 故障排除

**Q: Hook安装失败**
```bash
pre-commit clean
pre-commit install --install-hooks
```

**Q: 工具版本过旧**
```bash
pre-commit autoupdate
```

**Q: 特定文件跳过检查**
```bash
git commit --no-verify -m "临时跳过检查"
```

## 相关文件清单

### 📁 核心文件结构

```
pre-commit-starter/
├── .pre-commit-config.yaml          # 主配置文件 (6层架构)
├── .markdownlint.yaml               # Markdown格式规则
├── setup_precommit.sh               # 一键部署脚本
├── run_tests_enhanced.sh            # 完整测试脚本
├── CLAUDE.md                        # 本文件
├── README.md                        # 项目说明
├── test_python_issues.py            # Python问题测试文件
├── test_shell_issues.sh             # Shell问题测试文件
├── test_markdown_issues.md          # Markdown问题测试文件
├── test_yaml_format.yaml            # YAML格式测试文件
└── docs/                            # 文档目录 (可选)
    ├── USAGE.md                     # 详细使用说明
    ├── FILE_STANDARDS.md            # 文件标准
    └── PRD.md                       # 项目需求文档
```

### 🔍 配置文件详解

#### `.pre-commit-config.yaml` 架构

1. **第一层**: 基础格式化 (最快) - 空白、行尾、文件验证
2. **第二层**: 代码格式化 - clang-format、black
3. **第三层**: Python质量检查 - flake8、mypy、bandit
4. **第四层**: Shell脚本检查 - shellcheck
5. **第五层**: 专用格式化 - cmake-format、markdownlint
6. **第六层**: 项目特定检查 - 头文件验证、结构检查

#### 排除规则

自动排除的目录和文件：
- `build/`、`thirdparty/`、`test/googletest/`
- `.pcd`、`.txt`、`.js` 文件
- 各种构建和缓存目录

## 变更记录 (Changelog)

### v1.0 (2025-10-15)
- ✨ 初始版本发布
- ✅ 完整的6层架构配置
- ✅ 一键部署工具
- ✅ 25+种问题测试覆盖
- ✅ 多语言支持和自动修复
- ✅ 详细的使用文档和故障排除指南

---

**模块负责人**: Development Team
**最后更新**: 2025-10-23
**文档版本**: 1.1