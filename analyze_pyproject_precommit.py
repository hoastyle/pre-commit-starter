#!/usr/bin/env python3
"""
PyProject.toml Pre-commit Integration Analyzer
分析 pre-commit 配置并生成 pyproject.toml 合并建议
TASK-010 实现
"""

import sys
import os
from pathlib import Path
from typing import Dict, List, Optional, Set
import subprocess
import json

class PyProjectPrecommitAnalyzer:
    """PyProject.toml 与 Pre-commit 集成分析器"""

    def __init__(self, target_dir: str = "."):
        self.target_dir = Path(target_dir).resolve()
        self.precommit_config_path = self.target_dir / ".pre-commit-config.yaml"
        self.pyproject_path = self.target_dir / "pyproject.toml"

    def analyze(self) -> Dict:
        """执行完整分析"""
        if not self.target_dir.is_dir():
            raise ValueError(f"目标目录不存在: {self.target_dir}")

        return {
            "target_dir": str(self.target_dir),
            "files": self._check_files(),
            "precommit_tools": self._analyze_precommit_config(),
            "pyproject_deps": self._analyze_pyproject(),
            "recommendations": self._generate_recommendations(),
            "merge_suggestions": self._generate_merge_suggestions(),
        }

    def _check_files(self) -> Dict:
        """检查相关文件"""
        return {
            "precommit_config_exists": self.precommit_config_path.exists(),
            "pyproject_toml_exists": self.pyproject_path.exists(),
            "uv_lock_exists": (self.target_dir / "uv.lock").exists(),
        }

    def _analyze_precommit_config(self) -> Dict:
        """分析 pre-commit 配置"""
        if not self.precommit_config_path.exists():
            return {"tools": [], "total": 0}

        try:
            import yaml
        except ImportError:
            return {"error": "PyYAML not installed", "tools": [], "total": 0}

        try:
            with open(self.precommit_config_path, 'r', encoding='utf-8') as f:
                config = yaml.safe_load(f)

            tools = []
            if config and 'repos' in config:
                for repo in config['repos']:
                    repo_url = repo.get('repo', '')
                    rev = repo.get('rev', '')
                    hooks = repo.get('hooks', [])

                    for hook in hooks:
                        hook_id = hook.get('id', '')
                        additional_deps = hook.get('additional_dependencies', [])

                        tool_info = {
                            "repo": repo_url,
                            "rev": rev,
                            "hook_id": hook_id,
                            "additional_dependencies": additional_deps,
                        }

                        # 提取工具名称
                        tool_name = self._extract_tool_name(repo_url, hook_id)
                        tool_info["tool_name"] = tool_name

                        tools.append(tool_info)

            return {
                "tools": tools,
                "total": len(tools),
            }
        except Exception as e:
            return {"error": str(e), "tools": [], "total": 0}

    def _extract_tool_name(self, repo_url: str, hook_id: str) -> str:
        """从 repo URL 和 hook ID 提取工具名称"""
        # 常见工具映射
        tool_mapping = {
            "black": "black",
            "flake8": "flake8",
            "mypy": "mypy",
            "bandit": "bandit",
            "shellcheck": "shellcheck",
            "prettier": "prettier",
            "clang-format": "clang-format",
            "cmake-format": "cmake-format",
            "markdownlint": "markdownlint-cli2",
        }

        # 尝试从 hook_id 匹配
        for key, value in tool_mapping.items():
            if key in hook_id.lower():
                return value

        # 从 repo URL 提取
        if "github.com" in repo_url:
            parts = repo_url.rstrip('/').split('/')
            if len(parts) >= 2:
                return parts[-1]

        return hook_id

    def _analyze_pyproject(self) -> Dict:
        """分析 pyproject.toml"""
        if not self.pyproject_path.exists():
            return {
                "exists": False,
                "dependencies": [],
                "optional_dependencies": {},
                "has_tool_uv": False,
            }

        try:
            try:
                import tomllib  # Python 3.11+
            except ImportError:
                try:
                    import tomli as tomllib
                except ImportError:
                    # 回退到简单解析
                    return self._parse_pyproject_simple()

            with open(self.pyproject_path, "rb") as f:
                data = tomllib.load(f)

            project = data.get("project", {})
            tool = data.get("tool", {})

            return {
                "exists": True,
                "dependencies": project.get("dependencies", []),
                "optional_dependencies": project.get("optional-dependencies", {}),
                "has_tool_uv": "uv" in tool,
                "has_project_section": "project" in data,
            }
        except Exception as e:
            return {
                "exists": True,
                "error": str(e),
                "dependencies": [],
                "optional_dependencies": {},
            }

    def _parse_pyproject_simple(self) -> Dict:
        """简单解析 pyproject.toml（无 TOML 库时的回退）"""
        content = self.pyproject_path.read_text()
        return {
            "exists": True,
            "has_project_section": "[project]" in content,
            "has_tool_uv": "[tool.uv]" in content,
            "dependencies": [],
            "optional_dependencies": {},
            "note": "Limited parsing without TOML library",
        }

    def _generate_recommendations(self) -> List[str]:
        """生成建议"""
        recommendations = []

        files = self._check_files()
        precommit = self._analyze_precommit_config()
        pyproject = self._analyze_pyproject()

        # 建议 1: 是否需要创建 pyproject.toml
        if not files["pyproject_toml_exists"]:
            recommendations.append(
                "⚠️  项目没有 pyproject.toml，建议创建以使用 UV"
            )
            recommendations.append(
                "💡 运行: uv init 或手动创建 pyproject.toml"
            )

        # 建议 2: 是否有 pre-commit 工具可以添加
        if files["precommit_config_exists"] and files["pyproject_toml_exists"]:
            if precommit.get("total", 0) > 0:
                recommendations.append(
                    f"ℹ️  检测到 {precommit['total']} 个 pre-commit hooks"
                )
                recommendations.append(
                    "💡 可以将 pre-commit 添加为开发依赖"
                )

        # 建议 3: UV 环境
        if files["uv_lock_exists"]:
            recommendations.append(
                "✅ 项目已使用 UV (检测到 uv.lock)"
            )
        elif pyproject.get("has_tool_uv"):
            recommendations.append(
                "⚠️  项目配置了 UV 但缺少 uv.lock"
            )
            recommendations.append(
                "💡 运行: uv lock"
            )

        return recommendations

    def _generate_merge_suggestions(self) -> Dict:
        """生成合并建议"""
        files = self._check_files()
        pyproject = self._analyze_pyproject()

        if not files["pyproject_toml_exists"]:
            return {
                "can_merge": False,
                "reason": "pyproject.toml does not exist",
                "suggested_content": self._generate_pyproject_template(),
            }

        if not pyproject.get("has_project_section"):
            return {
                "can_merge": False,
                "reason": "[project] section not found",
                "suggested_additions": "[project] section required",
            }

        # 生成应该添加的依赖
        suggested_deps = [
            "pre-commit>=3.5.0",
        ]

        # 检查现有依赖
        existing_deps = pyproject.get("dependencies", [])
        existing_optional = pyproject.get("optional_dependencies", {})

        return {
            "can_merge": True,
            "suggested_dependencies": suggested_deps,
            "existing_dependencies": existing_deps,
            "merge_command": "uv add --dev pre-commit",
            "manual_edit_guide": self._generate_manual_edit_guide(),
        }

    def _generate_pyproject_template(self) -> str:
        """生成 pyproject.toml 模板"""
        return """[project]
name = "your-project-name"
version = "0.1.0"
description = "Your project description"
requires-python = ">=3.8"
dependencies = []

[project.optional-dependencies]
dev = [
    "pre-commit>=3.5.0",
]

[tool.uv]
dev-dependencies = [
    "pre-commit>=3.5.0",
]

[build-system]
requires = ["setuptools>=45", "wheel"]
build-backend = "setuptools.build_meta"
"""

    def _generate_manual_edit_guide(self) -> str:
        """生成手动编辑指南"""
        return """手动添加 pre-commit 到 pyproject.toml:

1. 使用 UV 命令（推荐）:
   uv add --dev pre-commit

2. 手动编辑 pyproject.toml:
   在 [project.optional-dependencies] 或 [tool.uv.dev-dependencies] 中添加:

   [project.optional-dependencies]
   dev = [
       "pre-commit>=3.5.0",
   ]

   或

   [tool.uv]
   dev-dependencies = [
       "pre-commit>=3.5.0",
   ]

3. 同步依赖:
   uv lock
   uv sync --dev
"""

    def to_json(self) -> str:
        """转换为 JSON"""
        return json.dumps(self.analyze(), indent=2, ensure_ascii=False)

    def to_text(self) -> str:
        """转换为文本格式"""
        data = self.analyze()
        lines = []

        lines.append("\n" + "="*70)
        lines.append("PyProject.toml Pre-commit 集成分析")
        lines.append("="*70)

        lines.append(f"\n目标目录: {data['target_dir']}")

        # 文件状态
        lines.append("\n文件状态:")
        files = data['files']
        for key, value in files.items():
            status = "✅" if value else "❌"
            lines.append(f"  {status} {key}")

        # Pre-commit 工具
        precommit = data['precommit_tools']
        if precommit.get('error'):
            lines.append(f"\nPre-commit 配置: ❌ {precommit['error']}")
        else:
            lines.append(f"\nPre-commit 工具: {precommit.get('total', 0)} 个hooks")
            if precommit.get('tools'):
                lines.append("  检测到的工具:")
                for tool in precommit['tools'][:5]:  # 只显示前5个
                    lines.append(f"    - {tool['tool_name']} (hook: {tool['hook_id']})")
                if len(precommit['tools']) > 5:
                    lines.append(f"    ... 还有 {len(precommit['tools']) - 5} 个工具")

        # PyProject 依赖
        pyproject = data['pyproject_deps']
        if pyproject.get('exists'):
            lines.append("\nPyProject.toml 状态:")
            lines.append(f"  [project] section: {'✅' if pyproject.get('has_project_section') else '❌'}")
            lines.append(f"  [tool.uv]: {'✅' if pyproject.get('has_tool_uv') else '❌'}")

            deps = pyproject.get('dependencies', [])
            if deps:
                lines.append(f"  现有依赖: {len(deps)} 个")
        else:
            lines.append("\nPyProject.toml: ❌ 不存在")

        # 建议
        recommendations = data['recommendations']
        if recommendations:
            lines.append("\n建议:")
            for rec in recommendations:
                lines.append(f"  {rec}")

        # 合并建议
        merge = data['merge_suggestions']
        if merge.get('can_merge'):
            lines.append("\n合并操作:")
            lines.append(f"  推荐命令: {merge.get('merge_command')}")
            lines.append("\n" + merge.get('manual_edit_guide', ''))
        else:
            lines.append(f"\n无法自动合并: {merge.get('reason')}")
            if 'suggested_content' in merge:
                lines.append("\n建议的 pyproject.toml 模板:")
                lines.append(merge['suggested_content'])

        lines.append("\n" + "="*70 + "\n")
        return "\n".join(lines)


def main():
    """主函数"""
    import argparse

    parser = argparse.ArgumentParser(
        description="PyProject.toml Pre-commit 集成分析工具",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
示例:
  python3 analyze_pyproject_precommit.py .              # 分析当前目录
  python3 analyze_pyproject_precommit.py /path/to/proj # 分析指定项目
  python3 analyze_pyproject_precommit.py . --json       # JSON格式输出
        """
    )

    parser.add_argument(
        "target_dir",
        nargs="?",
        default=".",
        help="要分析的目标目录（默认: 当前目录）"
    )
    parser.add_argument(
        "--json",
        action="store_true",
        help="JSON格式输出"
    )

    args = parser.parse_args()

    try:
        analyzer = PyProjectPrecommitAnalyzer(args.target_dir)

        if args.json:
            print(analyzer.to_json())
        else:
            print(analyzer.to_text())

    except Exception as e:
        print(f"错误: {e}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
