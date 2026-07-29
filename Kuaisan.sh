#!/system/bin/sh
#问题反馈 support@xioru.com 可自行修改，无需留版权 该工程为开源项目 

GREEN='\033[0;32m'
RED='\033[0;31m'
CYAN='\033[0;36m'
YELLOW='\033[0;33m'
RESET='\033[0m'


if command -v curl >/dev/null 2>&1; then
    HTTP_CMD="curl -s -L -o /dev/null -w '%{url_effective}'"
    HTTP_POST="curl -s -X POST -H"
    USE_CURL=1
elif command -v wget >/dev/null 2>&1; then
    HTTP_CMD="wget -q -S -O /dev/null 2>&1 | grep -i 'Location:' | tail -1 | awk '{print \$2}'"
    HTTP_POST="wget -q -O- --post-data"
    USE_CURL=0
else
    echo "${RED}错误: 未找到 curl 或 wget，请安装${RESET}"
    exit 1
fi

# 随机工具
rand_int() {
    max=$1
    seed=$(od -An -N4 -tu4 /dev/urandom 2>/dev/null | tr -d ' ')
    [ -z "$seed" ] && seed=$(date +%N | tail -c4)
    echo $(awk -v s="$seed" -v m="$max" 'BEGIN{srand(s); print int(rand()*m)+1}')
}

rand_choice() {
    count=$1; shift; idx=$(rand_int "$count"); i=1
    for item in "$@"; do [ "$i" -eq "$idx" ] && echo "$item" && return; i=$((i+1)); done
}

# 生成 UA
generate_ua() {
    uas="Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/131.0.0.0 Safari/537.36
Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 Chrome/131.0.0.0 Safari/537.36
Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 Chrome/131.0.0.0 Safari/537.36
Mozilla/5.0 (iPhone; CPU iPhone OS 17_2 like Mac OS X) AppleWebKit/605.1.15 Mobile/15E148
Mozilla/5.0 (Linux; Android 13; SM-S918B) AppleWebKit/537.36 Chrome/131.0.0.0 Mobile Safari/537.36"
    count=$(echo "$uas" | wc -l); idx=$(rand_int "$count"); echo "$uas" | sed -n "${idx}p"
}

generate_ip() {
    prefixes="221.219 113.132 119.147 124.95 112.94 183.247 39.144 223.104"
    count=$(echo "$prefixes" | wc -w); idx=$(rand_int "$count")
    prefix=$(echo "$prefixes" | cut -d' ' -f"$idx")
    echo "$prefix.$(rand_int 255).$(rand_int 255)"
}

hex() {
    len=$1
    hexval=$(od -An -N"$len" -tx1 /dev/urandom 2>/dev/null | tr -d ' \n')
    [ -z "$hexval" ] && hexval=$(date +%N | head -c"$len")
    printf "%0${len}s" "$hexval" | tr ' ' '0'
}

# 生成 Headers
generate_headers() {
    ua=$(generate_ua); ip=$(generate_ip)
    cookie="did=web_$(hex 16); clientid=$(hex 8); sid=$(hex 32); userId=$(rand_int 99999999)"
    echo "User-Agent: $ua"
    echo "Accept: application/json, text/plain, */*"
    echo "Accept-Language: zh-CN,zh;q=0.9,en;q=0.8"
    echo "Origin: https://www.kuaishou.com"
    echo "Referer: https://www.kuaishou.com/"
    echo "X-Forwarded-For: $ip"
    echo "Cookie: $cookie"
    echo "Content-Type: application/json"
}

# 生成签名
generate_signature() {
    pid=$1
    ts=$(date +%s%3N 2>/dev/null || echo $(($(date +%s)*1000)))
    nonce=$(hex 16)
    raw="shareObjectId=${pid}&kpn=KUAISHOU_VISION&nonce=${nonce}&timestamp=${ts}"
    md5=$(printf "%s" "$raw" | md5sum | cut -d' ' -f1)
    sig=$(printf "%s" "$md5" | cut -c1-16)
    echo "{\"_nonce\":\"${nonce}\",\"_timestamp\":${ts},\"_signature\":\"${sig}\"}"
}

# ★★★ 智能解析：从任意文本中提取第一个快手短链 ★★★
extract_link() {
    input="$1"
    # 用 grep -oE 提取 https://v.kuaishou.com/xxxxx（不区分大小写）
    link=$(echo "$input" | grep -oE 'https?://v\.kuaishou\.com/[A-Za-z0-9]+' | head -1)
    echo "$link"
}

# 解析短链获取作品ID
parse_id() {
    url="$1"
    # 尝试直接从 URL 提取
    pid=$(echo "$url" | grep -o '/photo/[A-Za-z0-9]*' | cut -d'/' -f3)
    [ -n "$pid" ] && echo "$pid" && return
    pid=$(echo "$url" | grep -o 'photoId=[^&]*' | cut -d'=' -f2)
    [ -n "$pid" ] && echo "$pid" && return

    # 请求重定向获取真实URL
    if [ "$USE_CURL" -eq 1 ]; then
        final_url=$(curl -s -L -o /dev/null -w '%{url_effective}' "$url" 2>/dev/null)
    else
        final_url=$(wget -q -S -O /dev/null "$url" 2>&1 | grep -i 'Location:' | tail -1 | sed 's/.*Location: //' | tr -d '\r')
    fi
    if [ -n "$final_url" ]; then
        pid=$(echo "$final_url" | grep -o '/photo/[A-Za-z0-9]*' | cut -d'/' -f3)
        [ -n "$pid" ] && echo "$pid" && return
        pid=$(echo "$final_url" | grep -o 'photoId=[^&]*' | cut -d'=' -f2)
        [ -n "$pid" ] && echo "$pid" && return
    fi
    echo ""
}

#主要执行区 该区域不可动，否则会出现问题
do_share() {
    pid=$1
    tmp_headers=$(mktemp)
    generate_headers > "$tmp_headers"
    sig=$(generate_signature "$pid")
    payload='{"kpn":"KUAISHOU_VISION","kpf":"PC_WEB","subBiz":"SINGLE_ROW_WEB","sdkVersion":"1.1.2.4.0","shareChannel":"WECHAT","shareMethod":"LINK"'
    payload="$payload,\"shareObjectId\":\"$pid\""
    nonce=$(echo "$sig" | sed 's/.*_nonce":"\([^"]*\)".*/\1/')
    timestamp=$(echo "$sig" | sed 's/.*_timestamp":\([0-9]*\).*/\1/')
    signature=$(echo "$sig" | sed 's/.*_signature":"\([^"]*\)".*/\1/')
    payload="$payload,\"_nonce\":\"$nonce\",\"_timestamp\":$timestamp,\"_signature\":\"$signature\"}"
    
    if [ "$USE_CURL" -eq 1 ]; then
        cmd="curl -s -X POST \"https://www.kuaishou.com/rest/zt/share/w/any\" -d '$payload'"
        while IFS= read -r line; do
            [ -n "$line" ] && cmd="$cmd -H \"$line\""
        done < "$tmp_headers"
        response=$(eval "$cmd" 2>/dev/null)
    else
        cmd="wget -q -O- --post-data='$payload' --header='Content-Type: application/json'"
        while IFS= read -r line; do
            [ -n "$line" ] && cmd="$cmd --header='$line'"
        done < "$tmp_headers"
        cmd="$cmd 'https://www.kuaishou.com/rest/zt/share/w/any'"
        response=$(eval "$cmd" 2>/dev/null)
    fi
    rm -f "$tmp_headers"
    result=$(printf "%s" "$response" | grep -o '"result":[0-9]*' | cut -d':' -f2)
    [ "$result" = "1" ] && return 0 || return 1
}

# 主逻辑 可改动字体逻辑可不变
main() {
    echo "${GREEN}==================================================${RESET}"
    echo "${GREEN}   快手刷分享工具 ${RESET}"
    echo "${GREEN}==================================================${RESET}"
    printf "${CYAN} 粘贴任意文本: ${RESET}"
    read input_line
    # 提取链接
    link=$(extract_link "$input_line")
    if [ -z "$link" ]; then
        echo "${RED}❌ 未找到快手短链 (https://v.kuaishou.com/xxxxx)${RESET}"
        echo "${YELLOW}提示：请确保输入包含 v.kuaishou.com 链接${RESET}"
        return
    fi
    echo "${CYAN}识别到链接: $link${RESET}"
    echo "${CYAN}解析中...${RESET}"
    pid=$(parse_id "$link")
    if [ -z "$pid" ]; then
        echo "${RED}❌ 无法解析作品ID，请检查链接${RESET}"
        return
    fi
    echo "${GREEN}作品ID: $pid${RESET}"
    printf "${CYAN} 分享次数: ${RESET}"
    read total
    if ! [ "$total" -eq "$total" ] 2>/dev/null || [ "$total" -le 0 ]; then
        echo "${RED}❌ 请输入正整数${RESET}" && return
    fi
    echo "${GREEN}开始执行 | 并发: 5 | 总数: $total${RESET}"
    start_time=$(date +%s)
    success=0; count=0; max_jobs=5; pids=""
    while [ $count -lt $total ]; do
        while [ "$(echo "$pids" | wc -w)" -ge "$max_jobs" ]; do
            new_pids=""
            for p in $pids; do
                if kill -0 "$p" 2>/dev/null; then
                    new_pids="$new_pids $p"
                else
                    wait "$p" 2>/dev/null
                fi
            done
            pids="$new_pids"
            sleep 0.1
        done
        {
            if do_share "$pid"; then
                echo "${GREEN}成功 $((success+1))${RESET}"
            fi
        } &
        last_pid=$!
        pids="$pids $last_pid"
        count=$((count+1))
        delay=$(rand_int 15)
        sleep "$(awk -v d="$delay" 'BEGIN{printf "%.1f", d/10}')"
        printf "\r${CYAN}已发送: %d / %d${RESET}" "$count" "$total"
    done
    for p in $pids; do wait "$p" 2>/dev/null; done
    elapsed=$(($(date +%s) - start_time))
    echo "\n${GREEN}==================================================${RESET}"
    echo "${GREEN}执行完成${RESET}"
    echo "${CYAN}  成功: $success 次${RESET}"
    echo "${CYAN}  耗时: ${elapsed}秒${RESET}"
    echo "${GREEN}==================================================${RESET}"
}

main