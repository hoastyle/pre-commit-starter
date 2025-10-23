#!/usr/bin/env python3
"""
UV Environment Analyzer - 高级环境分析工具
分析项目的UV配置、pyproject.toml、requirements等信息
"""

import json
import sys
import os
from pathlib import Path
from typing import Dict, List, Tuple, Optional
import subprocess
from datetime import datetime

class UVEnvironmentAnalyzer:
    """UV环境分析器"""

    def __init__(self, target_dir: str = "."):
        self.target_dir = Path(target_dir).resolve()
        self.verbose = False

    def analyze(self) -> Dict:
        """完整的环境分析"""
        if not self.target_dir.is_dir():
            raise ValueError(f"目标目录不存在: {self.target_dir}")

        return {
            "target_dir": str(self.target_dir),
            "timestamp": datetime.utcnow().isoformat() + "Z",
            "environment": self._analyze_environment(),
            "files": self._analyze_files(),
            "python": self._analyze_python(),
            "uv": self._analyze_uv_installation(),
            "dependencies": self._analyze_dependencies(),
            "recommendations": self._generate_recommendations(),
        }

    def _analyze_environment(self) -> Dict:
        """分析环境类型"""
        has_uv_lock = (self.target_dir / "uv.lock").exists()
        has_pyproject = (self.target_dir / "pyproject.toml").exists()
        has_pyproject_uv = has_pyproject and self._check_pyproject_uv_section()
        has_uv_venv = self._check_uv_venv()

        # 分类
        if has_uv_lock:
            env_type = "uv-complete"
        elif has_pyproject_uv or has_uv_venv:
            env_type = "uv-partial"
        else:
            env_type = "traditional"

        return {
            "type": env_type,
            "indicators": {
                "uv_lock": has_uv_lock,
                "pyproject_uv": has_pyproject_uv,
                "uv_venv": has_uv_venv,
            }
        }

    def _check_pyproject_uv_section(self) -> bool:
        """检查pyproject.toml中的[tool.uv]"""
        pyproject_path = self.target_dir / "pyproject.toml"
        if not pyproject_path.exists():
            return False

        try:
            # 尝试使用toml库
            try:
                import tomllib  # Python 3.11+
            except ImportError:
                try:
                    import tomli as tomllib
                except ImportError:
                    # 回退到简单的字符串检查
                    content = pyproject_path.read_text()
                    return "[tool.uv]" in content

            with open(pyproject_path, "rb") as f:
                data = tomllib.load(f)
            return "tool" in data and "uv" in data.get("tool", {})
        except Exception:
            return False

    def _check_uv_venv(self) -> bool:
        """检查是否存在UV虚拟环境"""
        venv_cfg = self.target_dir / ".venv" / "pyvenv.cfg"
        if not venv_cfg.exists():
            return False

        try:
            return "uv" in venv_cfg.read_text()
        except Exception:
            return False

    def _analyze_files(self) -> Dict:
        """分析相关配置文件"""
        return {
            "uv_lock_exists": (self.target_dir / "uv.lock").exists(),
            "uv_lock_size": self._get_file_size("uv.lock"),
            "pyproject_toml_exists": (self.target_dir / "pyproject.toml").exists(),
            "pyproject_toml_size": self._get_file_size("pyproject.toml"),
            "requirements_txt_exists": (self.target_dir / "requirements.txt").exists(),
            "requirements_txt_size": self._get_file_size("requirements.txt"),
            "venv_exists": (self.target_dir / ".venv").exists(),
        }

    def _get_file_size(self, filename: str) -> Optional[int]:
        """获取文件大小"""
        filepath = self.target_dir / filename
        if filepath.exists():
            return filepath.stat().st_size
        return None

    def _analyze_python(self) -> Dict:
        """分析Python环境"""
        return {
            "version": self._get_python_version(),
            "executable": self._get_python_executable(),
            "venv_active": self._is_venv_active(),
        }

    def _get_python_version(self) -> str:
        """获取Python版本"""
        try:
            result = subprocess.run(
                ["python3", "--version"],
                capture_output=True,
                text=True,
                timeout=5
            )
            return result.stdout.strip() + result.stderr.strip()
        except Exception:
            return "unknown"

    def _get_python_executable(self) -> str:
        """获取Python可执行文件路径"""
        try:
            result = subprocess.run(
                ["which", "python3"],
                capture_output=True,
                text=True,
                timeout=5
            )
            return result.stdout.strip() or "unknown"
        except Exception:
            return "unknown"

    def _is_venv_active(self) -> bool:
        """检查虚拟环境是否激活"""
        return "VIRTUAL_ENV" in os.environ

    def _analyze_uv_installation(self) -> Dict:
        """分析UV安装状态"""
        return {
            "installed": self._is_uv_installed(),
            "version": self._get_uv_version(),
            "executable": self._get_uv_executable(),
        }

    def _is_uv_installed(self) -> bool:
        """检查UV是否安装"""
        try:
            subprocess.run(
                ["uv", "--version"],
                capture_output=True,
                timeout=5,
                check=True
            )
            return True
        except Exception:
            return False

    def _get_uv_version(self) -> Optional[str]:
        """获取UV版本"""
        try:
            result = subprocess.run(
                ["uv", "--version"],
                capture_output=True,
                text=True,
                timeout=5
            )
            return result.stdout.strip() or result.stderr.strip()
        except Exception:
            return None

    def _get_uv_executable(self) -> Optional[str]:
        """获取UV可执行文件路径"""
        try:
            result = subprocess.run(
                ["which", "uv"],
                capture_output=True,
                text=True,
                timeout=5
            )
            return result.stdout.strip() or None
        except Exception:
            return None

    def _analyze_dependencies(self) -> Dict:
        """分析依赖配置"""
        pyproject_deps = self._get_pyproject_dependencies()
        return {
            "pyproject_toml": pyproject_deps,
            "has_requirements_txt": (self.target_dir / "requirements.txt").exists(),
        }

    def _get_pyproject_dependencies(self) -> Dict:
        """从pyproject.toml获取依赖"""
        pyproject_path = self.target_dir / "pyproject.toml"
        if not pyproject_path.exists():
            return {}

        try:
            try:
                import tomllib  # Python 3.11+
            except ImportError:
                try:
                    import tomli as tomllib
                except ImportError:
                    return {}

            with open(pyproject_path, "rb") as f:
                data = tomllib.load(f)

            project = data.get("project", {})
            return {
                "dependencies": project.get("dependencies", []),
                "optional_dependencies": project.get("optional-dependencies", {}),
            }
        except Exception:
            return {}

    def _generate_recommendations(self) -> List[str]:
        """生成建议"""
        env = self._analyze_environment()
        recommendations = []

        env_type = env["type"]
        if env_type == "uv-complete":
            recommendations.append("✅ 项目已完整配置UV，可以使用UV加速pre-commit安装")
            recommendations.append("💡 运行: ./setup_precommit_smart.sh . --use-uv")
        elif env_type == "uv-partial":
            recommendations.append("⚠️  项目部分配置了UV，建议完成配置")
            recommendations.append("💡 运行: cd . && uv lock")
        else:
            recommendations.append("ℹ️  项目使用传统Python环境")
            recommendations.append("💡 可以考虑迁移到UV获得10-100倍性能提升")

        return recommendations

    def to_json(self) -> str:
        """转换为JSON"""
        return json.dumps(self.analyze(), indent=2, ensure_ascii=False)

    def to_text(self) -> str:
        """转换为文本格式"""
        data = self.analyze()
        lines = []

        lines.append("\n" + "="*60)
        lines.append("UV 环境分析报告（高级）")
        lines.append("="*60)

        lines.append(f"\n目标目录: {data['target_dir']}")
        lines.append(f"分析时间: {data['timestamp']}")

        # 环境信息
        env = data['environment']
        lines.append(f"\n环境类型: {env['type']}")
        lines.append("环境指标:")
        for key, value in env['indicators'].items():
            status = "✅" if value else "❌"
            lines.append(f"  {status} {key}")

        # 文件信息
        lines.append("\n配置文件:")
        for key, value in data['files'].items():
            if value is True:
                lines.append(f"  ✅ {key}")
            elif isinstance(value, int):
                lines.append(f"  ✅ {key} ({value} bytes)")

        # Python信息
        lines.append("\nPython环境:")
        for key, value in data['python'].items():
            lines.append(f"  {key}: {value}")

        # UV信息
        lines.append("\nUV安装:")
        uv = data['uv']
        lines.append(f"  已安装: {uv['installed']}")
        if uv['version']:
            lines.append(f"  版本: {uv['version']}")
        if uv['executable']:
            lines.append(f"  路径: {uv['executable']}")

        # 建议
        lines.append("\n建议:")
        for rec in data['recommendations']:
            lines.append(f"  {rec}")

        lines.append("\n" + "="*60 + "\n")
        return "\n".join(lines)


def main():
    """主函数"""
    import argparse

    parser = argparse.ArgumentParser(
        description="UV环境分析工具",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
示例:
  python3 analyze_uv_environment.py .              # 分析当前目录
  python3 analyze_uv_environment.py /path/to/proj # 分析指定项目
  python3 analyze_uv_environment.py . --json       # JSON格式输出
  python3 analyze_uv_environment.py . -v           # 详细输出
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
    parser.add_argument(
        "-v", "--verbose",
        action="store_true",
        help="详细输出模式"
    )

    args = parser.parse_args()

    try:
        analyzer = UVEnvironmentAnalyzer(args.target_dir)
        analyzer.verbose = args.verbose

        if args.json:
            print(analyzer.to_json())
        else:
            print(analyzer.to_text())

    except Exception as e:
        print(f"错误: {e}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
