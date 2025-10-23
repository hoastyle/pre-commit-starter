# TROUBLESHOOTING.md - Pre-commit Starter 故障排除指南

**创建日期**: 2025-10-23
**最后更新**: 2025-10-23
**版本**: v1.0 (v2.0-alpha)

---

## 📖 使用本指南

本文档提供 Pre-commit Starter 项目的常见问题诊断和解决方案。

**快速查找**:
- [Python 版本兼容性问题](#1-python-版本兼容性问题)
- [依赖冲突（Flask 等）](#2-依赖冲突flask-等)
- [Dry-run 和部署问题](#3-dry-run-和部署问题)
- [工具版本冲突](#4-工具版本冲突)
- [配置文件错误](#5-配置文件错误)
- [Hook 安装失败](#6-hook-安装失败)

**快速诊断流程**:
```bash
# 1. 先运行 dry-run 模式进行诊断
./setup_precommit.sh --dry-run /path/to/project

# 2. 查看详细的兼容性报告
# 报告会显示 Python 版本、工具兼容性、依赖冲突等

# 3. 根据报告中的警告和错误，查阅本文档相应章节
```

---

## 🔍 常见问题分类

### 1. Python 版本兼容性问题

#### 问题 1.1: Python 3.7 与新版工具不兼容

**症状**:
```
ERROR: Package 'black' requires a different Python: 3.7.x not in '>=3.8'
ERROR: Package 'mypy' requires a different Python: 3.7.x not in '>=3.8'
```

**根本原因**:
- Black 24.0+ 和 MyPy 1.0+ 需要 Python 3.8+
- Python 3.7 已不再被最新版本的工具支持

**解决方案**:

**选项 A: 升级 Python（推荐）**
```bash
# 使用 pyenv 安装 Python 3.8+
pyenv install 3.8.18
pyenv local 3.8.18

# 或使用系统包管理器
# Ubuntu/Debian
sudo apt install python3.8

# macOS
brew install python@3.8
```

**选项 B: 使用降级工具版本**

参考 `compatibility-config.yaml` 中的版本建议:
- Black: 22.3.0 (而非 23.12.1)
- MyPy: 0.991 (而非 1.8.0)
- Flake8: 5.0.4 (而非 6.1.0)

手动修改 `.pre-commit-config.yaml`:
```yaml
repos:
  - repo: https://github.com/psf/black
    rev: 22.3.0  # 降级版本
    hooks:
      - id: black
```

**验证修复**:
```bash
./setup_precommit.sh --dry-run /path/to/project
# 应该显示 "✅ 环境兼容性检查通过"
```

#### 问题 1.2: Python 版本检测错误

**症状**:
```
⚠️ 未测试的Python版本，可能存在兼容性问题
```

**根本原因**:
- 使用了非标准 Python 版本（如 3.13-dev）
- 或环境变量设置问题

**解决方案**:
```bash
# 检查 Python 版本
python3 --version

# 确认使用标准版本（3.7-3.12）
which python3

# 如果使用虚拟环境，确保正确激活
source venv/bin/activate  # Linux/macOS
# 或
venv\Scripts\activate     # Windows
```

---

### 2. 依赖冲突（Flask 等）

#### 问题 2.1: Flask 版本与 Python 不兼容

**症状**:
```
⚠️ Flask 2.0+ 与 Python 3.6 兼容性未验证
```

**根本原因**:
不同 Flask 版本支持不同 Python 范围:
- Flask 1.x: Python 3.6+
- Flask 2.x: Python 3.7+
- Flask 3.x: Python 3.8+

**解决方案**:

**检查当前环境**:
```bash
python3 -c "import flask; print(flask.__version__)"
python3 --version
```

**版本对应表**:
| Flask 版本 | 最低 Python | 推荐 Python |
|-----------|-----------|-----------|
| 1.0-1.1 | 3.6 | 3.7+ |
| 2.0-2.3 | 3.7 | 3.8+ |
| 3.0+ | 3.8 | 3.10+ |

**升级 Python 或降级 Flask**:
```bash
# 升级 Python（推荐）
pyenv install 3.10.13
pyenv local 3.10.13

# 或降级 Flask
pip install 'Flask<3.0' 'Flask>=2.0'
```

#### 问题 2.2: 其他依赖冲突

**症状**:
```
ERROR: pip's dependency resolver does not currently take into account all the packages that are installed.
```

**诊断步骤**:
```bash
# 检查依赖树
pip list
pip check

# 查看冲突详情
pip install pipdeptree
pipdeptree --warn conflict
```

**解决方案**:
```bash
# 创建清洁的虚拟环境
python3 -m venv venv-clean
source venv-clean/bin/activate
pip install --upgrade pip

# 重新安装依赖
pip install pre-commit
```

---

### 3. Dry-run 和部署问题

#### 问题 3.1: Dry-run 模式验证失败

**症状**:
```
❌ Dry-run失败: 缺少必要工具
```

**根本原因**:
系统缺少 Python、pip、git 等必要工具

**解决方案**:
```bash
# 检查必要工具
which python3  # 应返回路径
which pip      # 或 pip3
which git

# 安装缺失工具（Ubuntu/Debian）
sudo apt update
sudo apt install python3 python3-pip git

# macOS
brew install python git
```

#### 问题 3.2: 配置文件语法验证失败

**症状**:
```
❌ .pre-commit-config.yaml 语法错误
```

**诊断**:
```bash
# 使用 Python 验证 YAML 语法
python3 -c "import yaml; yaml.safe_load(open('.pre-commit-config.yaml'))"

# 或使用 pre-commit 验证
pre-commit validate-config
```

**常见语法错误**:
```yaml
# ❌ 错误：缩进不正确
repos:
- repo: https://github.com/psf/black
  rev: 23.12.1
   hooks:  # 缩进错误
      - id: black

# ✅ 正确：缩进一致
repos:
  - repo: https://github.com/psf/black
    rev: 23.12.1
    hooks:
      - id: black
```

#### 问题 3.3: Git stash 失败

**症状**:
```
error: cannot stash: working directory is not clean
```

**解决方案**:
```bash
# 检查 Git 状态
git status

# 如果有未跟踪的文件，先添加
git add -A

# 或清理工作区
git stash --include-untracked
```

---

### 4. 工具版本冲突

#### 问题 4.1: Pre-commit 版本过旧

**症状**:
```
error: unknown option `--config`
```

**解决方案**:
```bash
# 检查版本
pre-commit --version

# 升级到最新版本
pip install --upgrade pre-commit

# 或使用特定版本
pip install 'pre-commit>=3.0.0'
```

#### 问题 4.2: Hook 版本冲突

**症状**:
```
An unexpected error has occurred: CalledProcessError
```

**诊断**:
```bash
# 清理 pre-commit 缓存
pre-commit clean

# 重新安装 hooks
pre-commit install --install-hooks

# 使用最新版本
pre-commit autoupdate
```

**手动更新工具版本**:
```bash
# 编辑 .pre-commit-config.yaml
# 更新 rev 字段为最新稳定版本

# 例如：
repos:
  - repo: https://github.com/psf/black
    rev: 24.10.0  # 更新到最新版本
    hooks:
      - id: black
```

---

### 5. 配置文件错误

#### 问题 5.1: 排除规则不生效

**症状**:
Pre-commit 检查了不应该检查的文件（如 `build/`、`thirdparty/`）

**解决方案**:

**检查排除规则**:
```yaml
# .pre-commit-config.yaml 中添加或修改 exclude
exclude: '^(build/|thirdparty/|test/googletest/|.*\.pcd$|.*\.txt$)'
```

**测试排除规则**:
```bash
# 查看将被检查的文件
pre-commit run --all-files --verbose

# 验证特定文件是否被排除
pre-commit run --files build/somefile.py
# 应该显示 "Skipped"
```

#### 问题 5.2: Markdownlint 配置冲突

**症状**:
```
[ERROR] .markdownlint.yaml: unknown rule MD999
```

**解决方案**:
```bash
# 验证 .markdownlint.yaml 语法
cat .markdownlint.yaml

# 标准配置示例
cat > .markdownlint.yaml << 'EOF'
# Markdownlint 配置
default: true
MD013: false  # 禁用行长度限制
MD033: false  # 允许内联 HTML
EOF
```

---

### 6. Hook 安装失败

#### 问题 6.1: Pre-commit install 失败

**症状**:
```
error: pathspec '.git/hooks/pre-commit' did not match any file(s)
```

**根本原因**:
- 不在 Git 仓库中
- 或 Git 仓库初始化不完整

**解决方案**:
```bash
# 检查是否为 Git 仓库
ls -la .git

# 如果不是，初始化 Git
git init

# 重新安装 hooks
pre-commit install
```

#### 问题 6.2: Hook 权限问题

**症状**:
```
permission denied: .git/hooks/pre-commit
```

**解决方案**:
```bash
# 修复权限
chmod +x .git/hooks/pre-commit

# 或重新安装
pre-commit uninstall
pre-commit install
```

#### 问题 6.3: Hook 执行失败

**症状**:
```
[ERROR] An unexpected error has occurred
```

**诊断步骤**:
```bash
# 手动运行 hook 查看详细错误
pre-commit run --all-files --verbose

# 检查特定 hook
pre-commit run black --all-files --verbose

# 查看日志
cat ~/.cache/pre-commit/pre-commit.log
```

**常见原因和解决**:
```bash
# 1. Python 环境问题
which python3
python3 --version

# 2. 网络问题（无法下载 hooks）
# 使用镜像或代理
export HTTP_PROXY=http://proxy.example.com:8080
pre-commit install --install-hooks

# 3. 磁盘空间不足
df -h ~/.cache/pre-commit
# 清理缓存
pre-commit clean
```

---

## 🛠️ 调试技巧和最佳实践

### 通用诊断步骤

**1. 使用 Dry-run 模式**:
```bash
# 最推荐的诊断方式
./setup_precommit.sh --dry-run /path/to/project

# 会显示：
# - Python 版本检测
# - 工具兼容性评估
# - 依赖冲突检查
# - 环境检测报告
```

**2. 启用详细输出**:
```bash
# Pre-commit 详细模式
pre-commit run --all-files --verbose

# 查看具体失败的文件
pre-commit run --files path/to/file.py --verbose
```

**3. 检查环境信息**:
```bash
# Python 信息
python3 --version
which python3
python3 -m site

# Pip 信息
pip --version
pip list | grep pre-commit

# Git 信息
git --version
git config --list
```

### 最佳实践

**部署前**:
1. ✅ 始终先运行 `--dry-run` 验证
2. ✅ 在虚拟环境中测试
3. ✅ 备份现有配置（如果有）

**遇到问题时**:
1. 🔍 查看完整错误消息（不要忽略警告）
2. 🔍 检查 Python 和依赖版本
3. 🔍 使用 `--verbose` 获取详细信息
4. 🔍 查阅本故障排除指南

**日常使用**:
1. 📝 定期运行 `pre-commit autoupdate`
2. 📝 清理缓存：`pre-commit clean`
3. 📝 保持 Python 和工具版本更新

---

## 📚 常见错误速查表

| 错误消息关键字 | 可能原因 | 快速解决 | 详细章节 |
|-------------|---------|---------|---------|
| `requires a different Python` | Python 版本不兼容 | 升级 Python 或降级工具 | [1.1](#问题-11-python-37-与新版工具不兼容) |
| `Flask ... not in` | Flask 依赖冲突 | 检查 Flask 版本对应表 | [2.1](#问题-21-flask-版本与-python-不兼容) |
| `Dry-run失败` | 缺少必要工具 | 安装 Python/pip/git | [3.1](#问题-31-dry-run-模式验证失败) |
| `语法错误` | YAML 格式问题 | 检查缩进和引号 | [3.2](#问题-32-配置文件语法验证失败) |
| `unknown option` | Pre-commit 版本过旧 | `pip install --upgrade pre-commit` | [4.1](#问题-41-pre-commit-版本过旧) |
| `CalledProcessError` | Hook 版本冲突 | `pre-commit clean && autoupdate` | [4.2](#问题-42-hook-版本冲突) |
| `排除规则不生效` | exclude 配置错误 | 检查正则表达式 | [5.1](#问题-51-排除规则不生效) |
| `permission denied` | 权限问题 | `chmod +x .git/hooks/*` | [6.2](#问题-62-hook-权限问题) |

---

## 🆘 获取帮助

### 自助资源

1. **项目文档**:
   - [README.md](./README.md) - 项目概述和快速开始
   - [PLANNING.md](./PLANNING.md) - 架构设计和技术规划
   - [TASK.md](./TASK.md) - 任务追踪和开发进度

2. **在线资源**:
   - [Pre-commit 官方文档](https://pre-commit.com/)
   - [compatibility-config.yaml](./compatibility-config.yaml) - 版本兼容性配置

3. **诊断工具**:
   ```bash
   # 运行综合诊断
   ./setup_precommit.sh --dry-run .

   # 查看兼容性报告
   cat compatibility-config.yaml
   ```

### 仍然无法解决？

**收集信息**:
```bash
# 创建诊断报告
cat > debug-info.txt << EOF
# 环境信息
Python: $(python3 --version)
Pre-commit: $(pre-commit --version 2>&1)
Git: $(git --version)
OS: $(uname -a)

# 错误信息
$(pre-commit run --all-files --verbose 2>&1 | head -50)

# 配置验证
$(python3 -c "import yaml; yaml.safe_load(open('.pre-commit-config.yaml'))" 2>&1)
EOF

cat debug-info.txt
```

**提交 Issue**:
- 提供 `debug-info.txt` 内容
- 描述复现步骤
- 附上完整错误消息

---

**文档维护**:
- 遇到新问题并解决后，请考虑提交 PR 更新本文档
- 帮助其他用户避免相同问题

**最后更新**: 2025-10-23
**下次回顾**: 2025-10-30
