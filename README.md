# Linux System Resource Monitoring Tool (sysmon.sh)

一个基于 Shell 编写的交互式 Linux 系统资源监控与管理工具，旨在实现对 CPU、内存、磁盘及进程核心指标的实时监控。

## 🚀 快速开始 (使用 Docker)

为了方便在非 Linux 环境（如 macOS/Windows）下快速测试，本项目提供了 Docker 镜像配置。

### 1. 构建镜像
```bash
docker build -t sysmon .
```

### 2. 运行容器
```bash
docker run -it --name sysmon-test sysmon
```

> [!TIP]
> 运行容器时必须使用 `-it` 参数，以确保可以与脚本的交互式菜单进行互动。

---

## 🛠 功能特性

- **CPU 监控**: 显示核心数、当前使用率，若超过 80% 则发出警告。
- **内存监控**: 实时计算物理内存及交换分区 (Swap) 的使用率，超过 85% 发出警告。
- **磁盘监控**: 监控指定分区的使用情况，超过 90% 发出警告。
- **进程管理**: 
  - 统计系统总进程数。
  - 支持通过进程名查询运行状态。
  - 列出 CPU 占用率前 5 名的进程。
- **持续监控模式**: 设置时间间隔，自动清屏并刷新监控指标，支持 `Ctrl+C` 安全退出。
- **报告导出**: 一键导出当前所有监控数据至 `$HOME/sys_report_YYYYMMDD.txt`。

---

## 📂 文件说明

- `sysmon.sh`: 核心 Shell 脚本，包含所有监控逻辑。
- `Dockerfile`: 用于构建基于 Ubuntu 22.04 的监控测试环境。
- `README.md`: 项目使用说明文档。

---

## 💻 本地运行 (仅限 Linux)

如果您已经在 Linux 系统中，可以直接运行：

1. **赋予执行权限**:
   ```bash
   chmod +x sysmon.sh
   ```

2. **启动脚本**:
   ```bash
   ./sysmon.sh
   ```

---

## 📝 考核要点覆盖

本项目综合应用了以下 Shell 编程知识点：
- **基本命令**: `df`, `free`, `ps`, `top`, `awk`, `sed` 等。
- **流程控制**: 复杂的 `if-else` 逻辑判断与 `case` 菜单切换。
- **循环结构**: `while true` 无限循环与持续监控逻辑。
- **函数封装**: 模块化设计，每个监控项均为独立函数。
- **信号处理**: 使用 `trap` 捕获 `SIGINT` (Ctrl+C) 实现优雅退出。
