# 交接：慕月 Moonsense · UI 改版「星尘静物」（进行中）

> 给接手把这次改版做完的 Claude Code / AI agent。
> **这是一个做到一半的任务**，本文说明做到哪了、还差什么、怎么做完、什么不能碰。
> 产品定位与合规红线看 [`HANDOFF.md`](HANDOFF.md)（**第 6 节必读**）；
> 项目通用的 UI 工作方式看 [`HANDOFF-UI改版.md`](HANDOFF-UI改版.md)。
> 最后更新：2026-08-12

---

## 0. 三十秒速览

| 项 | 值 |
|---|---|
| 分支 | **`ui-redesign`**（不是 `main`） |
| PR | [#1](https://github.com/DiDiandDouDou12138/moonsense-tarot/pull/1) —— **草稿状态，合并按钮锁死** |
| 起点 commit | `5578bd3` |
| 线上 | `https://moonsense.mimoris.cn` —— **仍是改版前的旧版，未受影响** |
| 已完成 | 全站配色 + 质感系统；**首页**、**抽牌页** |
| 未完成 | **塔罗师列表 / 个人主页 / 好物间 / 购物袋** 四页；**5 个插画槽位** |
| 终点 | 四页改完 + 插画处理完 → 用户确认 → 合并进 `main` → 自动部署 |

**推 `ui-redesign` 分支不会上线。** 部署流水线只认 `push` 到 `main`（[`.github/workflows/deploy-oss.yml:17`](.github/workflows/deploy-oss.yml)）。

---

## 1. 先跑这三条

```bash
git checkout ui-redesign && git pull
```

```bash
python3 -m http.server 8777 --directory site
```

打开 http://localhost:8777 。**不能直接双击 `site/index.html`** —— `file://` 下浏览器因 CORS 拒绝加载本地字体，标题会退回宋体，很容易误判成自己改坏了。

```bash
grep -qE 'https://(fonts\.(googleapis|gstatic)|images\.unsplash|commons\.wikimedia)\.com' site/index.html && echo "❌ 含外链" || echo "✅ 零外链"
```

最后这条是流水线自检的同一条命令。**引入外链会直接中止部署**，改之前先知道。

改的是 `site/index.html`（单文件，910 行）。根目录的 `muyue-tarot-demo.html` 是资源本地化前的对照版，**改它对线上没有任何影响**。

---

## 2. 这次改版是什么

用户给的参考是 Behance 上一组静物插画：柔和颗粒质感、紫粉黄渐变天空、物体带白色轮廓光、散落四角星芒、高饱和撞色、圆润有机造型。

**方向是「把现有的清新治愈调子加强成有质感的梦幻感」，不是推翻。** 原配色本来就是紫+粉，差别在饱和度、质感和撞色位。

### 一条已经定下的核心设计判断（**别推翻**）

参考图是**插画**，插画可以满屏高饱和渐变，因为上面不用读字。网页照搬会吵到没法用。

所以：**渐变和颗粒只用在「画面区」**（Hero、抽牌页牌堆、将来的空状态），**列表和正文区回到奶油底**，高饱和色只做小面积点缀（按钮、价格、星级、标签）。

已经这么做了，剩下四页请沿用同一套逻辑。要改这个判断，先问用户。

---

## 3. 设计系统（**这份是权威，其他文档里的旧色值已作废**）

全部在 `site/index.html` 的 `:root`（第 9 行起）。**改配色只改这里的变量，别在具体规则里写死颜色。**

### 颜色

```
--ink        #2e2647   正文        --ink-soft  #6b6289   次要文字
--violet     #8b7be8   主色         --violet-deep #5b4bc4  主色深
--rose       #f2809b   强调色块      --coral     #f2643c   撞色
--gold       #ffce3d   点缀色块      --mint      #7bcfae   辅助
--cobalt     #4a5ad9   深色块
--mist       #fbf6ef   页面底(奶油)  --card      #fffdfa   卡片底
--line       #ebe3f5   描边         --lilac     #f3edfd   浅紫底(tag/chip/占位)
--gold-ink   #8a6a10   浅底上的金色「文字」
--price      #c9316b   价格数字
```

### ⚠️ 最容易犯的错：色块色 ≠ 文字色

`--gold` 和 `--rose` 提饱和之后，**直接拿来当小字颜色对比度不达标**：

| 用途 | 用哪个 | 别用 |
|---|---|---|
| 金色**色块**（徽章底、星芒、logo 月亮、下划线） | `--gold` | |
| 金色**文字**（eyebrow、关键词） | `--gold-ink` | ~~`--gold`（1.38:1）~~ |
| 玫红**色块**（购物袋角标、按钮渐变） | `--rose` | |
| 价格**数字** | `--price` | ~~`--rose`（2.48:1）~~ |
| 金底上的文字 | `#5a4300` | ~~`#fff`（1.48:1）~~ |
| 星级字符 | `#9c6b00` | ~~`--gold`~~ |

这轮已经修了 5 处（eyebrow 1.38→4.71、价格 2.48→5.00、认证徽章 1.48→6.32、星级 2.18→4.58、Hero eyebrow 3.98→4.52）。**新写的组件别再犯。** 验证脚本见第 7 节。

### 质感四件套

| 工具 | 位置 | 怎么用 |
|---|---|---|
| `.grain` | 第 36 行 | 加在需要颗粒的容器上。内部靠 `feTurbulence` 内联 data URI + `mix-blend-mode: overlay`。**必须配 `isolation: isolate`**（已在类里），否则混合模式会穿透到祖先 |
| `.twinkle` | 第 40 行 | 内联 SVG 四角星 + 闪烁动画，位置用内联 `style` 给。**浅色底上白色星会隐形，改用 `.twinkle warm`（金色）** |
| `--sky` | `:root` | 三层 `radial-gradient` 叠出紫→粉→黄，用于深色画面区（Hero） |
| `--glow` | `:root` | `0 0 0 2px #fff, 0 10px 28px rgba(91,75,196,.20)`。白描边 + 投影，让卡片"浮"起来。**卡片类阴影统一用它，别再用 `--shadow`** |

`--shadow` 保留给普通卡片（`.card-box`）的柔和投影。

### 字体（**不动**）

`--serif` Noto Serif SC（标题、价格、数字）/ `--sans` Nunito + PingFang SC（正文）。

换字体要重下 106 个 woff2 切片，成本高收益低，且现有这套跟新配色不冲突。**除非用户明确要求，不要换。**

### 组件类

`.card-box` / `.btn-primary` / `.btn-ghost` / `.btn-pay` / `.btn-cream` / `.btn-outline-light` / `.chip` / `.tag` / `.eyebrow`

后两个按钮是这轮新加的：`.btn-cream`（奶油底，压在深色渐变上用）、`.btn-outline-light`（白描边，深色渐变上的次按钮）。**加新组件请复用，别另起一套。**

---

## 4. 已经改完的两页（照着这个模式改剩下的）

### 首页 `#v-home`（第 363 行起）

- `.hero` 从普通网格改成**渐变画面区**：`--sky` 背景 + `.grain` + 三颗 `.twinkle`，圆角 26px
- 文字全部走白色，`.hero .eyebrow` 用 `#fff0c2`（不是 `--gold-ink`，那是浅底用的）
- 主按钮改 `.btn-cream`、次按钮改 `.btn-outline-light` —— **紫底上压紫按钮会糊**
- CSS 版牌堆 `.mini` 由紫卡改**白卡 + `--glow`**，在渐变上才浮得起来
- `.step` 加了 hover 抬升

### 抽牌页 `#v-draw`（第 405 行起）

- 新增 `.deck-sky`（第 135 行）—— 托在牌堆背后的**浅色版渐变面板**，圆角 26px，带 `.grain`
  - 用浅色版而不是 `--sky` 深紫，是为了让 1909 原版牌面扫描件（浅奶油色）还读得清
  - 用绝对定位的独立元素而不是 `::before`，是为了能挂 `.grain` 类
- 三颗星芒用 `.twinkle warm`（金色）—— 浅底上白色会隐形
- `.tcard .back` 换成更亮的紫渐变；`.face` 阴影升级为 `--glow`
- `.redraw-row` 加了 `margin-top:16px`，否则按钮贴着面板底边

---

## 5. 待办

### P0-1 · 处理 5 个插画槽位（**合并前必须解决**）

代码里预留了 5 处插画位，沿用项目既有的 `onerror` 回退惯例：**图到位自动生效，没到位就显示 CSS 版本。**

**但图未就位前，控制台会有 5 个 404。** 合并前二选一：补齐图，或删掉没用上的槽位代码。

| 槽位 | 文件（放 `site/assets/img/ui/`） | 出图尺寸 | 底 | 代码位置 |
|---|---|---|---|---|
| 首页 Hero 主视觉 | `hero-stilllife.png` | 900×760 | 透明 | `.hero-cards` 里的 `<img class="hero-art">` |
| 抽牌页牌背 | `card-back.png` | 380×768 | 不透明 | `.tcard .back` + `.scard` 的 CSS `background` 第一层 |
| 三步图标 ×3 | `step-1-draw` / `step-2-find` / `step-3-shop` `.png` | 各 240×240 | 透明 | `.step .ico` 里的 `<img>` |

**用户正在自己用其他工具出图。** 图到了之后：丢进 `site/assets/img/ui/`，不用改代码，刷新即生效。

**没做的槽位要删干净**：`<img>` 那三种删标签即可；牌背那个删 CSS `background` 里的 `url(...)` 那一层（保留后面的 `linear-gradient`）。

给用户的出图约束（已沟通过，这里存档）：

- 图里**不要有文字**（文案要能改，也要留给 alt）
- **不要画具体塔罗牌牌面** —— 牌面必须用 1909 原版，插画里的牌一律画牌背或抽象牌
- **不要画人脸/人物** —— 避免像真人塔罗师
- **不要法器/符咒/香炉** —— 合规红线，不能有「法事、驱邪」暗示
- 牌背图**中心留约 40% 安静区**给 ✦ 徽标和 MOONSENSE 字样（这两个元素保留在图上层）
- 单张 ≤ 250KB，Hero ≤ 400KB，总共别超 1.5MB

**新增插画后要改页脚素材声明**（现在只声明了牌面图和商品图的来源）。

### P0-2 · 改完剩下四页

目前这四页**只继承了新配色变量**，结构和质感没做。按第 2 节的判断（画面区用渐变、列表区用奶油底）来：

| 页面 | id | 建议 |
|---|---|---|
| 塔罗师列表 | `#v-readers`（457 行） | 列表区保持奶油底。`.avatar` 圆形头像加 `--glow` 白描边；`.badge-cert` 已修好对比度别再动 |
| 塔罗师主页 | `#v-profile`（466 行） | `.profile-top` 可以做成小号画面区（渐变 + 颗粒），下面评价列表保持奶油底 |
| 好物间 | `#v-shop`（471 行） | `.pimg` 商品图加白描边；`PRODUCTS[].bg` 里的占位渐变还是旧色值（`#efeafa`/`#dcd2f2`），要一起换 |
| 购物袋 | `#v-cart`（479 行） | **`.cart-empty` 空状态很适合放插画/渐变**，是这次风格最能出效果的地方之一 |

### P1 · 可选

- 支付弹窗 `.paysheet` 顶部加一小条渐变
- 星座运势区 `.zodiac-box` 目前是纯白卡，可以加轻微渐变

---

## 6. 硬约束（**碰了会出事**）

1. **绝对不能引入外链资源**。`fonts.googleapis.com` / `fonts.gstatic.com` / `commons.wikimedia.org` 在大陆访问不了，`images.unsplash.com` 很慢。站点当前**零外链**，两条流水线上传前都会自检，检测到就中止部署。
2. **不换牌面图**。现在用的是 Rider–Waite–Smith 1909 年原版扫描件（公有领域）。**不要换成 Universal Waite、Radiant Rider-Waite 等现代重绘版**，那些仍在版权保护期内，而且会丢掉「正统塔罗」的可信度。
3. **不引框架/构建工具**（React、Vite、Tailwind…）。零依赖单文件的可移植性是这个 Demo 的优点之一。
4. **不改 `.github/workflows/`**，除非确实要调部署行为。
5. **不删 `muyue-tarot-demo.html`**，它是本地化前的对照版。
6. **不删页脚的免责声明和素材来源声明**（版权与合规都靠它）。
7. **内容合规红线照旧** —— 见 [`HANDOFF.md`](HANDOFF.md) 第 6 节。改 UI 一般碰不到文案，但如果顺手改了措辞：禁止「改命/驱邪/开光/化解厄运」这类词；逆位解读一律**提醒式**，不做凶兆式恐吓。
8. **视觉方向是「清新治愈」不是「暗黑神秘」**。目标用户九成是年轻女性，也天然规避「封建迷信」刻板印象。要推翻先问用户。

---

## 7. 验收清单

```bash
python3 -m http.server 8777 --directory site
```

- [ ] 桌面首页排版正常，标题是**衬线体**（退回宋体 = 字体没加载，多半用了 `file://`）
- [ ] 窄到 **375px**：导航、卡片、「← 返回」都不破版
- [ ] 抽牌页连抽十几次：牌面图正常、正逆位都出现过、不出重复牌
- [ ] 星座运势 12 个星座切换正常
- [ ] 塔罗师列表筛选 + 点进个人主页
- [ ] 好物间 6 张商品图全部正常
- [ ] 购物袋：加购 → 数量加减到 0 → 空状态
- [ ] 控制台**无红色报错**（插画槽位的 404 必须已解决）
- [ ] Network 面板：**没有任何指向 googleapis / gstatic / wikimedia / unsplash 的请求**

最后一条可以直接跑：

```js
performance.getEntriesByType('resource').filter(r => !r.name.includes('localhost:8777'))
// 应该返回空数组
```

### 对比度自查（新写的组件都要过一遍）

```bash
python3 - <<'EOF'
def lum(h):
    h=h.lstrip('#'); c=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    c=[x/12.92 if x<=.03928 else ((x+.055)/1.055)**2.4 for x in c]
    return .2126*c[0]+.7152*c[1]+.0722*c[2]
def cr(a,b):
    la,lb=lum(a),lum(b); hi,lo=max(la,lb),min(la,lb); return (hi+.05)/(lo+.05)
# 改成你要检查的 (说明, 前景, 背景, 需要达到的比值)
# 正文 4.5:1;大字(≥24px 或 ≥18.7px 粗体)3:1
for name,fg,bg,need in [('示例:价格','#c9316b','#fffdfa',4.5)]:
    r=cr(fg,bg); print(f"{'✅' if r>=need else '❌'} {r:5.2f}:1 (需 {need}) {name}")
EOF
```

### 验证交互时的注意事项

**别用合成事件自欺欺人。** 合成 `pointerdown` 直接派发在目标元素上会跳过浏览器命中测试，而 bug 常常就出在那一步。正确做法：先 `document.elementFromPoint(x,y)` 确认命中的是谁，再用真实鼠标跑完整条链；点击前记得 `scrollIntoView`。

---

## 8. 合并与部署

**线上永远等于 `main` 分支 `site/` 目录的内容，没有别的状态。**

### ⚠️ 合并必须由用户拍板

用户明确要求过：**改动较大的任务在独立分支上做，合并回 `main` 必须等用户明确说「合并」**。不要自己合，也不要自己点 PR 上的按钮。

合并是两步，都要用户确认：

1. PR #1 上点 `Ready for review`（把草稿转正，解锁合并按钮）
2. 点 `Merge pull request` —— **这一步才上线**

或者用户同意后走命令行：

```bash
git checkout main && git merge ui-redesign && git push
```

推上去后 GitHub Actions 自动同步到阿里云 OSS，约 30 秒生效（`index.html` 设了 `no-cache`，用户刷新即见新版）。

### 回滚

```bash
git revert HEAD && git push
```

或回到某个已知好的版本：

```bash
git log --oneline -- site/
git checkout <sha> -- site/ && git commit -m "回滚 UI" && git push
```

### 部署后自查

```bash
curl -sI --noproxy '*' https://moonsense.mimoris.cn/index.html | grep -iE 'content-disposition|content-length|server'
```

**`Content-Disposition: attachment` 不出现**才算正常。另外**测线上永远用 `https://`** —— 用户家里的光猫劫持 80 端口，`http://` 会返回一个光猫管理页，别当成部署故障去查。

---

## 9. 已知的坑

- **`.grain` 必须带 `isolation: isolate`**，否则 `mix-blend-mode: overlay` 会穿透到祖先元素，整块区域发灰。
- **星芒在浅色底上要用 `.twinkle warm`**（金色）。白色星在浅底上完全看不见——第一版就踩过。
- **`--gold` / `--rose` 不能直接当小字颜色**，见第 3 节的表。
- **`@media(max-width:560px)` 里有重复规则**：`.deck` 的 height（352px 后又 356px）、`.tcard,.scard` 的尺寸、`.cimg` 的 height 各写了两遍，后者覆盖前者。**这是改版前就有的**，不是这轮引入的。要改移动端牌堆尺寸时注意改的是**后面那组**，或者干脆合并掉。
- **`PRODUCTS[].bg` 里还是旧色值**（`linear-gradient(150deg,#efeafa,#dcd2f2)` 等），在 `<script>` 的数据区不在 CSS 里，`:root` 换色扫不到它。改好物间时一起换。
- **图片全部要 `onerror` 回退**，这是项目既有惯例，断图不能破版。
- **免费 SSL 证书 3 个月到期且不自动续**，过期后全站变「不安全」警告。跟这次改版无关，但别忘了提醒用户。

---

## 10. 一句话总结

在 `ui-redesign` 分支上，按第 3 节的设计系统和第 2 节的「画面区 vs 正文区」判断，把剩下四页改完，处理掉 5 个插画槽位，跑完第 7 节的验收清单，然后**等用户说「合并」**。
