# 交接：慕月 Moonsense · UI 重新设计

> 给接手重新设计 UI 的 AI。
> **用户要的是：拿他的灵感图，从头设计一套新的视觉。不是延续任何已有方案。**
> 产品是什么、代码怎么组织，看 [`HANDOFF.md`](HANDOFF.md)（**第 6 节合规红线必读**）。
> 最后更新：2026-08-12

---

## 0. 三十秒速览

| 项 | 值 |
|---|---|
| 任务 | 根据用户提供的灵感图，**重新设计整站视觉** |
| 分支 | **自己开一个**，从 `main` 出发（见第 3 节）。`main` 就是现行线上版本，代码是干净的 |
| 改哪个文件 | **`site/index.html`**（单文件，845 行，HTML+CSS+JS 全内联） |
| 线上 | `https://moonsense.mimoris.cn` —— **推这个分支不会影响它** |
| 终点 | 用户满意 → **用户明确说「合并」** → 合进 `main` → 自动部署 |

**推你自己的分支不会上线。** 两条部署流水线都只认 `push` 到 `main`，且只在 `site/**` 有改动时触发（见 `.github/workflows/deploy-*.yml` 的 `branches` 与 `paths`）。

---

## 1. ⚠️ 先读这节：你的自由度在哪

这是整份文档最重要的一节。下面两张表把「必须遵守的技术/法律约束」和「上一版做过的设计选择」分开——**后者你可以完全推翻，别把它当成规范。**

### 1-A 必须遵守（碰了会出事）

| 约束 | 为什么 |
|---|---|
| **零外链资源** | `fonts.googleapis.com` / `fonts.gstatic.com` / `commons.wikimedia.org` 在中国大陆访问不了，`images.unsplash.com` 很慢。**流水线有自检，检测到就中止部署。** 所有字体图片必须在 `site/assets/` 下 |
| **牌面图只能用 1909 原版 RWS 扫描件** | 公有领域。Universal Waite、Radiant Rider-Waite 等现代重绘版**仍在版权保护期**。也别用 AI 生成的塔罗牌面冒充 |
| **零依赖、零构建** | 不引 React / Vue / Vite / Tailwind / 任何 npm 包或 CDN。单文件可移植性是这个 Demo 的卖点之一 |
| **文字对比度达标** | 正文 ≥4.5:1，大字（≥24px 或 ≥18.7px 粗体）≥3:1。第 6 节有自查脚本 |
| **内容合规红线** | 见 [`HANDOFF.md`](HANDOFF.md) 第 6 节。禁「改命/驱邪/开光/化解厄运」；逆位解读一律**提醒式**不做凶兆恐吓；页脚免责声明和素材来源声明**不能删** |
| **不改 `.github/workflows/`** | 除非确实要调部署行为 |
| **不删 `muyue-tarot-demo.html`** | 资源本地化前的对照版 |
| **所有图片保留 `onerror` 回退** | 项目既有惯例，断图不能破版 |
| **不动 `<script>` 里的业务逻辑** | 抽牌随机算法、路由、购物袋计算都是调好的。你只改视觉。**唯一例外**：数据数组里的视觉字段（如 `PRODUCTS[].bg` 的占位渐变）可以跟着配色改 |

### 1-B 你可以自由推翻的（上一版的设计选择，不是规范）

| 上一版是什么 | 你可以 |
|---|---|
| 主色紫 `#7c6baf`、玫红、哑金那套配色 | **随便换**，以灵感图为准 |
| `--radius: 18px` 的圆角、卡片阴影风格 | 随便换 |
| Hero 左文右卡片的布局、三步说明的排布 | 随便改版式 |
| 字体 Noto Serif SC + Nunito | **可以换，但有成本**——见第 4 节的本地化流程 |
| 「清新治愈而非暗黑神秘」的大方向 | 这是产品决策（目标用户九成年轻女性，也规避「封建迷信」刻板印象）。**用户给的灵感图本身就是明亮梦幻的，所以大概率不冲突。真要往暗色走，先问用户。** |

### 1-C 有一版探索过的方案，可以看，但**不必遵守**

之前有一版叫「星尘静物」的改版做到一半（首页 + 抽牌页），停在 [PR #1](https://github.com/DiDiandDouDou12138/moonsense-tarot/pull/1)（**已关闭，未合并**），代码保留在 `ui-redesign` 分支上作探索记录。

**用户明确表示不按那条路继续做。** 你不需要读它，更不要照抄。列在这里只是因为里面有两条**跟设计方向无关的经验**可能对你有用：

1. **色块色不能直接当小字颜色。** 高饱和的黄、粉当色块很好看，直接拿来写 12–13px 的小字会掉到 1.4–2.5:1，读不了。做法是同一个色相备两个值：色块用亮的，文字用加深版。
2. **深色渐变上的白色星芒/高光，换到浅色底上会完全隐形。** 装饰元素要按所在底色准备两个版本。

如果你想看那版长什么样：`git diff main..ui-redesign -- site/index.html`。看完请回到你自己的方案。

---

## 2. 灵感图怎么拿

**灵感图不在仓库里，也不会放进仓库。**

原因：那是 Behance 上某位设计师的作品截图，**版权属于原作者**。`DiDiandDouDou12138/moonsense-tarot` 是**公开仓库**，把别人的作品提交进去等于未经授权公开转载。

拿图的方式：

- **让用户直接把图发给你**（贴进对话），这是最可靠的
- 用户本机上的路径是 `<项目根目录>/网页风格灵感/`，5 张 PNG。如果你和用户在同一台机器上，可以直接读

⚠️ **同样地：灵感图里的插画不能搬到网站上。** 你能借鉴的是**风格**——配色关系、构图语言、材质感、造型语言——不是搬运画面。如果新设计需要插画素材，走这几条路：

- 用 CSS / SVG 自己画（零外链，最省事）
- 公有领域或免费许可图库（图必须下载到 `site/assets/` 下，不能外链）
- 让用户用生成工具出图给你（用户愿意做这件事，之前提过）

**如果最终引入了新的图片素材，记得在页脚的素材来源声明里加一行。**

---

## 3. 项目速览（你要改的东西长什么样）

### 先跑起来

**先开一个自己的分支,别直接在 `main` 上改**：

```bash
git checkout main && git pull && git checkout -b ui-v2
```

（分支名随便取，`ui-v2` 只是示例。）

```bash
python3 -m http.server 8777 --directory site
```

打开 http://localhost:8777 。**不能直接双击 `site/index.html`** —— `file://` 下浏览器因 CORS 拒绝加载本地字体，标题会退回宋体，很容易误判成自己改坏了。

### 文件结构

`site/index.html` 一个文件搞定，845 行：

```
第   8–283 行  <style>    ← 你主要改这里
第 285 行起    <body>     ← 六个 section.view，改版式动这里
第 440 行起    <script>   ← 数据数组 + 路由 + 业务逻辑，基本别动
```

### 六个页面

| id | 页面 | 关键组件 |
|---|---|---|
| `v-home` | 首页 | `.hero`、`.hero-cards`、`.grid3 .step`、塔罗师/好物预览 |
| `v-draw` | 每日一牌 | `.deck`、`.tcard`（3D 翻牌）、`.shuffle-layer`（洗牌动画）、`.result`、`.zodiac-box` |
| `v-readers` | 塔罗师列表 | `.filter-row .chip`、`.reader-grid .reader`、`.badge-cert` |
| `v-profile` | 塔罗师主页 | `.profile-top`、`.stats`、`.review` |
| `v-shop` | 好物间 | `.shop-grid .product`、`.pimg` |
| `v-cart` | 购物袋 | `.cart-row`、`.qty`、`.cart-foot`、`.cart-empty`（空状态） |

用 `.view.active` 切换显隐，`go(view, payload)` 跳转，`goBack()` 返回。

### 现有的设计变量（全在 `:root`，第 9 行）

```
--ink #3b3350 / --ink-soft #6f6789      正文 / 次要文字
--violet #7c6baf / --violet-deep #5a4b8f  主色
--rose #e8a6b8    强调（价格、CTA）
--gold #c9a86a    点缀（eyebrow、星级、认证徽章）
--mist #f7f4fb    页面底  --card #fff  --line #e6e0f0
--serif Noto Serif SC   --sans Nunito + PingFang SC
--radius 18px    --shadow 0 10px 30px rgba(90,75,143,.10)
```

**改配色请改这里的变量，别在具体规则里写死颜色**，否则改一处漏十处。

⚠️ 但要注意：**代码里还有一批写死的颜色扫不到**，换配色时要一起处理。已知的有：

- `.tcard .back` / `.scard` / `.side` 的紫色渐变（牌背、洗牌卡、侧边卡）
- `.tcard .front` 的浅色渐变、`.cimg` / `.fb` / `.ckey` 的 `#efeafa` 底
- `.pos-up` `#e4f2e8`/`#2f7a4f`、`.pos-rev` `#fbe9e9`/`#b0524f`（正逆位标签）
- `.dbox` / `.zread` 的 `#fdfcff`、`.zr-grid div` 的 `#f6f2fc`、`.tag` 的 `#efeafa`
- `.overlay` 的 `rgba(59,51,80,.45)`、`.btn-pay` 的 `#d98aa2`
- **`<script>` 里 `PRODUCTS[].bg`** 的占位渐变（`linear-gradient(150deg,#efeafa,#dcd2f2)` 这类）——在数据区不在 CSS 里，最容易漏

搜这几个值就能找全：`grep -n '#efeafa\|#fdfcff\|#f6f2fc\|#e4f2e8\|#fbe9e9\|#6a5a9e\|#4a3d7a\|#8f81bd\|#d98aa2' site/index.html`

### `--serif` 用在哪（换字体前先知道影响面）

`h1/h2/h3`、`.logo`、牌名 `.cname`、所有价格（`.price-line b` / `.prow .price` / `.cinfo .cprice` / `.cart-foot .ctotal`）、`.stats div b`、支付面板的 `.ptitle` 和 `.amount`。

---

## 4. 想换字体？必须本地化

现有字体在 `site/assets/fonts/`：106 个 woff2 切片 + `fonts.css` + 两份 OFL 许可证。Google Fonts 按 `unicode-range` 切片，浏览器只下用得到的几片（实测首屏 14–19 片）。

```bash
# 1. 取 CSS（要带桌面版 UA，否则拿到的是 ttf 而非 woff2）
curl -s -A 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0 Safari/537.36' \
  'https://fonts.googleapis.com/css2?family=新字体名:wght@400;700&display=swap' -o gf.css

# 2. 下载全部切片
grep -oE 'https://fonts\.gstatic\.com/[^)]+woff2' gf.css | sort -u | xargs -P 12 -n1 curl -sfL -O

# 3. CSS 里的 URL 改成相对路径
sed -E 's#url\(https://fonts\.gstatic\.com/[^)]*/([^/)]+\.woff2)\)#url(\1)#g' gf.css > site/assets/fonts/fonts.css
```

⚠️ **字体文件名里含点**（形如 `H4chBXe....100.woff2`）。提取文件名的正则要用 `url\(([^)]+\.woff2)\)` 抓整串；用 `[A-Za-z0-9_-]+\.woff2` 只会截到最后一段，然后你会得到一堆假的 404。

换完把不用的旧字体文件删掉，**保留新字体的 OFL/许可证文件**，并更新页脚和 `README.md` 的素材许可段落。

**中文字重很占体积**：现有三个字重共 6.4MB。如果只需要一个字重，别下三个。

---

## 5. 建议的工作节奏

用户的习惯是（他明确要求过的）：

- **改设计前先给方案讨论，用户同意再动手。** 别闷头改完一整站再给他看。
- 建议顺序：**先出配色和风格方案** → 用户点头 → **先改首页 + 抽牌页** → 用户确认方向 → 再铺其余四页。
- 出方案时给**能看的东西**（样式板、真实 HTML 截图），别只用文字描述颜色。
- 每次改完**跑语法检查 + 实机验证**再交付，别让用户自己去发现问题。
- 用户需要动手时**一次只给一步**，做完确认了再给下一步。

---

## 6. 验收清单

```bash
python3 -m http.server 8777 --directory site
```

- [ ] 桌面端首页排版正常，标题是**衬线体**（退回宋体 = 字体没加载，多半用了 `file://` 或路径改坏了）
- [ ] 窄到 **375px**：导航、卡片、「← 返回」都不破版
- [ ] 抽牌页连抽十几次：牌面图正常显示、正逆位都出现过、不出重复牌
- [ ] 星座运势页 12 个星座切换正常
- [ ] 塔罗师列表筛选 + 点进个人主页
- [ ] 好物间 6 张商品图全部正常
- [ ] 购物袋：加购 → 数量加减到 0 → 空状态
- [ ] 控制台**无红色报错**（包括图片 404）
- [ ] Network 面板：**没有任何指向 googleapis / gstatic / wikimedia / unsplash 的请求**

外链自检（流水线跑的同一条）：

```bash
grep -qE 'https://(fonts\.(googleapis|gstatic)|images\.unsplash|commons\.wikimedia)\.com' site/index.html && echo "❌ 含外链" || echo "✅ 零外链"
```

无外部请求自检（浏览器控制台跑）：

```js
performance.getEntriesByType('resource').filter(r => !r.name.includes('localhost:8777'))
// 应该返回空数组
```

### 对比度自查（新配色定下来后必跑）

```bash
python3 - <<'EOF'
def lum(h):
    h=h.lstrip('#'); c=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    c=[x/12.92 if x<=.03928 else ((x+.055)/1.055)**2.4 for x in c]
    return .2126*c[0]+.7152*c[1]+.0722*c[2]
def cr(a,b):
    la,lb=lum(a),lum(b); hi,lo=max(la,lb),min(la,lb); return (hi+.05)/(lo+.05)
# 把你的新配色填进来:(说明, 前景色, 背景色, 需要达到的比值)
# 正文/小字 4.5;大字(≥24px 或 ≥18.7px 粗体) 3.0
checks=[
  ('正文 on 页面底',      '#3b3350','#f7f4fb',4.5),
  ('次要文字 on 卡片',    '#6f6789','#ffffff',4.5),
  ('eyebrow 小字',        '#c9a86a','#f7f4fb',4.5),
  ('价格数字',            '#e8a6b8','#ffffff',4.5),
  ('认证徽章字 on 徽章底','#ffffff','#c9a86a',4.5),
]
for name,fg,bg,need in checks:
    r=cr(fg,bg); print(f"{'✅' if r>=need else '❌'} {r:5.2f}:1 (需 {need}) {name}")
EOF
```

> 注：上面填的是**现行配色**，跑出来 eyebrow / 价格 / 认证徽章三项就是不达标的（1.9–2.6:1）——这是旧版遗留问题。**你的新配色请把这几项一起修好。**

### 验证交互时的注意事项

**别用合成事件自欺欺人。** 合成 `pointerdown` 直接派发在目标元素上会跳过浏览器命中测试，而 bug 常常就出在那一步。正确做法：先 `document.elementFromPoint(x, y)` 确认命中的是谁，再用真实鼠标跑完整条链；点击前记得 `scrollIntoView`。

---

## 7. 合并与部署

**线上永远等于 `main` 分支 `site/` 目录的内容，没有别的状态。**

### ⚠️ 合并必须由用户拍板

用户明确要求过：**改动较大的任务在独立分支上做，合并回 `main` 必须等用户明确说「合并」**。

**不要自己合并，不要自己点 PR 上的按钮，不要自己 push 到 `main`。**

用户同意后：

```bash
git checkout main && git merge <你的分支名> && git push   # 这一步才上线
```

推上去后 GitHub Actions 自动同步到阿里云 OSS，约 30 秒生效（`index.html` 设了 `no-cache`，用户刷新即见新版）。

### 回滚

```bash
git revert HEAD && git push
```

### 部署后自查

```bash
curl -sI --noproxy '*' https://moonsense.mimoris.cn/index.html | grep -iE 'content-disposition|content-length|server'
```

**`Content-Disposition: attachment` 不出现**才算正常。另外**测线上永远用 `https://`** —— 用户家里的光猫劫持 80 端口，`http://` 会返回一个光猫管理页，别当成部署故障去查。

---

## 8. 已知的坑

- **`@media(max-width:560px)` 里有重复规则**：`.deck` 的 height（352px 后又 356px）、`.tcard,.scard` 的尺寸、`.cimg` 的 height 各写了两遍，后者覆盖前者。改移动端牌堆尺寸时注意改的是**后面那组**，或者干脆合并掉。
- **`PRODUCTS[].bg` 在 `<script>` 数据区**，换配色时 `:root` 扫不到它，最容易漏。
- **3D 翻牌卡（`.tcard`）用了 `transform-style: preserve-3d` + `backface-visibility`**。在这类元素内部加 `mix-blend-mode` 或滤镜类效果容易触发渲染问题，改牌面视觉时先小步验证。
- **`prefers-reduced-motion` 已经处理过**（洗牌动画、翻牌过渡、视图淡入都会关掉）。**新加的动画请一并加进那两条媒体查询**，别破坏无障碍。
- **免费 SSL 证书 3 个月到期且不自动续**，过期后全站变「不安全」警告。跟这次改版无关，但值得提醒用户。

---

## 9. 一句话总结

从 `main` 开一个自己的分支，拿用户的灵感图**从头设计**一套新视觉，只受第 1-A 节那几条技术和法律约束；先出方案给用户看，同意了再动手；改完跑第 6 节的验收清单；**最后等用户说「合并」**。
