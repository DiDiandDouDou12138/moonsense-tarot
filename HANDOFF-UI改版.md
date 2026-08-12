# 交接：慕月 Moonsense · UI 风格改版

> 给接手改 UI 的 Claude Code。本文只讲**改这个项目的 UI 需要知道什么**。
> 产品定位、功能取舍、内容合规红线看同目录的 `HANDOFF.md`（**第 6 节红线必读**）。
> 站点已上线并接了自动部署，改动会真的影响线上，往下看第 1 节。

---

## 0. 三十秒速览

- 站点**已上线**：https://moonsense.mimoris.cn （阿里云 OSS）
- **改 `site/index.html`**，不是根目录那个 `muyue-tarot-demo.html`
- `git push` 到 `main` = 直接上线。想随便试就**开分支**
- **绝对不能引入任何外链资源**（CDN 字体、图床），流水线会拦下来并中止部署
- 零依赖、零构建，改完用 `python3 -m http.server` 看效果

---

## 1. 改动会不会影响线上？

**会，而且是自动的。** 推送到 `main` 分支就触发 GitHub Actions 部署到阿里云，约 30 秒生效（入口页设了 `no-cache`，用户刷新即见新版）。

### 安全的改法

```bash
# 开分支随便折腾，流水线只认 main，分支上推多少次都不会碰线上
git checkout -b ui-redesign
# ...改 site/index.html...
git add -A && git commit -m "UI 改版：xxx" && git push -u origin ui-redesign
```

满意了再合并：

```bash
git checkout main && git merge ui-redesign && git push   # 这一步才上线
```

### 万一推错了想回滚

```bash
git revert HEAD && git push          # 撤销最后一次提交，自动重新部署回旧版
```

或者回到某个已知好的版本：

```bash
git log --oneline -- site/           # 找到那次提交的 sha
git checkout <sha> -- site/ && git commit -m "回滚 UI" && git push
```

线上永远等于 `main` 分支 `site/` 目录的内容，没有别的状态。

---

## 2. 改哪个文件 —— 最容易踩的坑

仓库里有**两个 HTML**，长得几乎一样：

| 文件 | 用途 | 改它有用吗 |
|---|---|---|
| **`site/index.html`** | **部署产物，线上跑的就是它** | ✅ **改这个** |
| `muyue-tarot-demo.html` | 原始单文件（资源全走外链），留作对照 | ❌ 改了线上没反应 |

两者只差 19 行，全是资源路径（外链 → 本地路径），**结构、样式、逻辑完全一致**。

`HANDOFF.md` 是资源本地化之前写的，里面提到的"单文件"指的是后者。**读它理解产品和结构，但动手时改 `site/index.html`。**

改完如果想让两个文件不脱节，可以顺手把同样的改动同步回 `muyue-tarot-demo.html`；嫌麻烦就不管它，不影响线上。

---

## 3. 本地怎么预览

```bash
python3 -m http.server 8777 --directory site
```

打开 http://localhost:8777

⚠️ **不能直接双击 `site/index.html`。** `file://` 协议下浏览器会因 CORS 拒绝加载本地字体文件，你会看到标题变成系统宋体，误以为是自己把样式改坏了。

---

## 4. 设计系统 —— 改样式前先读这段

所有颜色、字体、圆角、阴影都收在 `<style>` 开头的 `:root` 里。**改配色优先改这里的变量，别在具体规则里写死颜色**，否则改一处漏十处。

```css
--ink #2e2647        正文        --ink-soft #6b6289   次要文字
--violet #8b7be8     主色        --violet-deep #5b4bc4 主色深
--rose #f2809b       强调色块     --coral #f2643c      撞色
--gold #ffce3d       点缀色块     --mint #7bcfae       辅助
--cobalt #4a5ad9     深色块
--mist #fbf6ef       页面底(奶油) --card #fffdfa       卡片底
--line #ebe3f5       描边        --lilac #f3edfd      浅紫底(tag/chip)
--gold-ink #8a6a10   浅底上的金色「文字」
--price #c9316b      价格数字
--serif  Noto Serif SC   标题、价格、数字
--sans   Nunito + PingFang SC   正文
--radius 18px
--shadow 0 10px 30px rgba(91,75,196,.12)   普通卡片投影
--glow   0 0 0 2px #fff, 0 10px 28px rgba(91,75,196,.20)   白描边+投影
--sky    三层 radial-gradient，紫→粉→黄，用于深色画面区
--grain  feTurbulence 内联 data URI，颗粒质感
```

⚠️ **色块色 ≠ 文字色。** `--gold`（1.38:1）和 `--rose`（2.48:1）直接当小字颜色对比度不达标，
文字请用 `--gold-ink` / `--price`；金底上的文字用 `#5a4300`，星级字符用 `#9c6b00`。

**质感工具类**：`.grain`（颗粒，必须配 `isolation:isolate`）、`.twinkle`（星芒，浅底上要加 `.warm` 用金色，白色会隐形）。

> 这套配色是 2026-08「星尘静物」改版引入的。改版**尚未完成**（还剩四个页面和插画槽位），
> 进行中的完整状态、待办和约束见 [`HANDOFF-UI改版-进行中.md`](HANDOFF-UI改版-进行中.md)。

**已有组件类，加新组件请复用，别另起一套**：
`.card-box`（通用卡片）、`.btn-primary` / `.btn-ghost` / `.btn-pay`、`.chip`、`.tag`、`.eyebrow`

**`--serif` 用在哪**（改字体前先知道影响面）：`h1/h2/h3`、`.logo`、牌名 `.cname`、所有价格（`.price-line b` / `.prow .price` / `.cinfo .cprice` / `.cart-foot .ctotal`）、`.stats div b`、支付面板的 `.ptitle` 和 `.amount`。

**视觉风格是定过的**：清新治愈，不是暗黑神秘。原因见 `HANDOFF.md` 第 2 节——目标用户九成是年轻女性，且这样能天然规避"封建迷信"的刻板印象。要推翻这个方向请先跟用户确认，别自己改成暗黑风。

---

## 5. 三条硬约束

### 5-1 绝对不能引入外链资源 ⚠️ 最重要

`fonts.googleapis.com`、`fonts.gstatic.com`、`commons.wikimedia.org` **在中国大陆访问不了**，`images.unsplash.com` 很慢。站点当前是**零外链**的，所有字体和图片都在 `site/assets/` 下。

**流水线里有自检，检测到这些域名会直接中止部署**，不会让残缺版本上线：

```bash
grep -qE 'https://(fonts\.(googleapis|gstatic)|images\.unsplash|commons\.wikimedia)\.com' site/index.html
```

所以改 UI 时随手加一行 `<link href="https://fonts.googleapis.com/...">` 是行不通的——本地看着好好的，一推就红。

### 5-2 想换字体？必须本地化

现有字体在 `site/assets/fonts/`：106 个 woff2 切片 + `fonts.css` + 两份 OFL 许可证。Google Fonts 按 `unicode-range` 切片，浏览器只下用得到的几片（实测首屏 14–19 片）。

换字体的正确做法：

```bash
# 1. 取 CSS（要带桌面版 UA，否则拿到的是 ttf 而非 woff2）
curl -s -A 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0 Safari/537.36' \
  'https://fonts.googleapis.com/css2?family=新字体名:wght@400;700&display=swap' -o gf.css

# 2. 下载全部切片
grep -oE 'https://fonts\.gstatic\.com/[^)]+woff2' gf.css | sort -u \
  | xargs -P 12 -n1 curl -sfL -O

# 3. CSS 里的 URL 改成相对路径
sed -E 's#url\(https://fonts\.gstatic\.com/[^)]*/([^/)]+\.woff2)\)#url(\1)#g' gf.css \
  > site/assets/fonts/fonts.css
```

⚠️ **字体文件名里含点**（形如 `H4chBXe....100.woff2`）。提取文件名时正则要用 `url\(([^)]+\.woff2)\)` 抓整串，用 `[A-Za-z0-9_-]+\.woff2` 只会截到最后一段，然后你会得到一堆假的 404。

换完记得把不用的旧字体文件删掉，并保留新字体的 OFL/许可证文件。

### 5-3 内容合规红线照旧

见 `HANDOFF.md` 第 6 节。改 UI 一般碰不到文案，但如果顺手改了措辞，注意：

- 禁止「改命/驱邪/开光/化解厄运」这类词
- 逆位解读一律写成**提醒式**，不做凶兆式恐吓
- 页脚的免责声明和图片来源声明**不要删**（版权与合规都靠它）

---

## 6. 改完的验收清单

```bash
python3 -m http.server 8777 --directory site
```

- [ ] 桌面端首页排版正常，标题是**衬线体**（退回宋体 = 字体没加载，多半是用了 `file://` 或改坏了路径）
- [ ] 窄到 **375px** 看移动端，导航、卡片、「← 返回」都不破版
- [ ] 抽牌页连抽十几次：牌面图正常显示、正逆位都出现过、不出重复牌
- [ ] 星座运势页 12 个星座切换正常
- [ ] 塔罗师列表筛选 + 点进个人主页
- [ ] 好物间 6 张商品图全部正常
- [ ] 购物袋：加购 → 数量加减到 0 → 空状态
- [ ] 浏览器控制台 Network 面板：**没有任何指向 googleapis / gstatic / wikimedia / unsplash 的请求**
- [ ] 控制台无红色报错

最后一条可以直接跑：

```js
performance.getEntriesByType('resource').filter(r => !r.name.includes('localhost:8777'))
// 应该返回空数组
```

---

## 7. 部署与线上信息

| 项 | 值 |
|---|---|
| 线上地址 | https://moonsense.mimoris.cn |
| 备用地址 | https://didianddoudou12138.github.io/moonsense-tarot/ （`github.io` 大陆访问不稳，仅海外分享） |
| 仓库 | `DiDiandDouDou12138/moonsense-tarot` |
| 部署 | 推 `main` 自动触发；手动触发 `gh workflow run deploy-oss.yml` |
| 承载 | 阿里云 OSS，Bucket `moonsense-web` / `cn-hangzhou` |

部署细节和运维事项见 `deploy/部署说明.md`。

> **唯一的定期事项**：SSL 证书是阿里云免费证书，**3 个月到期且不自动续**，过期后全站变「不安全」警告。

---

## 8. 别顺手做的事

- **别引入框架/构建工具**（React、Vite、Tailwind…）。零依赖单文件的可移植性是这个 Demo 的优点之一，除非用户明确要求迁移，否则不要因为技术偏好动它。
- **别改 `.github/workflows/`**，除非确实要调部署行为。
- **别删 `muyue-tarot-demo.html`**，它是本地化前的对照版本。
- **别把 `site/assets/` 里的图片换成外链**来"减小仓库体积"——那正是这次部署要解决的问题。
