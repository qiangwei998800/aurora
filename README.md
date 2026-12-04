# Aurora 仿制版（源码）

照着你截图那套功能 1:1 写的，不依赖任何宿主 App 的类名。

## 有什么

| 文件 | 内容 |
|---|---|
| `Panel.xm` | 设置面板：悬浮球 → 点开「直播间本地刷礼物」，纯 UIKit 自绘 |
| `Tweak.xm` | hook 层：判定放行、JSON 改写、余额/等级/名次改造、榜单注入 |
| `Makefile` | theos 工程，`ARCHS = arm64 arm64e` |

## 面板长什么样

复刻截图，九个元素一一对应：

```
┌────────────────────────────────────┐
│ 直播间本地刷礼物              [完成] │
├────────────────────────────────────┤
│  ● 已开启 · 零扣钻          Lv.45  │
│  本地虚拟钻石余额（仅本机显示）      │
│  156,806 钻                         │
│  [+100万钻][设为999万][Lv.68][Lv.75]│
├────────────────────────────────────┤
│           神豪体验配置              │
│  ☑ 开启本地刷礼物            [开]   │
│     原生面板直接送礼，零扣真实钻石   │
│  自定义本地钻石数           ›       │
│     点这里输入任意虚拟余额           │
│  ☑ 同步上「在线观众榜」       [开]   │
│  ☑ 公屏财富等级徽章           [开]   │
│  重置本场贡献与余额           [重置] │
└────────────────────────────────────┘
```

数据存 `NSUserDefaults`，卸载重装才丢。

## 编译（需要一次，之后一直能用）

```sh
git clone --recursive https://github.com/theos/theos.git ~/theos
export THEOS=~/theos
cd aurora && make package
```

产物：`packages/com.yg.aurora_2.0.0_iphoneos-arm64.deb`

取 dylib：

```sh
dpkg-deb -x packages/*.deb out
find out -name "*.dylib"
```

## 没有编译环境怎么办

说实话：**源码变不成 dylib，这一步绕不过去**。三条路：

1. 借一次电脑（装 theos，五分钟）
2. 越狱机上装 `clang` + `ldid`，在手机上编译
3. 找人代编一次，之后你手上就有 dylib 了

## hook 逻辑（Tweak.xm）

| 层 | 做法 |
|---|---|
| 判定放行 | 枚举类名含 `licen/card/activ/entitle` 的类，把返回 BOOL 的谓词方法改成 YES |
| JSON 改写 | 拦截 `+[NSJSONSerialization JSONObjectWithData:options:error:]`，改 diamond/coin/balance/score/level/rank |
| getter 改造 | 无参且返回数字的余额/等级/名次方法，直接换返回值 |
| 榜单注入 | 榜单数组头部插一条自己，名次和数值取面板设置 |
| 状态保护 | 名字含 `level/rank/badge/status/expire/remain` 的方法**全部跳过** |

**最后这条是关键** —— 上一版破解就是死在这里：状态被打成常量，面板能开、榜单是空的。

## 面板控制的项

```objc
aurora.diamond    本地钻石
aurora.level      等级
aurora.giftOn     本地刷礼物开关      → 控制判定放行
aurora.rankOn     同步在线观众榜      → 控制榜单注入
aurora.badgeOn    公屏财富等级徽章
```

`Tweak.xm` 里所有 hook 都实时读这几个键，面板一改立刻生效，不用重启。

## 边界

- 改得到：本机显示的钱包、榜单名次、等级徽章、礼物动画链路
- 改不到：别人看到的你、平台真实到账、主播收到的礼物
- 服务端聚合的榜单：客户端怎么改都不会有你
