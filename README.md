# 🍼 保姆级教程：0 成本用 New API 做自己的 AI 网关（部署在 Hugging Face）

## 这个教程能帮你做到什么？

把你自己手里的**多个 AI 平台 API Key**（智谱、Gemini、DeepSeek……）统一收编到一个"网关"里，然后：

- 一个入口地址、一把假 Key，你的真实 Key 永不暴露
- 按**分组**管理（智谱一组、Gemini 一组）
- 组内 key 按**优先级**调用（先用优先级高的，失败自动换下一把）
- 同一个对话**固定走同一把 key**（粘性会话，省缓存钱）
- 全程 **0 元**，跑在 Hugging Face 免费容器上

---

## 目录

| 阶段 | 内容 | 要不要翻墙 |
|---|---|---|
| 0 | 认识几个名词（先读！） | - |
| 1 | 注册 GitHub 和 Hugging Face | 注册HF要 |
| 2 | 准备项目文件 | 不用 |
| 3 | 推代码到 GitHub | 不用 |
| 4 | Hugging Face 创建 Space | 要 |
| 5 | 初始化 New API 后台 | 不用 |
| 6 | 建分组 | 不用 |
| 7 | 添加渠道（核心！） | 不用 |
| 8 | 开启粘性会话（核心！） | 不用 |
| 9 | 建令牌（给客户端用的假Key） | 不用 |
| 10 | 客户端接入测试 | 不用 |
| 11 | 保活防休眠 | 不用 |
| 12 | 数据持久化（推荐） | 要 |
| 13 | 日常使用 & 排障 | - |

---

# 阶段 0：先认识几个名词（3 分钟）

| 名词 | 大白话解释 |
|---|---|
| **API Key** | 平台给你的"钥匙串密码"，比如智谱的 `xxxxxxxx.gw` 开头的串、Gemini 的 `AIza...` 开头的串。别人拿到它就能花你的钱，所以不能泄露。 |
| **网关（Gateway）** | 一个"中转站"。你的客户端只连它，它再偷偷用你的真实 Key 去连上游平台。好处：真实 Key 不暴露、能统一管理。 |
| **New API** | 我们用的网关软件（开源，免费）。是一个基于 one-api 的增强版，界面是中文网页后台。 |
| **Hugging Face（HF）** | 国外免费托管 AI 项目的网站。我们借用它的免费 Docker 容器，24 小时跑 New API。 |
| **Space** | HF 上"一个容器"的叫法。你建一个 Space，里面跑着 New API，获得一个公网网址。 |
| **Docker** | 一种"打包好的软件"。我们把 New API 打包进一个镜像，Space 按我们的 Dockerfile 跑起来。 |
| **分组（Group）** | 给 key 贴的"部门标签"。比如智谱的 key 都贴"zhipu"，Gemini 都贴"gemini"。 |
| **渠道（Channel）** | 网关里的一条"线路"。**我们规定：1 把 key = 1 个渠道**，这样粘性会话才能生效。 |
| **令牌（Token）** | 给客户端用的"假 Key"。客户端拿它连网关，网关验明正身后再转真实 Key 出去。 |
| **粘性会话** | 同一个对话的所有请求，都固定发给同一把 key（前提：这把 key 第一次成功过）。这样上游的"缓存"能复用，省钱、也稳。 |

> 记住一个关系：**客户端 → 令牌(假Key) → 网关 → 渠道(真实Key) → 上游平台**

---

# 阶段 1：注册账号

## 1.1 注册 GitHub（免费）
1. 打开 <https://github.com>
2. 点 **Sign up** → 填邮箱、密码、用户名 → 完成邮箱验证
3. 记下你的用户名（后面会用到）

## 1.2 注册 Hugging Face（免费，这一步要翻墙）
1. 🧱 打开 <https://huggingface.co>
2. 点 **Sign Up** → 填邮箱、密码 → 去邮箱点验证链接
3. 记下你的用户名（后面会用到）

> 如果打不开，挂上代理。注册完日常使用 `*.hf.space` 网址不需要翻墙（你之前已实测可达）。

---

# 阶段 2：准备项目文件

本教程的代码文件已经帮你准备好了，路径在：

```
/home/xiaotong/oc/one-api-hf-space/
├── Dockerfile      # 告诉 HF 怎么跑 New API
└── README.md       # 就是本教程
```

在 WSL 里确认一下：

```bash
cd /home/xiaotong/oc/one-api-hf-space
ls
```

能看到 `Dockerfile` 和 `README.md` 就行。

`Dockerfile` 内容（不用改，看懂即可）：

```dockerfile
FROM calciumion/new-api:latest   # 用 New API 官方镜像
ENV TZ=Asia/Shanghai             # 时区设成上海
WORKDIR /data                    # 数据目录
EXPOSE 7860                      # HF 要求的端口
CMD ["/new-api", "--port", "7860", "--log-dir", "/data/logs"]  # 启动命令，监听7860端口
```

---

# 阶段 3：推代码到 GitHub

## 3.1 在 GitHub 网页上建一个空仓库
1. 打开 <https://github.com/new>
2. **Repository name** 填：`one-api-space`
3. 选 **Public**（HF 需要公开读）
4. 其他都默认，点绿色 **Create repository**
5. 建好后网页会显示一个空仓库的页面，先放着

## 3.2 在本机（WSL）把代码推上去

先设置你的 git 身份（只第一次要做，用自己的昵称和邮箱）：

```bash
git config --global user.name "你的名字"
git config --global user.email "你的邮箱"
```

然后在项目目录执行：

```bash
cd /home/xiaotong/oc/one-api-hf-space
git init
git add .
git commit -m "New API on HF Spaces"
git branch -M main
git remote add origin https://github.com/你的用户名/one-api-space.git
git push -u origin main
```

- 第 4 行 `你的用户名` 换成 3.1 里 GitHub 的用户名
- 推送时会弹窗让你登录 GitHub → 选 **Sign in with your browser** 用网页登录即可（比输密码简单）
- 推完刷新 GitHub 那个仓库页面，能看到 `Dockerfile` 和 `README.md` 就成功了

---

# 阶段 4：Hugging Face 创建 Space（要翻墙）

## 4.1 创建 Space
1. 🧱 打开 <https://huggingface.co/new-space>
2. 填写：
   - **Owner**：你的 HF 用户名
   - **Space name**：填 `one-api`
   - **License**：选 `MIT`
   - **Select the Space SDK**：下拉框选 **Docker**
   - **Docker template**：默认 `Dockerfile` 就行
   - **Space hardware**：保持默认 **Free CPU basic**（免费）
3. 点绿色 **Create Space**
4. 等它跳转到 Space 页面，自动开始构建

## 4.2 关联你的 GitHub 仓库
1. 进入 Space 后，点右上角 **Settings**（齿轮图标）
2. 找到 **Repository / Build** 区域
3. 选 **Connect your repository** → 选 **GitHub** → 授权后选你刚建的 `one-api-space` 仓库
4. 保存后它会自动重新构建

> 关联之后，以后你在 GitHub 推代码更新，Space 会自动跟着重新构建（部署完成时用）。

## 4.3 等构建完成（重要：要有耐心）
- 第一次要下载 New API 镜像，一般 **3~10 分钟**
- 页面右上角有状态：`Building` → `Running`
- 变 `Running` 后，点页面上方的 **App** 标签，能看到网址：
  `https://你的hf用户名-one-api.hf.space`

## 4.4 确认能访问
浏览器打开上面那个网址，会看到 New API 的登录页，说明**部署成功**。

> 万一构建失败：点 **Settings → Build logs** 看日志；最常见是没选 Docker SDK 或仓库没关联对。

---

# 阶段 5：初始化 New API 后台

1. 打开你的 Space 网址 `https://你的hf用户名-one-api.hf.space`
2. 第一次访问会自动跳到**初始化页**，设置管理员：
   - 用户名：`root`
   - 密码：**填一个强密码**（重要！这个后台能改你所有配置）
3. 保存后自动登录，进入管理后台
4. 后台是中文的，左上角有侧边栏：渠道、令牌、日志、系统设置……

> ⚠️ 密码一定要记好。默认 SQLite 数据存在容器里，Space 重启一般不丢，但重建会丢（阶段 12 解决）。

---

# 阶段 6：建分组（给你的 key 分部门）

1. 左侧菜单点 **分组**（或 **系统设置** 里找「分组管理」）
2. 点 **新建分组**，添加两个：
   - `zhipu` → 说明写"智谱 Key 池"
   - `gemini` → 说明写"Gemini Key 池"
3. 保存

> 分组就是"部门标签"。后面渠道和令牌都靠它隔离/归属。

---

# 阶段 7：添加渠道（核心！1 把 key = 1 个渠道）

## 7.1 打开渠道页
左侧菜单点 **渠道** → 右上角点 **添加渠道**

## 7.2 逐个添加你的真实 Key

假设你有这些 key：智谱 2 把、Gemini 2 把。

### 智谱 key #1（主 key）
- **类型**：选 `智谱`
- **名称**：`zhipu-A`
- **API 地址**：`https://open.bigmodel.cn/api/paas/v4`（通常类型选智谱后自动带出，检查一下）
- **密钥（Key）**：粘贴你智谱的真实 key
- **分组**：`zhipu`
- **优先级**：`100`（数字越大越优先）
- **模型**：选智谱你常用的模型（如 `glm-4-plus`）
- 保存后点 **测试** → 显示绿色/可用即成功

### 智谱 key #2（备用）
- **类型**：智谱；**名称**：`zhipu-B`
- **密钥**：第二把智谱 key
- **分组**：`zhipu`
- **优先级**：`80`（比主 key 低，平时不用，主 key 失败才轮到他）

### Gemini key #1（主）
- **类型**：选 `Google Gemini`
- **名称**：`gemini-D`
- **API 地址**：`https://generativelanguage.googleapis.com`
- **密钥**：`AIza...` 开头的 Gemini key
- **分组**：`gemini`
- **优先级**：`100`

### Gemini key #2（备用）
- **类型**：Gemini；**名称**：`gemini-E`；**分组**：`gemini`；**优先级**：`80`

**总结这个表：**

| 渠道名 | 真实Key来源 | 分组 | 优先级 | 作用 |
|---|---|---|---|---|
| zhipu-A | 智谱key1 | zhipu | 100 | 主 |
| zhipu-B | 智谱key2 | zhipu | 80 | 备 |
| gemini-D | Gemini key1 | gemini | 100 | 主 |
| gemini-E | Gemini key2 | gemini | 80 | 备 |

> **为什么 1 把 key 要单独建 1 个渠道？** 因为 New API 的"粘性会话"是粘在**渠道**上的。1 渠道=1 key，粘住渠道就等于粘住 key。如果一把 key 混在渠道里多把并排，它只会随机轮询，粘不住。

## 7.3 失败自动降级是怎么来的？

New API 渠道优先级逻辑（自动的，不用配）：
1. 请求来了，先在**可用**渠道里挑**优先级最高**的
2. 这把 key 失败/限流/报错 → 自动换**下一优先级**的渠道
3. 再失败再换……全失败才报错

所以你只要把优先级数字排好，降级就是自动的。

---

# 阶段 8：开启粘性会话（核心！让对话固定走一把 key）

## 8.1 找到渠道亲和性设置
左侧菜单 → **系统设置** → 找到 **渠道亲和性**（Channel Affinity）区域

## 8.2 开启并配置

| 配置项 | 填什么 | 为什么 |
|---|---|---|
| 启用（开关） | ✅ 打开 | 总开关 |
| 成功后切换亲和 | ✅ 打开 | 第一把失败后，换到新渠道成功，就粘到新渠道上 |
| 失败后重试其他渠道 | ✅ 打开（即 `skip_retry_on_failure` 设为 false） | 允许亲和渠道失败后去试别的渠道（否则一失败就返回） |
| 默认 TTL | `600`（秒） | 粘性记住多久；600 秒=10 分钟没动静就重新按优先级挑 |
| 渠道关闭后保留亲和 | ❌ 关闭 | 渠道被禁后别再粘它，赶紧走正常调度 |
| key 来源（亲和键） | 选 `user`（请求体的 user 字段）或请求头 `X-Session-Id` | 用"哪个值"判断是不是同一对话 |

## 8.3 粘性会话是怎么工作的？（理解这个就懂了）

```
客户端发请求(带 user="conversation-001")
   │
   ▼
网关查"conversation-001 之前成功用过哪个渠道？"
   ├─ 有记录 → 直接用那个渠道（比如 zhipu-A）→ 成功
   ├─ 没记录 → 按优先级选最高（zhipu-A）→ 成功 → 记下"conversation-001 → zhipu-A"
   │
   └─ 记录里的渠道失败 → 换下一优先级 → 新渠道成功 → 更新记录
```

效果：
- 对话第一次请求：按优先级选最好的 key
- 后面所有请求：都固定走这把 key（缓存命中、省钱）
- 这把 key 挂了：自动切下一把，且后续固定新的

---

# 阶段 9：建令牌（给客户端用的假 Key）

1. 左侧菜单 → **令牌** → 右上角 **添加令牌**
2. 填写：
   - **名称**：`personal`
   - **令牌分组**：`auto` ← **重要！**（官档：设为 auto 时按优先级顺序自动选可用分组，适合跨分组容灾）
   - **模型权限**：全选（或勾你常用的模型）
   - **过期时间**：留空（永不过期）
   - **额度**：默认无限，不用改
3. 点保存
4. 保存后**只显示一次**的令牌值就是你的"假 Key"，形如 `sk-xxxxxxxx`
   - 复制保存好（关掉页面就不给看了，只能重置）

> 令牌分组 `auto` 是官方推荐的跨分组容灾姿势：它会在 zhipu、gemini 等分组里按优先级自动挑一个可用的。

---

# 阶段 10：客户端接入 & 测试

## 10.1 先在命令行验证网关通不通

```bash
curl https://你的hf用户名-one-api.hf.space/v1/chat/completions \
  -H "Authorization: Bearer sk-你的假key" \
  -H "Content-Type: application/json" \
  -d '{"model":"glm-4-plus","messages":[{"role":"user","content":"你好"}],"user":"test-001"}'
```

看到返回一段 JSON（里面有 `content`）就说明**全部打通了**。

## 10.2 代码接入（OpenAI SDK 示例）

```python
from openai import OpenAI

client = OpenAI(
    api_key="sk-你的假key",                                  # 令牌，不是真实key
    base_url="https://你的hf用户名-one-api.hf.space/v1",     # 网关地址
)

resp = client.chat.completions.create(
    model="glm-4-plus",
    messages=[{"role": "user", "content": "你好"}],
    user="conversation-001",   # ← 同一对话固定同一个值 = 粘性会话的开关
)
print(resp.choices[0].message.content)
```

**关键点**：`user` 参数是粘性会话的开关。同一个对话全程用同一个 `user` 值；不同对话用不同值。

> 能自定义请求头的客户端（如 Cherry Studio、NextChat、Claude Code），可以发 `X-Session-Id` 头代替 `user`，效果一样。

## 10.3 验证粘性会话是否生效

1. 用同一 `user` 连续发 3 次请求
2. 左侧菜单 → **日志** → 查看这几次请求
3. 应该看到它们**都命中了同一个渠道**（如 `zhipu-A`）→ 粘性成功 ✅
4. 把 zhipu-A 渠道**禁用**再发一次 → 会自动命中 zhipu-B ✅（降级成功）

---

# 阶段 11：保活（防 Space 休眠）

HF 免费 Space 长时间没访问会休眠，休眠后首次访问要等它醒（几十秒）。用 UptimeRobot 每 5 分钟探活，让它一直醒着。

1. 注册 <https://uptimerobot.com>（免费档够用）
2. 点 **Add New Monitor**：
   - Monitor Type：`HTTP(S)`
   - Friendly Name：`my-new-api`
   - URL（or IP）：`https://你的hf用户名-one-api.hf.space`
   - Monitoring Interval：`5 minutes`
   - Keyword Type：`Exists`，Keyword：`登录`（或 `Login`）
3. 点 **Create Monitor**
4. 之后每 5 分钟它访问一次你的 Space，Space 不再休眠

> 只要 Space 一直有流量，构建状态保持 Running。这是最省事的方案。

---

# 阶段 12：数据持久化（推荐，防止配置丢失）

**问题**：默认 New API 数据存 SQLite 在容器里。Space 更新镜像或重建时可能丢配置。
**解决**：把数据库换成免费的 Supabase PostgreSQL，配置全存云端。

## 12.1 注册 Supabase（免费，要翻墙）
1. 🧱 打开 <https://supabase.com> → 注册 → 登录
2. 点 **New project**：
   - Name：`new-api`
   - Database Password：设一个（记好）
   - Region：选离你近的（如 Singapore / Tokyo）
3. 等几分钟创建完成

## 12.2 拿连接串
1. 项目页 → 左侧 **Connect**
2. 复制 **Pooler 连接串**（URI 格式），形如：
   `postgresql://postgres.xxxxxx:你的密码@aws-0-xxx.pooler.supabase.com:6543/postgres`
3. 把它里的 `你的密码` 换成你 12.1 设的数据库密码

## 12.3 填到 HF Space
1. HF Space → **Settings** → **Variables and secrets**
2. 点 **New secret**：
   - Name：`SQL_DSN`
   - Value：上面那串连接串
3. 保存 → Space 自动重启
4. 重启后 New API 会把配置存进 Supabase，以后重建 Space 也不丢

> 重启后需重新登录后台（数据已迁移到云端）。之前加的渠道如果没显示，说明迁移的是新库；建议先在空状态配好再启用。

---

# 阶段 13：日常使用 & 常见问题

## 13.1 我平时怎么用？
- 客户端只填：`base_url = https://你的用户名-one-api.hf.space/v1`、`api_key = sk-你的假key`
- 想加新 key：后台 → 渠道 → 添加渠道（分组、优先级填好）→ 测试通过即可，客户端零改动
- 想让某 key 下线：后台 → 渠道 → 禁用（优先级自动跳过它）

## 13.2 常见问题

| 现象 | 原因 | 解决 |
|---|---|---|
| 打开网址一直转圈/显示 Error | Space 在构建或休眠 | 等几分钟，或先用 UptimeRobot 保活 |
| 渠道测试报错 | key 填错 / 地址不对 / 该平台需翻墙 | 核对 key、地址；Gemini 测试可能需容器侧网络 |
| 请求 401 | 令牌假 key 写错 / 过期 | 回令牌页重置，或新建令牌 |
| 请求 404 找不到模型 | 模型名和渠道里配的不一致 | 检查模型名；令牌模型权限是否勾选 |
| 每次都换 key（粘性没生效） | 没传 `user` / 亲和没开 / TTL 太短 | 传 `user`；检查阶段 8 开关；TTL 调大 |
| 一个 key 挂了请求直接报错 | 优先级没配 / 其他 key 不在同分组 | 检查所有渠道分组和优先级 |
| 页面提示登录已过期 | Space 重启了 | 重新登录后台即可（配置不丢） |

## 13.3 需要翻墙的环节回顾（一次性）
- 注册 Hugging Face、Supabase（🧱）
- HF 建 Space、看构建日志（🧱）

日常使用：`*.hf.space`、`open.bigmodel.cn`、`generativelanguage.googleapis.com` 都**不需要翻墙**（Gemini 上游直连你之前实测不行，但网关服务器在海外，由它直连没问题——你只需要保证浏览器能开你的 Space 页面）。

---

## 附录：完整配置速查表（收藏用）

```
网关地址 : https://你的用户名-one-api.hf.space/v1
客户端Key: sk-xxxx（令牌，分页 auto）

分组     : zhipu, gemini
渠道规则 : 1把真实key = 1个渠道；优先级数字大优先；失败自动降级

渠道亲和性: 启用✓ 成功后切换✓ 失败重试✓ TTL=600 user字段 渠道关闭不保留
```
