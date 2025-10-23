# Pre-commit Starter

[![Pre-commit](https://img.shields.io/badge/pre--commit-enabled-brightgreen?logo=pre-commit&logoColor=white)](https://github.com/pre-commit/pre-commit)
[![Python](https://img.shields.io/badge/Python-3.8+-blue.svg)](https://python.org)
[![Shell](https://img.shields.io/badge/Shell-Bash-green.svg)](https://www.gnu.org/software/bash/)
[![Markdown](https://img.shields.io/badge/Markdown-Linted-blue.svg)](https://github.com/DavidAnson/markdownlint)

一个功能完整的pre-commit启动器，帮助其他项目快速建立企业级代码质量检查体系。支持多语言代码质量检查、自动格式化和安全扫描。

## ✨ 特性

* 🚀 **6层性能优化架构** - 从快速修复到深度检查
* 🔧 **自动修复功能** - 90%以上格式问题自动处理
* 🌍 **多语言支持** - Python、C++、Shell、Markdown、CMake、YAML、JSON
* 🛡️ **安全扫描** - Python安全检查、Shell最佳实践验证
* 📋 **智能排除** - 第三方库和指定文件类型自动排除
* 🧪 **完整测试** - 包含25+种常见问题的测试文件

## 📂 项目结构

```text
pre-commit-starter/
├── .pre-commit-config.yaml    # 主配置文件（6层架构）
├── .markdownlint.yaml         # Markdown规则配置
├── setup_precommit.sh         # 一键部署脚本
├── docs/                      # 文档目录
│   ├── DEPLOY.md              # 部署工具使用说明
│   ├── USAGE.md               # 详细使用说明
│   ├── TROUBLESHOOTING.md     # 故障排除指南
│   ├── FILE_STANDARDS.md      # 文件标准和质量要求
│   ├── PLANNING.md            # 技术规划文档
│   ├── TASK.md                # 任务追踪
│   ├── CONTEXT.md             # 项目上下文
│   └── PRD.md                 # 项目需求文档
├── CLAUDE.md                  # AI助手指导文档
├── README.md                  # 项目概述（本文件）
└── run_tests_enhanced.sh      # 完整测试验证脚本
```

## 🚀 快速开始

### 方式一：一键部署到其他项目（推荐）

```bash
# 克隆此仓库
git clone <repository-url>
cd pre-commit-starter

# 部署到其他项目
./setup_precommit.sh /path/to/your/project

# 或在目标项目目录下运行
cd /path/to/your/project
/path/to/pre-commit-starter/setup_precommit.sh
```

### 方式二：在本项目中测试

```bash
# 安装pre-commit
pip install pre-commit

# 克隆项目
git clone <repository-url>
cd pre-commit-starter

# 安装hooks
pre-commit install
```

### 2. 验证安装

```bash
# 运行完整测试
./run_tests.sh

# 或手动运行检查
pre-commit run --all-files
```

### 3. 正常使用

```bash
# 开发代码后正常提交
git add .
git commit -m "你的提交信息"  # hooks自动运行

# 手动检查特定文件
pre-commit run --files 文件名
```

## 🛠️ 支持的工具和语言

### 自动修复工具 ✅

| 语言/类型 | 工具 | 功能描述 |
|-----------|------|----------|
| **通用** | trailing-whitespace | 移除尾随空白 |
| | end-of-file-fixer | 确保文件末尾换行 |
| | mixed-line-ending | 标准化为Unix LF |
| **Python** | black | 代码格式化 (100字符行长) |
| **C++** | clang-format | 使用项目.clang-format文件 |
| **Markdown** | markdownlint-cli2-fix | 格式检查和自动修复 |
| **CMake** | cmake-format | CMakeLists.txt格式化 |

### 验证检查工具 🔍

| 语言/类型 | 工具 | 功能描述 |
|-----------|------|----------|
| **Python** | flake8 | 语法和风格检查 |
| | mypy | 静态类型检查 |
| | bandit | 安全漏洞扫描 |
| **Shell** | shellcheck | 语法检查和最佳实践 |
| **YAML** | check-yaml | 语法验证 |
| **JSON** | check-json | 语法验证 |
| **通用** | check-added-large-files | 大文件检查 (1MB限制) |
| | check-merge-conflict | 合并冲突检测 |

## 📋 智能排除规则

### 自动排除的目录

* `build/` - 构建输出目录
* `thirdparty/` - 第三方库目录
* `test/googletest/` - Google测试框架
* `test/GtestSample/` - 测试示例
* `test/GtestExample/` - 测试样例
* `jquery-easyui-1.7.0/` - 前端库

### 自动排除的文件类型

* `.pcd` - 点云数据文件
* `.txt` - 文本文件
* `.js` - JavaScript文件

## 🛠️ 一键部署工具

本项目提供 `setup_precommit.sh` 脚本，可以将当前的pre-commit配置快速部署到其他项目：

### 基本用法

```bash
# 部署到指定项目
./setup_precommit.sh /path/to/your/project

# 强制覆盖现有配置
./setup_precommit.sh --force /path/to/your/project

# 跳过pre-commit工具安装
./setup_precommit.sh --skip-install /path/to/your/project
```

### 部署内容

* ✅ 复制 `.pre-commit-config.yaml` 配置文件
* ✅ 复制 `.markdownlint.yaml` 配置文件
* ✅ 自动安装pre-commit工具（可选）
* ✅ 在目标项目中安装hooks
* ✅ 运行初始验证确保配置可用

详细使用说明请参考：[DEPLOY.md](./docs/DEPLOY.md)

## 🧪 测试验证

### 自动化测试脚本

```bash
# 运行完整的PRD合规性验证
./run_tests_enhanced.sh
```

测试脚本会自动创建测试文件并验证：

* Python代码格式化和检查
* C++代码格式化
* Shell脚本检查
* Markdown格式修复
* 文件排除规则
* 所有PRD需求的功能性验证

## 📋 文件标准和要求

本项目对不同类型文件有严格的质量要求，详细说明请参考：

### 📖 [FILE_STANDARDS.md](./docs/FILE_STANDARDS.md) - 完整文件标准文档

包含以下内容：

* 📝 **Python文件**: Black格式化、Flake8检查、MyPy类型检查、Bandit安全扫描
* ⚡ **C/C++文件**: clang-format格式化、头文件检查
* 🐚 **Shell脚本**: ShellCheck语法和最佳实践检查
* 📝 **Markdown文件**: markdownlint格式检查和自动修复
* 📄 **配置文件**: YAML自动格式化、JSON语法验证、CMake格式化
* 🚫 **排除规则**: 第三方库和特定文件类型排除
* 📊 **性能指标**: 90%+自动修复率、<30秒检查时间

### 💡 质量效果

* ✅ **自动修复**: 格式、空白、缩进问题90%+自动处理
* ✅ **安全检查**: 自动检测Python安全漏洞和Shell脚本风险
* ✅ **一致性**: 团队代码风格完全统一
* ✅ **即时反馈**: 提交时立即检查和修复

## 🎯 性能指标

* **完整检查时间**: <30秒
* **增量检查时间**: <5秒
* **自动修复率**: ~90% (格式问题)
* **语言覆盖**: 6种主要开发语言
* **测试覆盖**: 25+种常见代码问题

## 📚 文档资源

* **[USAGE.md](./docs/USAGE.md)** - 详细使用说明和最佳实践
* **[TROUBLESHOOTING.md](./docs/TROUBLESHOOTING.md)** - 完整故障排除指南（v2.0新增）
* **[PLANNING.md](./docs/PLANNING.md)** - 技术架构和设计决策
* **[CLAUDE.md](./CLAUDE.md)** - AI助手开发指导
* **[PRD.md](./docs/PRD.md)** - 项目需求文档（中文）

## 🔧 定制化配置

### 修改Markdown规则

编辑 `.markdownlint.yaml`:

```yaml
MD013: false  # 禁用行长度限制
MD033: false  # 允许内联HTML
MD007:
  indent: 2   # 列表缩进2空格
```

### 调整Python工具参数

在 `.pre-commit-config.yaml` 中修改对应工具的 `args` 参数。

### 添加新的排除规则

修改 `.pre-commit-config.yaml` 中的 `exclude` 字段。

## 🚨 故障排除

### 快速诊断

**v2.0 新功能**: 使用 Dry-run 模式进行零风险验证

```bash
# 部署前先验证兼容性
./setup_precommit.sh --dry-run /path/to/project

# 显示完整的环境检测报告：
# - Python版本兼容性
# - 工具版本检查
# - 依赖冲突检测
```

### 常见问题

1. **Hook安装失败**

   ```bash
   pre-commit clean
   pre-commit install --install-hooks
   ```

2. **工具版本过旧**

   ```bash
   pre-commit autoupdate
   ```

3. **Python版本不兼容**

   ```bash
   # 查看兼容性建议
   ./setup_precommit.sh --dry-run .
   ```

4. **特定文件跳过检查**

   ```bash
   git commit --no-verify -m "临时跳过检查"
   ```

### 获取帮助

* 📖 **[TROUBLESHOOTING.md](./docs/TROUBLESHOOTING.md)** - 完整故障排除指南（14个问题诊断）
* 运行 `./run_tests.sh` 获取详细诊断信息
* 查看 `docs/USAGE.md` 中的详细使用说明
* 检查各工具的具体错误输出

## 🤝 贡献指南

1. **添加新语言支持**: 更新 `.pre-commit-config.yaml` 和测试文件
2. **优化性能**: 遵循6层架构原则，快速检查优先
3. **测试覆盖**: 为新功能添加对应的测试用例
4. **文档更新**: 同步更新所有相关文档

## 📄 许可证

本项目基于开源许可证发布，具体条款请查看各个工具的官方许可证。

---

## 🎉 立即开始使用

```bash
# 一键安装并测试
git clone <repository-url>
cd pre-commit-starter
pre-commit install
./run_tests.sh
```

享受高质量的代码开发体验！ 🚀
