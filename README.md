# 慕月 MOONSENSE

塔罗师聚合平台的概念演示（作品集 Demo）。零依赖、零构建、纯静态。

> **这是一个概念演示。** 页面中所有塔罗师、评价、商品、价格与支付流程均为虚构，
> 产品定位为情绪陪伴与自我探索工具，不构成任何决策建议。

## 仓库结构

| 路径 | 说明 |
|---|---|
| `site/` | **实际部署的目录**，资源已全部本地化，零外链 |
| `muyue-tarot-demo.html` | 原始单文件版本（外链资源），保留供对照 |
| `HANDOFF.md` | 项目交接文档 —— 产品定位、已定决策、待办、**合规红线** |
| `deploy/` | Nginx 配置、手动部署脚本、部署说明 |
| `.github/workflows/` | 自动部署到阿里云 OSS / GitHub Pages |

## 本地预览

```bash
python3 -m http.server 8777 --directory site
```

然后打开 http://localhost:8777 。

必须用 HTTP 起服务，不能直接双击 `site/index.html` —— `file://` 协议下浏览器会因 CORS 拒绝加载本地字体。

## 部署

推送到 `main` 分支即自动部署，两条流水线各自独立：

- **阿里云 OSS**（国内主力）—— `.github/workflows/deploy-oss.yml`，需配 4 个 Secret，见文件头注释
- **GitHub Pages**（海外/备用）—— `.github/workflows/deploy-pages.yml`，仓库 Settings → Pages → Source 选 "GitHub Actions" 即可

两条流水线上传前都会自检 `site/index.html` 有没有外链资源，有就中止部署。

手动部署（ECS + Nginx）见 [`deploy/部署说明.md`](deploy/部署说明.md)。

## 关于资源本地化

`site/index.html` 相比原始单文件只改了 **19 行，全是资源路径**，零逻辑、零样式改动：

| 资源 | 原来 | 现在 |
|---|---|---|
| 字体 | `fonts.googleapis.com` | `assets/fonts/`（106 个 woff2 切片） |
| 牌面图 | `commons.wikimedia.org` | `assets/img/cards/` |
| 商品图 | `images.unsplash.com` | `assets/img/products/` |

前两个域名在中国大陆无法直接访问，不本地化的话国内用户会看到标题字体退回宋体、12 张牌面图全部降级成 emoji 占位。

目录整体 9.1 MB，但单次访问只下载其中一小部分：字体按 `unicode-range` 切片，浏览器只取用到的那几片。

## 素材许可

- **牌面图** — Rider–Waite–Smith 塔罗 1909 年原版扫描件，**公有领域**，via Wikimedia Commons。
  不要替换成 Universal Waite、Radiant Rider-Waite 等现代重绘版，那些仍在版权保护期内。
- **商品图** — Unsplash 免费许可
- **字体** — Noto Serif SC / Nunito，SIL Open Font License 1.1，许可证全文见 `site/assets/fonts/`

修改内容前请先读 `HANDOFF.md` 第 6 节的内容与合规红线。
