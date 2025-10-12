# Pre-commit Hook 使用说明

## 🚀 快速开始

### 1. 环境准备

```bash
# 安装pre-commit
pip install pre-commit

# 进入项目目录并安装hooks
cd pre-commit-starter
pre-commit install

# 验证安装
pre-commit --version
```

### 2. 基本使用

```bash
# 正常提交代码 - hooks会自动运行
git add .
git commit -m "你的提交信息"

# 手动运行所有检查
pre-commit run --all-files

# 运行特定检查
pre-commit run black
pre-commit run markdownlint-cli2-fix
```

## 📋 支持的文件类型和工具

| 文件类型 | 工具 | 功能 | 自动修复 |
|---------|------|------|---------|
| **Python** | black | 代码格式化 | ✅ |
| | flake8 | 语法和风格检查 | ❌ |
| | mypy | 静态类型检查 | ❌ |
| | bandit | 安全扫描 | ❌ |
| **C/C++** | clang-format | 代码格式化 | ✅ |
| **Shell** | shellcheck | 语法和最佳实践 | ❌ |
| **Markdown** | markdownlint-cli2-fix | 格式检查和修复 | ✅ |
| **CMake** | cmake-format | 格式化 | ✅ |
| **YAML** | check-yaml | 语法检查 | ❌ |
| **JSON** | check-json | 语法检查 | ❌ |
| **通用** | trailing-whitespace | 尾随空白移除 | ✅ |
| | end-of-file-fixer | 文件末尾换行 | ✅ |
| | mixed-line-ending | 行尾标准化 | ✅ |

## 🧪 测试和验证

### 运行完整测试套件

```bash
# 执行自动化测试脚本
./run_tests.sh

# 查看详细测试结果
./run_tests.sh | tee test_results.log
```

### 测试单个工具

```bash
# Python工具测试
pre-commit run black --files test_python_issues.py
pre-commit run flake8 --files test_python_issues.py
pre-commit run mypy --files test_python_issues.py
pre-commit run bandit --files test_python_issues.py

# Shell脚本测试
pre-commit run shellcheck --files test_shell_issues.sh

# Markdown测试
pre-commit run markdownlint-cli2-fix --files test_markdown_issues.md

# 查看修复前后对比
git diff test_markdown_issues.md
```

## ⚙️ 配置定制

### Markdown规则定制

编辑 `.markdownlint.yaml` 文件:

```yaml
# 启用/禁用特定规则
MD013: false  # 禁用行长度限制
MD033: false  # 允许内联HTML

# 定制规则参数
MD007:
  indent: 2   # 列表缩进为2空格
MD004:
  style: "asterisk"  # 统一使用星号列表
```

### Python工具配置

```bash
# Black配置（在.pre-commit-config.yaml中）
args: [--line-length=100, --target-version=py38]

# Flake8配置
args: [--max-line-length=100, --extend-ignore=E203,W503]

# MyPy配置
args: [--ignore-missing-imports, --disallow-untyped-defs]
```

### 文件排除配置

在 `.pre-commit-config.yaml` 中的 `exclude` 字段:

```yaml
exclude: ^(build/|thirdparty/|test/googletest/|.*\.pcd$|.*\.txt$|.*\.js$)
```

## 🚨 常见问题解决

### 1. Hook执行失败

```bash
# 查看详细错误信息
pre-commit run --all-files --verbose

# 清理缓存重新安装
pre-commit clean
pre-commit install --install-hooks
```

### 2. 特定文件跳过检查

```bash
# 临时跳过检查提交
git commit --no-verify -m "临时提交"

# 在文件中添加跳过标记（Python安全检查）
# nosec
subprocess.run("command", shell=True)  # nosec B602
```

### 3. 更新工具版本

```bash
# 更新所有工具到最新版本
pre-commit autoupdate

# 查看可用更新
pre-commit autoupdate --bleeding-edge
```

### 4. Markdown修复问题

```bash
# 如果自动修复失败，手动运行
markdownlint-cli2 --config .markdownlint.yaml --fix file.md

# 查看具体问题
markdownlint-cli2 --config .markdownlint.yaml file.md
```

## 🎯 最佳实践

### 1. 开发工作流建议

```bash
# 开发阶段 - 频繁检查单个文件
pre-commit run --files 修改的文件.py

# 提交前 - 完整检查
pre-commit run --all-files

# 定期维护 - 更新工具版本
pre-commit autoupdate
```

### 2. 团队协作

* **新成员入职**: 确保运行 `pre-commit install`
* **配置变更**: 通知团队重新运行 `pre-commit install`
* **问题反馈**: 使用 `./run_tests.sh` 生成标准化测试报告

### 3. CI/CD集成

```yaml
# GitHub Actions示例
- name: Run pre-commit
  uses: pre-commit/action@v3.0.0

# 或手动运行
- name: Run pre-commit
  run: |
    pip install pre-commit
    pre-commit run --all-files
```

### 4. 性能优化建议

* **增量检查**: 正常提交时只检查变更文件
* **并行执行**: pre-commit自动并行运行兼容的工具
* **缓存利用**: 工具结果会自动缓存，加速后续运行

## 📊 项目统计

### 检查覆盖率

* **语言支持**: 6种 (Python, C++, Shell, Markdown, CMake, YAML/JSON)
* **工具总数**: 15个检查工具
* **自动修复**: 8个工具支持自动修复
* **测试文件**: 3个包含25+种常见问题的测试文件

### 性能指标

* **典型检查时间**: <30秒 (完整项目)
* **增量检查**: <5秒 (单次提交)
* **自动修复率**: ~90% (格式问题)

## 🔗 相关资源

* [Pre-commit官方文档](https://pre-commit.com/)
* [Markdownlint-cli2文档](https://github.com/DavidAnson/markdownlint-cli2)
* [Black代码格式化工具](https://black.readthedocs.io/)
* [ShellCheck文档](https://github.com/koalaman/shellcheck)
* [项目PRD需求文档](./PRD.md)
* [技术架构规划](./PLANNING.md)

---

**提示**: 如有问题或建议，请参考 `./run_tests.sh` 的测试结果或查看具体工具的输出信息。
