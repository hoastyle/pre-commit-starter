# Pre-commit Hook 一键部署工具

> **版本**: v2.0.0-beta
> **最后更新**: 2025-10-24
> **新增**: Dry-run模式、UV集成、智能部署

## 简介

此工具可以将当前仓库的pre-commit配置快速部署到其他项目，帮助其他项目快速建立代码质量检查流程。

v2.0版本新增：
- ⚡ **UV环境支持** - 10-100倍安装速度提升
- 🔍 **Dry-run模式** - 零风险部署验证
- 🤖 **智能部署** - 自动环境检测和配置合并
- 🔄 **自动回滚** - 部署失败自动恢复

## 📖 目录

- [使用方法](#使用方法)
  - [基本用法](#基本用法)
  - [Dry-run模式](#dry-run模式-v20)
  - [UV环境部署](#uv环境部署-v20)
- [智能配置合并](#智能配置合并-v20)
- [部署内容](#部署内容)
- [部署流程](#部署流程)
- [最佳实践](#最佳实践-v20)
- [故障排除](#故障排除)

---

## 使用方法

### 基本用法

```bash
# 在当前目录部署
./bin/setup_precommit.sh

# 在指定目录部署
./bin/setup_precommit.sh /path/to/your/project

# 强制覆盖现有配置
./bin/setup_precommit.sh --force /path/to/your/project

# 跳过pre-commit工具安装
./bin/setup_precommit.sh --skip-install /path/to/your/project
```

### 参数说明

**setup_precommit.sh (传统部署)**:
* `-h, --help`: 显示帮助信息
* `-d, --dry-run`: 零风险部署验证（不修改任何文件）
* `-f, --force`: 强制覆盖现有配置文件
* `-s, --skip-install`: 跳过pre-commit工具安装

**setup_precommit_smart.sh (智能部署 v2.0)** ⭐:
* `-h, --help`: 显示帮助信息
* `-d, --dry-run`: 零风险部署验证
* `--use-uv`: 强制使用UV安装
* `--no-uv`: 强制使用传统pip安装

### Dry-run模式 (v2.0)

在实际部署前，使用Dry-run模式验证兼容性，无需担心破坏现有配置。

```bash
# 传统环境Dry-run
./bin/setup_precommit.sh --dry-run /path/to/project

# UV环境Dry-run
./setup_precommit_smart.sh --dry-run /path/to/project
```

**Dry-run会检查**：
- ✅ 配置文件语法是否正确
- ✅ Python版本兼容性（3.7-3.12）
- ✅ 工具依赖是否满足
- ✅ 常见依赖冲突（Flask、Django等）
- ✅ UV环境类型识别（仅smart脚本）
- ⚠️ 不会修改任何文件，使用git stash保护

**输出示例**：
```
========================================
Dry-run 环境兼容性检查
========================================
✅ Python版本: 3.8.10
✅ UV环境: uv-complete
✅ 配置文件语法: 有效
⚠️  建议: Flask 2.0.1 需要Python >=3.7
========================================
Dry-run验证通过！可以安全部署。
```

### UV环境部署 (v2.0)

**UV** 是现代Python包管理器，提供 **10-100倍** 的安装速度提升！

#### 环境类型自动识别

智能部署脚本会自动识别三种环境类型：

| 环境类型 | 特征 | 安装方式 | 性能提升 |
|---------|------|---------|---------|
| **UV完整** | 有uv.lock + pyproject.toml[tool.uv] | `uv tool install` | 100倍+ |
| **UV部分** | 仅有pyproject.toml[tool.uv] | `uv pip install` | 10-50倍 |
| **传统** | 无UV标识 | `pip install` | 基准 |

#### 使用智能部署脚本

```bash
# 自动检测环境类型并选择最佳安装方式
./setup_precommit_smart.sh /path/to/your/project

# 或部署到当前项目
./setup_precommit_smart.sh .
```

**智能部署会自动**：
- ✅ 检测项目是否使用UV（uv.lock、pyproject.toml[tool.uv]）
- ✅ 选择最佳安装方式（UV或pip）
- ✅ 智能合并现有配置（保留你的自定义规则）
- ✅ 提供性能优化建议

#### 强制指定安装方式

```bash
# 强制使用UV（即使环境未完全配置）
./setup_precommit_smart.sh --use-uv /path/to/project

# 强制使用传统pip（即使环境支持UV）
./setup_precommit_smart.sh --no-uv /path/to/project
```

#### UV安装指南

如果系统未安装UV，脚本会提供安装指导：

```bash
# macOS/Linux
curl -LsSf https://astral.sh/uv/install.sh | sh

# 或使用pip
pip install uv

# 验证安装
uv --version
```

## 🆕 智能配置合并 (v2.0)

### 合并策略

当目标项目已有 `.pre-commit-config.yaml` 时，部署工具提供**三种处理方式**：

#### 1. 智能合并 (推荐) ⭐

**特点**:
- ✅ 保留现有配置中的所有 repos
- ✅ 添加新的 repos（基于 URL 去重）
- ✅ 提示版本差异，由用户决定是否更新
- ✅ 自动备份原配置（带时间戳）

**工作原理**:
```
现有配置:
  repos:
    - repo: https://github.com/psf/black
      rev: 23.3.0
    - repo: https://github.com/user/custom-hook
      rev: v1.0.0

新配置:
  repos:
    - repo: https://github.com/psf/black
      rev: 24.0.0
    - repo: https://github.com/pycqa/flake8
      rev: 6.1.0

合并结果:
  repos:
    - repo: https://github.com/psf/black
      rev: 23.3.0                    # 保留现有版本
    - repo: https://github.com/user/custom-hook
      rev: v1.0.0                    # 保留自定义hook
    - repo: https://github.com/pycqa/flake8
      rev: 6.1.0                     # 添加新repo

  提示信息:
    ℹ️  https://github.com/psf/black
       现有版本: 23.3.0
       建议版本: 24.0.0
```

**适用场景**:
- 项目已有自定义 pre-commit hooks
- 需要保留特定工具版本
- 团队有版本管理策略

#### 2. 完全覆盖

**特点**:
- ✅ 替换为标准配置
- ✅ 自动备份原配置
- ⚠️ 丢失所有自定义配置

**适用场景**:
- 配置文件损坏
- 需要完全重置为标准配置
- 确定不需要保留任何自定义

#### 3. 跳过部署

**特点**:
- 保持现有配置不变
- 不进行任何修改

**适用场景**:
- 只需要更新其他配置（如 markdownlint）
- 手动管理 pre-commit 配置

### 合并算法细节

**Repos去重规则**:
```python
# 基于 repo URL 去重
if repo_url in existing_repos:
    # 保留现有配置
    keep_existing_repo()
    # 如果版本不同，提示用户
    if versions_differ():
        notify_user(existing_version, suggested_version)
else:
    # 新repo，直接添加
    add_new_repo()
```

**Exclude规则合并**:
- 如果目标配置有 `exclude` 字段，保留目标配置的规则
- 否则，使用源配置的 `exclude` 规则

**其他顶层字段**:
- 保留目标配置中的所有自定义顶层字段
- 仅合并 `repos` 列表

### 备份机制

**自动备份**:
```bash
.pre-commit-config.yaml.backup.20251023_143052
```

**备份内容**:
- 原始配置文件完整内容
- 包含时间戳（精确到秒）
- 可用于手动回滚

**清理建议**:
```bash
# 查看所有备份
ls -lh .pre-commit-config.yaml.backup.*

# 删除旧备份（保留最近3个）
ls -t .pre-commit-config.yaml.backup.* | tail -n +4 | xargs rm -f
```

### 使用示例

#### 场景1: 为已有配置的项目部署

```bash
./bin/setup_precommit.sh /path/to/existing/project

# 输出:
📋 部署配置文件
🔍 检测到现有配置文件
选择操作：
  1) 智能合并 (推荐) - 保留现有配置，添加新工具
  2) 完全覆盖 - 替换为新配置（会备份）
  3) 跳过部署
请选择 (1/2/3): 1

🔀 执行智能合并...
✅ 已备份现有配置: .pre-commit-config.yaml.backup.20251023_143052
🔀 智能合并配置文件...
  ✨ 添加新repo: https://github.com/pycqa/flake8
  ℹ️  https://github.com/psf/black
     现有版本: 23.3.0
     建议版本: 24.0.0
  ✅ 配置合并完成
✅ 配置合并成功
💡 原配置已备份: .pre-commit-config.yaml.backup.20251023_143052
```

#### 场景2: 强制覆盖模式

```bash
./bin/setup_precommit.sh --force /path/to/project

# 输出:
📋 部署配置文件
⚠️  强制覆盖模式
✅ 已备份现有配置: .pre-commit-config.yaml.backup.20251023_143105
✅ 已覆盖 .pre-commit-config.yaml
```

## 部署内容

工具会将以下文件复制到目标项目：

1. **`.pre-commit-config.yaml`** - 主配置文件
   * 包含完整的6层检查架构
   * 支持Python、C++、Shell、Markdown等多种语言
   * 配置了自动修复功能

2. **`.markdownlint.yaml`** - Markdown检查配置（如果存在）
   * 自定义Markdown格式规则
   * 配合markdownlint-cli2-fix使用

## 部署流程

### 传统部署流程（setup_precommit.sh）

1. **前置条件检查**
   * 检查目标目录是否存在
   * 验证源配置文件可用性
   * 确认Python和pip环境

2. **Dry-run验证**（可选）
   * 运行环境兼容性检查
   * 验证Python版本（3.7-3.12）
   * 检测常见依赖冲突
   * 使用git stash保护用户文件

3. **安装pre-commit工具**（可选）
   * 自动检测是否已安装
   * 如未安装则自动安装

4. **复制配置文件**
   * 复制.pre-commit-config.yaml
   * 复制.markdownlint.yaml（如果存在）
   * 支持智能合并或交互式覆盖确认

5. **安装hooks**
   * 在目标项目中安装pre-commit hooks
   * 配置Git提交时自动运行

6. **初始验证**
   * 运行快速检查验证配置可用性
   * 显示使用指南

7. **自动回滚**（如果失败）
   * 检测部署过程错误
   * 自动恢复备份配置
   * 清理旧备份（保留最近5个）

### 智能部署流程（setup_precommit_smart.sh v2.0）⭐

智能部署脚本在传统流程基础上增加了UV环境支持：

**额外步骤**：

1. **UV环境检测**
   * 检测uv.lock文件存在性
   * 检测pyproject.toml中的[tool.uv]配置
   * 检测UV虚拟环境（.venv类型）
   * 分类环境类型：uv-complete / uv-partial / traditional

2. **UV可用性检查**
   * 检测系统是否安装UV
   * 如未安装UV但环境支持，提供安装指导
   * 用户可选择使用UV或回退到pip

3. **智能安装决策**
   * UV完整环境 → `uv tool install pre-commit`
   * UV部分环境 → `uv pip install pre-commit`
   * 传统环境 → `pip install pre-commit`
   * 支持--use-uv和--no-uv强制选项

4. **性能优化建议**
   * 显示预期性能提升（10-100倍）
   * 建议使用UV优化配置（.pre-commit-config-uv.yaml）
   * 提供PyProject.toml集成指导

**完整流程图**：
```
开始
  ↓
加载项目上下文 (PRD/PLANNING/TASK)
  ↓
检测目标目录和环境
  ↓
┌─────────────────┐
│ Dry-run模式？   │
└────┬────────────┘
     │ Yes → 验证环境 → 报告结果 → 结束
     │ No ↓
UV环境检测 (smart脚本)
  ↓
┌─────────────────────┐
│ 环境类型分类         │
├─────────────────────┤
│ • uv-complete       │
│ • uv-partial        │
│ • traditional       │
└─────┬───────────────┘
      ↓
选择安装方式
  ↓
安装pre-commit工具
  ↓
配置文件处理
  ↓
┌─────────────────────┐
│ 现有配置存在？       │
└────┬────────────────┘
     │ Yes → 智能合并/覆盖/跳过
     │ No → 直接复制
     ↓
安装Git hooks
  ↓
初始验证
  ↓
┌─────────────────┐
│ 验证成功？       │
└────┬────────────┘
     │ Yes → 清理旧备份 → 完成
     │ No → 自动回滚 → 错误报告
```

## 使用示例

### 为新项目部署

```bash
# 进入你的项目目录
cd /path/to/your/new/project

# 初始化Git（如果还没有）
git init

# 运行部署脚本
/path/to/pre-commit-starter/setup_precommit.sh
```

### 为现有项目部署

```bash
# 直接指定项目路径
/path/to/pre-commit-starter/setup_precommit.sh /path/to/existing/project
```

## 部署后使用

部署完成后，pre-commit会在每次git commit时自动运行：

```bash
# 正常提交流程
git add .
git commit -m "your commit message"  # 自动运行检查和修复

# 手动运行检查
pre-commit run --all-files

# 更新工具版本
pre-commit autoupdate

# 紧急情况跳过检查（不推荐）
git commit --no-verify -m "emergency commit"
```

## 支持的语言和工具

| 语言/文件类型 | 检查工具 | 功能 |
|---------------|----------|------|
| Python | black, flake8, mypy, bandit | 格式化、语法检查、类型检查、安全扫描 |
| C/C++ | clang-format | 代码格式化 |
| Shell | shellcheck | 语法检查和最佳实践 |
| Markdown | markdownlint-cli2-fix | 格式检查和自动修复 |
| YAML/JSON | check-yaml, check-json | 语法验证 |
| CMake | cmake-format | 格式化 |
| 通用 | trailing-whitespace, mixed-line-ending | 空白字符处理 |

## 最佳实践 (v2.0)

### 1. 部署前准备

```bash
# 1. 先运行Dry-run验证
./setup_precommit_smart.sh --dry-run /path/to/project

# 2. 检查验证报告
# - Python版本是否兼容
# - 是否有依赖冲突
# - UV环境类型识别是否正确

# 3. 如有问题，先解决再部署
```

### 2. 选择合适的部署脚本

| 场景 | 推荐脚本 | 原因 |
|-----|---------|------|
| 新项目（UV环境） | `setup_precommit_smart.sh` | 自动检测UV，获得性能提升 |
| 新项目（传统环境） | `setup_precommit.sh` | 简单直接，无需UV依赖 |
| 现有项目（有自定义配置） | `setup_precommit_smart.sh` | 智能合并，保留自定义规则 |
| 快速测试 | `setup_precommit.sh --dry-run` | 快速验证，不修改文件 |

### 3. UV环境部署工作流

#### 新UV项目启动

```bash
# 1. 创建UV项目
uv init my-project
cd my-project

# 2. Dry-run验证
/path/to/pre-commit-starter/setup_precommit_smart.sh --dry-run .

# 3. 正式部署
/path/to/pre-commit-starter/setup_precommit_smart.sh .

# 4. （可选）分析PyProject.toml集成
python3 /path/to/pre-commit-starter/analyze_pyproject_precommit.py .

# 5. 按建议添加依赖
uv add --dev pre-commit black flake8 mypy
```

#### 现有项目迁移到UV

```bash
# 1. 检查当前环境
./detect_uv_environment.sh /path/to/existing-project

# 2. Dry-run验证兼容性
./setup_precommit_smart.sh --dry-run /path/to/existing-project

# 3. 智能部署（选择合并选项1）
./setup_precommit_smart.sh /path/to/existing-project
# 选择: 1) 智能合并

# 4. 验证部署结果
cd /path/to/existing-project
pre-commit run --all-files
```

### 4. 配置合并策略选择

| 情况 | 推荐选项 | 理由 |
|-----|---------|------|
| 有重要的自定义hooks | **1) 智能合并** | 保留所有自定义配置 |
| 配置文件有问题 | **2) 完全覆盖** | 重置为标准配置 |
| 只想更新其他文件 | **3) 跳过部署** | 不修改现有配置 |
| 不确定 | **1) 智能合并** | 最安全的选择 |

### 5. 备份管理建议

```bash
# 查看所有备份
ls -lht .pre-commit-config.yaml.backup.* | head -5

# 手动恢复特定备份
cp .pre-commit-config.yaml.backup.20251023_143052 .pre-commit-config.yaml

# 清理旧备份（保留最近3个）
ls -t .pre-commit-config.yaml.backup.* | tail -n +4 | xargs rm -f

# 查看备份内容
cat .pre-commit-config.yaml.backup.20251023_143052
```

### 6. 性能优化建议

**UV环境**：
- ✅ 使用`setup_precommit_smart.sh`获得10-100倍性能提升
- ✅ 考虑使用UV优化配置（`.pre-commit-config-uv.yaml`）
- ✅ 利用UV缓存机制加速重复安装

**传统环境**：
- ✅ 首次安装后tools会缓存，后续更快
- ✅ 使用`pre-commit install --install-hooks`一次性安装所有hooks
- ✅ 定期运行`pre-commit autoupdate`更新工具版本

### 7. 环境验证流程

```bash
# 1. 检查UV环境类型
./detect_uv_environment.sh .

# 2. 详细环境分析
python3 analyze_uv_environment.py . --json | python3 -m json.tool

# 3. PyProject.toml集成检查
python3 analyze_pyproject_precommit.py .

# 4. 运行pre-commit测试
pre-commit run --all-files

# 5. 查看已安装的hooks
pre-commit run --list
```

### 8. 团队协作建议

**推荐实践**：
1. **统一使用智能部署**：使用`setup_precommit_smart.sh`确保一致性
2. **提交备份到版本控制**：将`.pre-commit-config.yaml.backup.*`加入`.gitignore`
3. **文档化自定义规则**：在项目README中说明为何保留特定工具版本
4. **定期更新**：每月运行`pre-commit autoupdate`同步工具版本
5. **新成员入职**：确保运行`pre-commit install`安装hooks

### 9. 故障恢复预案

```bash
# 方案1: 使用自动回滚（如果部署失败）
# 脚本会自动恢复最近的备份

# 方案2: 手动恢复备份
cp .pre-commit-config.yaml.backup.$(ls -t .pre-commit-config.yaml.backup.* | head -1 | cut -d'.' -f4-) .pre-commit-config.yaml

# 方案3: 重新部署（使用完全覆盖）
./setup_precommit_smart.sh --force .

# 方案4: 清理并重装
pre-commit clean
pre-commit install --install-hooks
```

---

## 故障排除

### 常见问题

1. **权限错误**

   ```bash
   chmod +x setup_precommit.sh
   ```

2. **Python环境问题**

   ```bash
   # 确保Python 3和pip可用
   python3 --version
   pip3 --version
   ```

3. **配置冲突**

   ```bash
   # 使用--force强制覆盖
   ./bin/setup_precommit.sh --force
   ```

4. **UV未安装**（v2.0）

   ```bash
   # macOS/Linux 安装
   curl -LsSf https://astral.sh/uv/install.sh | sh

   # 或使用pip
   pip install uv

   # 验证安装
   uv --version
   ```

5. **UV环境检测失败**（v2.0）

   ```bash
   # 使用环境检测工具
   ./detect_uv_environment.sh .

   # 检查输出，确认项目UV环境类型
   # 如果检测不正确，可以强制指定：
   ./setup_precommit_smart.sh --use-uv .    # 强制使用UV
   ./setup_precommit_smart.sh --no-uv .     # 强制使用pip
   ```

6. **智能部署选择错误环境**（v2.0）

   ```bash
   # 先运行dry-run验证环境识别
   ./setup_precommit_smart.sh --dry-run .

   # 查看环境类型识别结果
   # 如果需要，使用强制选项
   ```

7. **PyProject.toml合并问题**（v2.0）

   ```bash
   # 分析合并建议
   python3 analyze_pyproject_precommit.py .

   # 手动合并（安全）
   # 1. 查看分析输出
   # 2. 按建议手动编辑pyproject.toml
   # 3. 运行验证

   # 如果备份存在问题，恢复
   ls -lt .pre-commit-config.yaml.backup.*
   cp .pre-commit-config.yaml.backup.YYYYMMDD_HHMMSS .pre-commit-config.yaml
   ```

### 验证部署

```bash
# 检查配置文件
ls -la .pre-commit-config.yaml .markdownlint.yaml

# 检查hooks安装
pre-commit --version
ls .git/hooks/

# 运行测试
pre-commit run --all-files
```

## 维护

* 定期更新源仓库的配置
* 运行`pre-commit autoupdate`更新工具版本
* 根据项目需求调整配置规则
* 定期清理旧备份文件（保留最近5个）

## 相关资源

**项目文档**：
- [USAGE.md](./USAGE.md) - 详细使用指南
- [TROUBLESHOOTING.md](./TROUBLESHOOTING.md) - 故障排除指南
- [FILE_STANDARDS.md](./FILE_STANDARDS.md) - 文件标准规范
- [PLANNING.md](./PLANNING.md) - 技术规划文档

**工具文档**：
- [UV官方文档](https://docs.astral.sh/uv/) - UV包管理器指南
- [Pre-commit官方文档](https://pre-commit.com/) - Pre-commit框架文档
- [Python包管理最佳实践](https://packaging.python.org/)

**UV集成工具**：
- `detect_uv_environment.sh` - UV环境检测脚本
- `analyze_uv_environment.py` - UV环境详细分析工具
- `analyze_pyproject_precommit.py` - PyProject.toml集成分析工具
- `.pre-commit-config-uv.yaml` - UV优化配置模板

## 技术支持

如遇问题，请检查：

1. Python环境是否正确安装（3.7-3.12）
2. 目标目录是否为Git仓库
3. 网络连接是否正常（用于下载工具）
4. 配置文件格式是否正确
5. UV环境配置是否正确（如使用smart脚本）

**获取帮助**：
1. 运行Dry-run模式诊断问题
2. 查看详细错误信息和建议
3. 参考TROUBLESHOOTING.md故障排除指南
4. 使用环境检测工具验证配置

---

**版本历史**：
- v2.0.0-beta: 添加UV集成、Dry-run模式、智能部署 (2025-10-24)
- v1.0.0: 基础部署功能和配置合并 (2025-10-23)

*此工具基于企业级pre-commit配置，确保代码质量的同时提供最佳的开发体验。*
