# Pre-commit Hook 一键部署工具

## 简介

此工具可以将当前仓库的pre-commit配置快速部署到其他项目，帮助其他项目快速建立代码质量检查流程。

## 使用方法

### 基本用法

```bash
# 在当前目录部署
./setup_precommit.sh

# 在指定目录部署
./setup_precommit.sh /path/to/your/project

# 强制覆盖现有配置
./setup_precommit.sh --force /path/to/your/project

# 跳过pre-commit工具安装
./setup_precommit.sh --skip-install /path/to/your/project
```

### 参数说明

* `-h, --help`: 显示帮助信息
* `-d, --dry-run`: 零风险部署验证（不修改任何文件）
* `-f, --force`: 强制覆盖现有配置文件
* `-s, --skip-install`: 跳过pre-commit工具安装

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
./setup_precommit.sh /path/to/existing/project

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
./setup_precommit.sh --force /path/to/project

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

1. **前置条件检查**
   * 检查目标目录是否存在
   * 验证源配置文件可用性
   * 确认Python和pip环境

2. **安装pre-commit工具**（可选）
   * 自动检测是否已安装
   * 如未安装则自动安装

3. **复制配置文件**
   * 复制.pre-commit-config.yaml
   * 复制.markdownlint.yaml（如果存在）
   * 支持交互式覆盖确认

4. **安装hooks**
   * 在目标项目中安装pre-commit hooks
   * 配置Git提交时自动运行

5. **初始验证**
   * 运行快速检查验证配置可用性
   * 显示使用指南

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
   ./setup_precommit.sh --force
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

## 技术支持

如遇问题，请检查：

1. Python环境是否正确安装
2. 目标目录是否为Git仓库
3. 网络连接是否正常（用于下载工具）
4. 配置文件格式是否正确

---

*此工具基于企业级pre-commit配置，确保代码质量的同时提供最佳的开发体验。*
