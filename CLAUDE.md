# CLAUDE.md

用中文交互，文档用中文。
This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository Purpose

This is pre-commit-starter, a comprehensive pre-commit starter kit designed to help other projects quickly establish enterprise-level code quality checks across multiple languages (C/C++, Python, Shell, CMake, Markdown, YAML, JSON). The project focuses on automated code formatting, validation, and security scanning with intelligent file exclusions.

## Key Architecture Components

### Core Configuration

* **`.pre-commit-config.yaml`**: Main configuration file implementing a 6-layer checking system with performance optimization and auto-fixing capabilities
* **`.markdownlint.yaml`**: Custom Markdown linting rules configuration for markdownlint-cli2-fix
* **`PRD.md`**: Project Requirements Document (Chinese) defining validation requirements for different file types and exclusion rules
* **Test Files**:
  * `test_python_issues.py`: Contains 10 types of intentional Python code issues
  * `test_shell_issues.sh`: Contains 8 types of Shell script problems
  * `test_markdown_issues.md`: Contains various Markdown formatting issues for auto-fix testing
* **`run_tests.sh`**: Comprehensive test validation script for all pre-commit functionality

### Pre-commit Layer Architecture

The configuration uses a performance-optimized 6-layer approach:

1. **Basic formatting** (fastest): whitespace, line endings, file validation
2. **Code formatting**: clang-format for C++, black for Python
3. **Python quality**: flake8, mypy, bandit security scanning
4. **Shell validation**: shellcheck for script quality
5. **Specialized formatting**: cmake-format, **markdownlint-cli2-fix** (auto-fixing)
6. **Project-specific checks**: custom C++ header validation and project structure verification

### File Exclusion Strategy

Comprehensive exclusion rules for third-party libraries and specific file types:

* **Directories**: `build/`, `thirdparty/`, `test/googletest/`, `test/GtestSample/`, `test/GtestExample/`, `jquery-easyui-1.7.0/`
* **File types**: `.pcd`, `.txt`, `.js` files are excluded from checks

## Common Development Commands

### Pre-commit Hook Management

```bash
# Install pre-commit hooks (one-time setup)
pre-commit install

# Run all hooks on all files
pre-commit run --all-files

# Run hooks only on staged files
pre-commit run

# Update hook versions
pre-commit autoupdate

# Run specific hook
pre-commit run <hook-id>
```

### Testing Hook Configuration

```bash
# Run comprehensive test suite
./run_tests.sh

# Test individual file types
python test_python_issues.py                    # Run Python test file
bash test_shell_issues.sh                      # Run Shell test file
pre-commit run markdownlint-cli2-fix --files test_markdown_issues.md

# Test pre-commit on specific test files
pre-commit run --files test_python_issues.py test_shell_issues.sh test_markdown_issues.md

# Test specific tools
pre-commit run black --files test_python_issues.py
pre-commit run shellcheck --files test_shell_issues.sh
pre-commit run markdownlint-cli2-fix --files test_markdown_issues.md
```

### Manual Tool Validation

```bash
# Python tools
black --check test_python_issues.py
flake8 test_python_issues.py
mypy test_python_issues.py
bandit -r test_python_issues.py

# Shell validation
shellcheck test_shell_issues.sh

# Markdown validation
markdownlint-cli2 --config .markdownlint.yaml test_markdown_issues.md

# Format validation
check-yaml .pre-commit-config.yaml
```

## Code Quality Standards

### Python Standards

* **Formatting**: Black with 100-character line length, Python 3.8+ target
* **Linting**: Flake8 with extended ignores for E203, W503
* **Type checking**: MyPy with strict untyped function disallowing
* **Security**: Bandit scanning for security vulnerabilities

### C++ Standards

* **Formatting**: Uses project-specific `.clang-format` file (if present)
* **Header validation**: Custom checks for `#pragma once` or include guards
* **Namespace usage**: Prevents `using namespace std` in header files

### Shell Script Standards

* **Validation**: ShellCheck with warning-level severity
* **Best practices**: External source checking enabled

### Markdown Standards

* **Auto-fixing**: markdownlint-cli2-fix handles most formatting issues automatically
* **Heading format**: Proper spacing around headings (MD022)
* **List consistency**: Unified asterisk style with 2-space indentation (MD004, MD007)
* **List spacing**: Proper blank lines around lists (MD032)
* **Multiple H1**: Allowed for multi-section documents (MD025 disabled)

### General Standards

* **Line endings**: Unix LF format enforced
* **Trailing whitespace**: Automatically removed
* **File size limits**: 1MB maximum for committed files
* **Merge conflict detection**: Automatic checking for unresolved conflicts

## Key Configuration Details

### Performance Optimization

* `fail_fast: false` ensures all checks run even if some fail
* Layered approach runs fastest checks first
* Intelligent file exclusions reduce processing overhead

### Auto-fixing Capabilities

Most formatting issues are automatically fixed:

* Trailing whitespace removal
* Line ending normalization
* Code formatting (Black, clang-format, cmake-format)
* End-of-file newline addition

### Security Features

* Bandit security scanning for Python code
* Large file detection to prevent accidental commits
* ShellCheck for shell script security best practices

## Working with This Repository

When modifying the pre-commit configuration:

1. Always test changes with `pre-commit run --all-files`
2. Update test files if adding new validation rules
3. Ensure exclusion patterns in `.pre-commit-config.yaml` match PRD.md requirements
4. Test both auto-fixing and validation-only hooks

When adding new file types or languages:

1. Refer to PRD.md for requirements
2. Add to appropriate layer in the 6-layer architecture
3. Update exclusion patterns if needed
4. Create test files with intentional issues

The repository is designed for continuous integration environments where code quality gates are essential for multi-language projects with complex dependency structures.
