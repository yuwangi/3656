#!/bin/bash

# ==============================================================================
# 项目名称：Linux 系统资源监控与管理工具 (sysmon.sh)
# 项目目标：实现对 Linux 系统核心资源的实时监控、统计与管理
# 考核点：基本命令、管道、变量、环境变量、if/case 语句、循环、函数
# ==============================================================================

# 定义全局阈值变量
CPU_THRESHOLD=80
MEM_THRESHOLD=85
DISK_THRESHOLD=90

# 1. CPU监控函数
monitor_cpu() {
    echo "==================== CPU监控 ===================="
    # 获取CPU核心数
    cpu_cores=$(nproc)
    # 获取CPU使用率 (使用 top 命令提取)
    # top -b -n 1 批量模式运行一次
    # grep '%Cpu(s)' 定位 CPU 统计行
    # awk 提取空闲百分比 ($8)，然后用 100 减去得到使用率
    cpu_usage=$(top -b -n 1 | grep '%Cpu(s)' | awk '{print 100-$8}' | cut -d. -f1)
    
    echo "CPU核心数：$cpu_cores"
    echo "当前CPU使用率：$cpu_usage%"
    
    # if 判断阈值
    if [ "$cpu_usage" -gt "$CPU_THRESHOLD" ]; then
        echo "⚠️  警告：CPU使用率超出阈值（阈值：$CPU_THRESHOLD%）！"
    else
        echo "✅ CPU使用率正常（阈值：$CPU_THRESHOLD%）。"
    fi
    echo "-------------------------------------------------"
}

# 2. 内存监控函数
monitor_mem() {
    echo "==================== 内存监控 ===================="
    # 获取内存总量、已用量 (单位: MB)
    mem_total=$(free -m | grep Mem | awk '{print $2}')
    mem_used=$(free -m | grep Mem | awk '{print $3}')
    mem_usage=$(( mem_used * 100 / mem_total ))
    
    # 获取交换分区信息
    swap_total=$(free -m | grep Swap | awk '{print $2}')
    swap_used=$(free -m | grep Swap | awk '{print $3}')
    
    echo "总内存: ${mem_total}MB"
    echo "已用内存: ${mem_used}MB"
    echo "内存使用率: ${mem_usage}%"
    
    # if 逻辑判断阈值
    if [ "$mem_usage" -gt "$MEM_THRESHOLD" ]; then
        echo "⚠️  警告：内存使用率超出阈值（阈值：$MEM_THRESHOLD%）！"
    else
        echo "✅ 内存使用率正常（阈值：$MEM_THRESHOLD%）。"
    fi
    
    echo "交换分区(Swap): 总计 ${swap_total}MB, 已用 ${swap_used}MB"
    echo "-------------------------------------------------"
}

# 3. 磁盘监控函数
monitor_disk() {
    echo "==================== 磁盘监控 ===================="
    # 默认监控根分区 /
    partition=${1:-/}
    
    # 检查分区是否存在
    if ! df -h | grep -qE " ${partition}$"; then
        echo "❌ 错误：指定的分区 $partition 不存在！"
        return
    fi
    
    # 提取使用率
    disk_usage=$(df -h | grep -E " ${partition}$" | awk '{print $5}' | sed 's/%//')
    
    echo "分 区: $partition"
    echo "使用率: ${disk_usage}%"
    
    if [ "$disk_usage" -gt "$DISK_THRESHOLD" ]; then
        echo "⚠️  警告：磁盘使用率超出阈值（阈值：$DISK_THRESHOLD%）！"
    else
        echo "✅ 磁盘使用率正常（阈值：$DISK_THRESHOLD%）。"
    fi
    echo "-------------------------------------------------"
}

# 4. 进程监控函数
monitor_process() {
    echo "==================== 进程监控 ===================="
    
    # 1. 捕获进程快照 (包含 CPU 排序)
    # Linux 下 ps --sort=-pcpu 常用，macOS 下使用 ps -r
    if [[ "$OSTYPE" == "darwin"* ]]; then
        ps_snapshot=$(ps -eo pid,ppid,pcpu,comm -r)
    else
        ps_snapshot=$(ps -eo pid,ppid,pcpu,cmd --sort=-pcpu)
    fi

    # 2. 从快照中统计总数 (排除首行标题)
    total_processes=$(echo "$ps_snapshot" | tail -n +2 | wc -l)
    echo "当前系统总进程数：$total_processes (包含获取快照时的临时进程)"
    
    # 3. 用户输入进程名判断运行状态 (使用实时 ps 以保证准确性)
    read -p "请输入要查询的进程名: " proc_name
    if [ -n "$proc_name" ]; then
        if ps -ef | grep "$proc_name" | grep -v grep > /dev/null; then
            echo "✅ 进程 '$proc_name' 正在运行。"
        else
            echo "❌ 进程 '$proc_name' 未运行。"
        fi
    fi
    
    # 4. 显示 Top 5 (使用之前的快照，确保与总数一致)
    echo "--- TOP 5 占用 CPU 的进程 ---"
    echo "$ps_snapshot" | head -n 6
    echo "-------------------------------------------------"
}

# 5. 持续监控函数
monitor_loop() {
    read -p "请输入监控采集间隔时间 (秒): " interval
    # 验证输入是否为正整数
    if [[ ! "$interval" =~ ^[0-9]+$ ]] || [ "$interval" -le 0 ]; then
        echo "❌ 错误：请输入有效的正整数！"
        return
    fi
    
    echo "正在进入持续监控模式，按 Ctrl+C 退出..."
    sleep 2
    
    # 捕获 SIGINT 信号 (Ctrl+C)
    trap 'echo -e "\n退出持续监控模式。"; return' SIGINT
    
    while true; do
        clear
        echo "========== 持续监控模式 [间隔: ${interval}s] =========="
        echo "时间: $(date +%F\ %T)"
        monitor_cpu
        monitor_mem
        monitor_disk /
        sleep "$interval"
    done
}

# 6. 导出报告函数
export_report() {
    report_file="$HOME/sys_report_$(date +%Y%m%d).txt"
    echo "正在生成监控报告..."
    
    {
        echo "==================== 系统监控报告 ===================="
        echo "报告时间：$(date +%F\ %T)"
        echo "当前用户：$USER"
        echo "当前主机：$(hostname)"
        echo "----------------------------------------------------"
        monitor_cpu
        monitor_mem
        monitor_disk /
        echo "==================== 结束 ============================"
    } > "$report_file"
    
    echo "✅ 报告已导出至：$report_file"
    ls -l "$report_file"
}

# 7. 主菜单函数
main_menu() {
    while true; do
        clear
        echo "==================== 系统资源监控工具 ===================="
        echo "当前用户：$USER  当前主机：$(hostname)  当前时间：$(date +%F\ %T)"
        echo "---------------------------------------------------------"
        echo "1. 监控CPU使用率"
        echo "2. 监控内存使用率"
        echo "3. 监控磁盘使用率"
        echo "4. 监控进程状态"
        echo "5. 持续监控模式"
        echo "6. 导出监控报告"
        echo "7. 退出"
        echo "---------------------------------------------------------"
        read -p "请输入您的选择（1-7）：" choice
        
        case $choice in
            1) monitor_cpu; read -p "按任意键返回菜单..." ;;
            2) monitor_mem; read -p "按任意键返回菜单..." ;;
            3) 
                read -p "请输入要监控的分区 (默认/): " disk_part
                monitor_disk "${disk_part:-/}"
                read -p "按任意键返回菜单..." 
                ;;
            4) monitor_process; read -p "按任意键返回菜单..." ;;
            5) monitor_loop; read -p "按任意键返回菜单..." ;;
            6) export_report; read -p "按任意键返回菜单..." ;;
            7) echo "👋 感谢使用，再见！"; exit 0 ;;
            *) echo "❌ 错误：请输入1-7之间的数字！"; sleep 1 ;;
        esac
    done
}

# 脚本入口
main_menu
