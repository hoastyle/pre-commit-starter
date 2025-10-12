# PLANNING.md

**创建日期**: 2025-01-10
**最后更新**: 2025-10-12
**项目版本**: v1.0.0

## 项目概述

### 项目目标（基于PRD.md）

pre-commit-starter是一个功能完整的pre-commit启动器，帮助其他项目快速建立企业级代码质量检查体系。项目严格按照PRD.md的第一优先级需求进行设计，支持增量文件检查和智能排除规则，实现多语言代码质量自动化检查、格式化和修复功能。

### 核心功能特性

* **多语言支持**: C/C++、Python、Shell脚本、CMake、Markdown、YAML、JSON
* **自动化修复**: 尾随空白、行尾标准化、代码格式化
* **分层检查**: 6层性能优化的检查架构
* **智能排除**: 第三方库和指定文件类型的排除规则
* **安全扫描**: Python代码安全检查、Shell脚本最佳实践验证

### 目标用户

* C++/Python混合项目开发团队
* 需要严格代码质量控制的企业项目
* 多语言代码库的持续集成环境

### 成功标准

1. **功能完整性**: 覆盖PRD.md定义的所有语言和文件类型检查
2. **性能表现**: 增量检查，快速反馈（<30秒典型提交）
3. **修复率**: 90%以上格式问题自动修复
4. **排除准确性**: 100%按PRD要求排除第三方库和指定文件类型

## 系统架构

### 核心架构设计

```text
pre-commit-starter/
├── .pre-commit-config.yaml    # 核心配置文件（6层架构）
├── PRD.md                     # 需求文档（只读参考）
├── PLANNING.md               # 本技术规划文档
├── test_python_issues.py     # Python问题测试文件
├── test_shell_issues.sh      # Shell问题测试文件
└── CLAUDE.md                 # AI助手指导文档
```

### 6层检查架构

**设计原则**: 性能优先、自动修复、分层检查

1. **第一层 - 基础格式化** (最快，自动修复)
   * 尾随空白移除 (trailing-whitespace)
   * 文件末尾换行 (end-of-file-fixer)
   * 行尾标准化为Unix LF (mixed-line-ending)
   * YAML/JSON语法验证
   * 大文件检查、合并冲突检测

2. **第二层 - 代码格式化** (自动修复)
   * C++: clang-format (使用项目.clang-format文件)
   * Python: black (100字符行长，Python 3.8+)

3. **第三层 - Python代码质量**
   * flake8: 语法和风格检查
   * mypy: 静态类型检查
   * bandit: 安全漏洞扫描

4. **第四层 - Shell脚本检查**
   * shellcheck: 语法检查和最佳实践

5. **第五层 - 专用文件格式化**
   * cmake-format: CMake文件格式化
   * markdownlint: Markdown格式检查

6. **第六层 - 项目特定检查**
   * C++头文件保护检查
   * 项目文件结构验证

### 文件排除策略

**智能排除规则**（严格按照PRD.md）:

```regex
^(build/|thirdparty/|test/googletest/|test/GtestSample/|test/GtestExample/|jquery-easyui-1.7.0/|cmake-build-debug/|cmake-build-release/|third_party/|external/|vendor/|\.cache/|.*\.pcd$|.*\.txt$|.*\.js$)
```

## 技术栈

### 核心工具链

* **pre-commit**: 3.0.0+ (Hook管理框架)
* **Python工具**:
  * black 23.12.1 (代码格式化)
  * flake8 6.1.0 (语法检查)
  * mypy 1.8.0 (类型检查)
  * bandit 1.7.5 (安全扫描)
* **C++工具**:
  * clang-format v16.0.6 (代码格式化)
* **Shell工具**:
  * shellcheck v0.9.0.6 (脚本检查)
* **专用工具**:
  * cmake-format v0.6.13
  * markdownlint v0.39.0

### 运行环境

* **Python**: 3.8+ (默认)
* **Git**: 支持pre-commit和pre-push hooks
* **操作系统**: Linux/macOS/Windows (跨平台)

## 开发工作流

### 环境设置

```bash
# 1. 安装pre-commit框架
pip install pre-commit

# 2. 安装项目hooks
pre-commit install

# 3. 验证安装
pre-commit --version
```

### 日常开发流程

```bash
# 开发阶段
git add <修改的文件>

# 自动运行pre-commit检查（commit时自动触发）
git commit -m "提交信息"

# 手动运行所有检查
pre-commit run --all-files

# 运行特定检查
pre-commit run black --all-files
```

### 测试流程

```bash
# 测试Python问题检测
pre-commit run --files test_python_issues.py

# 测试Shell问题检测
pre-commit run --files test_shell_issues.sh

# 完整测试套件
pre-commit run --all-files
```

### 维护更新

```bash
# 更新hook版本
pre-commit autoupdate

# 清理缓存
pre-commit clean

# 重新安装
pre-commit install --install-hooks
```

## 代码质量标准

### Python代码标准

* **格式化**: Black，100字符行长，目标Python 3.8+
* **语法检查**: Flake8，扩展忽略E203,W503
* **类型检查**: MyPy，禁止未类型化函数定义
* **安全检查**: Bandit，排除tests/目录
* **导入规范**: flake8-import-order检查导入顺序

### C++代码标准

* **格式化**: 使用项目.clang-format文件（如存在）
* **头文件保护**: 强制`#pragma once`或include guards
* **命名空间**: 头文件中禁止`using namespace std`
* **文件结构**: 遵循src/、include/、test/目录规范

### Shell脚本标准

* **语法检查**: ShellCheck警告级别
* **最佳实践**: 启用外部源检查
* **安全实践**: 避免`eval`、正确引用变量

### 通用标准

* **行尾**: 统一使用Unix LF
* **尾随空白**: 零容忍，自动移除
* **文件大小**: 最大1MB限制
* **编码**: UTF-8（Python文件明确声明）

## 测试策略

### 测试文件设计

* **test_python_issues.py**: 包含10种典型Python代码问题
  * 行长度超限、缺少类型注解、安全问题、格式问题等
* **test_shell_issues.sh**: 包含8种Shell脚本问题
  * 未引用变量、不安全cd、eval使用等

### 测试验证方法

```bash
# 问题检测测试
pre-commit run --files test_python_issues.py test_shell_issues.sh

# 修复功能测试
black test_python_issues.py
shellcheck test_shell_issues.sh

# 全量回归测试
pre-commit run --all-files
```

### 覆盖率要求

* **工具覆盖**: 所有PRD要求的检查工具100%配置
* **语言覆盖**: C/C++、Python、Shell、CMake、Markdown、YAML、JSON
* **排除验证**: 所有PRD指定的目录和文件类型正确排除

## 安全指导原则

### Python安全扫描

* **Bandit配置**: 扫描常见安全漏洞
* **排除策略**: 测试文件排除，专注生产代码
* **漏洞类别**: SQL注入、命令注入、硬编码密码等

### Shell脚本安全

* **ShellCheck规则**: 检测命令注入风险
* **最佳实践**: 变量引用、路径验证
* **权限控制**: 可执行文件shebang验证

### 通用安全措施

* **大文件控制**: 防止意外提交敏感大文件
* **合并冲突**: 自动检测未解决冲突
* **权限验证**: 可执行文件权限检查

## 性能优化

### 检查性能目标

* **增量检查**: 仅检查变更文件
* **并行执行**: 工具间并行运行
* **缓存机制**: pre-commit内置缓存
* **快速失败**: `fail_fast: false`确保完整检查

### 性能监控

```bash
# 性能分析
time pre-commit run --all-files

# 单工具性能
time pre-commit run black --all-files
```

### 优化策略

* **分层设计**: 快速检查优先执行
* **智能排除**: 减少不必要的文件处理
* **工具版本**: 使用性能优化的最新稳定版本

## PRD合规性检查清单

### ✅ 第一优先级需求完成状态

#### 语言支持

* [x] **C/C++验证**: clang-format格式化，使用现有.clang-format文件
* [x] **Python验证**: black格式化 + flake8语法 + mypy类型 + bandit安全
* [x] **Shell脚本验证**: shellcheck语法和最佳实践检查
* [x] **CMake文件验证**: cmake-format格式化
* [x] **Markdown验证**: markdownlint格式检查
* [x] **YAML验证**: check-yaml语法验证
* [x] **JSON验证**: check-json语法验证

#### 通用功能

* [x] **尾随空白移除**: trailing-whitespace自动修复
* [x] **行尾标准化**: mixed-line-ending转换为Unix LF
* [x] **大文件检查**: check-added-large-files (1MB限制)
* [x] **增量检查**: pre-commit默认行为

#### 排除规则

* [x] **目录排除**: build/, thirdparty/, test/googletest/, test/GtestSample/, test/GtestExample/, jquery-easyui-1.7.0/
* [x] **文件类型排除**: .pcd, .txt, .js文件
* [x] **智能排除**: 正则表达式和通配符组合支持

### 📋 第二优先级需求（未来规划）

* [ ] **智能修复增强**: 更多错误类型的自动修复
* [ ] **修复报告**: 详细修复日志和影响分析
* [ ] **回滚机制**: 错误修复的安全回滚功能
* [ ] **修复验证**: 修复后的自动验证机制

## 技术决策记录

### ADR-001: 6层架构设计

**日期**: 2025-01-10
**决策**: 采用分层检查架构而非平行检查
**理由**: 性能优化，快速反馈，逐步深入检查
**影响**: 提升开发体验，减少等待时间

### ADR-002: fail_fast=false配置

**日期**: 2025-01-10
**决策**: 不在第一个错误时停止，运行所有检查
**理由**: 开发者希望看到所有问题，一次性修复
**影响**: 可能增加检查时间，但提高修复效率

### ADR-003: 自动修复优先

**日期**: 2025-01-10
**决策**: 所有可自动修复的问题都配置自动修复
**理由**: 减少开发者手动工作，提高代码质量一致性
**影响**: 降低学习成本，提高采用率

## 维护和演进

### 定期维护任务

* **月度**: pre-commit autoupdate更新工具版本
* **季度**: 测试文件更新，增加新的问题场景
* **年度**: 架构review，性能优化评估

### 版本管理

* **配置版本**: 跟踪.pre-commit-config.yaml重大变更
* **工具版本**: 记录关键工具版本升级影响
* **兼容性**: 维护工具版本兼容性矩阵

### 扩展计划

1. **新语言支持**: 根据项目需求添加Go、Rust等
2. **自定义规则**: 开发项目特定的检查规则
3. **集成优化**: 与CI/CD流水线深度集成
4. **报告增强**: 生成详细的质量报告和趋势分析

---

**文档维护**: 本文档随项目演进持续更新，所有重大变更需要同步更新此规划文档。
