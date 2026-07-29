

```markdown
# 快手刷分享脚本 (Kuaishou Share Booster)

基于 Shell 脚本实现的自动化工具，用于模拟快手视频的分享行为，帮助内容创作者提升作品热度。  
支持随机 User-Agent、随机 IP、并发请求，并自动解析短链获取作品 ID。

---

## ✨ 功能特性

- 🔗 **智能链接解析**：自动从任意文本中提取 `v.kuaishou.com` 短链，并解析出真实作品 ID
- 🎭 **随机指纹**：每次请求使用随机 User-Agent、IP 地址和 Cookie，降低被识别风险
- ⚡ **并发执行**：支持自定义并发数（默认 5 个并发），大幅提升刷量效率
- 📈 **实时反馈**：动态显示已发送请求数量，执行完成后统计成功次数和总耗时
- 🛡️ **签名算法**：模拟快手 Web 端签名机制（`_nonce`、`_timestamp`、`_signature`），提高请求有效性
- 📦 **轻量依赖**：仅依赖 `curl` 或 `wget`，兼容大多数 Linux 环境及 Android Termux

---

## 🚀 使用方法

### 1️⃣ 环境准备

- **操作系统**：Linux / macOS / Android (Termux)
- **必备工具**：`curl` **或** `wget`、`md5sum`（通常已内置）
- **权限**：脚本需具有执行权限

```bash
chmod +x kuaishou_share.sh
```

2️⃣ 运行脚本

```bash
./kuaishou_share.sh
```

3️⃣ 交互输入

· 粘贴任意文本：将包含快手短链的文本粘贴到终端（例如：https://v.kuaishou.com/AbCdEf 或整段描述）
· 分享次数：输入需要模拟的分享次数（正整数，如 10）

脚本会自动执行并发请求，并在终端实时显示进度。

---

📦 安装示例（Android Termux）

```bash
pkg update && pkg install curl
git clone https://github.com/your-username/kuaishou-share.git
cd kuaishou-share
chmod +x kuaishou_share.sh
./kuaishou_share.sh
```

---

⚙️ 核心逻辑说明

模块 说明
链接提取 使用正则表达式从用户输入中提取 v.kuaishou.com 短链
作品 ID 解析 先尝试从 URL 参数获取，若失败则跟随重定向获取最终 photoId
请求伪装 动态生成 User-Agent、X-Forwarded-For、Cookie，模拟真实浏览器
签名生成 依据快手 API 规则生成 _nonce、_timestamp、_signature 字段
并发控制 通过后台进程 + 轮询实现并发，最大并发数固定为 5（可自行调整）
结果判断 根据 API 返回的 "result":1 判断分享是否成功

---

⚠️ 注意事项

· 合法使用：本工具仅供学习交流，请勿用于恶意刷量或违反平台规则的行为。
· 风险提示：频繁调用可能导致账号被限制或封禁，请合理控制频率。
· 网络要求：需保持网络通畅，建议使用稳定的代理环境。
· 脚本修改：源代码开放，您可根据需要调整并发数、延迟范围等参数。

---

📝 脚本参数调整（高级）

如需修改默认并发数或随机延迟范围，可编辑脚本中以下变量：

```bash
max_jobs=5          # 最大并发数
delay=$(rand_int 15) # 随机延迟（单位：0.1秒，此处生成1~15）
```

---

🤝 贡献与反馈

· 欢迎提交 Issue 或 Pull Request 改进脚本。
· 如有问题，可联系邮箱：support@xioru.com

---

📄 许可证

本脚本遵循 MIT License 开源协议，可自由使用、修改和分发，但需保留版权声明。

---

💖 支持与赞赏

如果这个项目对您有帮助，欢迎点个 Star（⭐）表示支持！

签名：传奇的QX

☕ 请作者喝杯咖啡

如果您觉得本项目对您有帮助，可以扫下面的赞赏码支持一下，您的鼓励是我持续更新的动力！

<img src="https://wkphoto.bj.bcebos.com/d009b3de9c82d158eccd14ea900a19d8bc3e4219.jpg" alt="赞赏码" width="200" />
<img src="https://wkphoto.bj.bcebos.com/d439b6003af33a873cc74d41d65c10385243b5c7.jpg" alt="赞赏码" width="200" />
---

Enjoy! 🎉

```
