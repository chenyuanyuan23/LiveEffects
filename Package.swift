// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.
//
// LiveEffects — 共享特效播放工具包
//
// 4 个底层 kit, 统一 (init + play + stop:) 接口形态:
//   - SvgaPlayerKit      封装 SVGAPlayer (chenyuanyuan23/SVGAPlayer-iOS fork)
//   - VapPlayerKit       封装 QGVAPWrapView (chenyuanyuan23/QGVAPlayer fork)
//   - WebpPlayerKit      iOS 14+ CGImageSource 原生 WebP (不依赖 YYImage)
//   - PlayerCompleteBlock typedef 头, 完成回调类型
//
// 由 flutter_gift_plugin + flutter_player_kit_v2 共享, 避免每个插件抄一份导致
// Pod ↔ SPM 双链路引入相同符号造成链接冲突.

import PackageDescription

let package = Package(
    name: "LiveEffects",
    platforms: [
        .iOS("13.0")
    ],
    products: [
        .library(name: "LiveEffects", targets: ["LiveEffects"])
    ],
    dependencies: [
        // SvgaPlayerKit 用 SVGAPlayer.h / SVGAParser 完成 SVGA 播放
        // d117791: exclude protobuf-runtime/GPBProtocolBuffers.m (umbrella source 跟 SPM 单文件编译撞重复符号)
        .package(url: "https://github.com/chenyuanyuan23/SVGAPlayer-iOS.git", revision: "d1177912343a41a5093a7ee431f716e2c9490643"),
        // VapPlayerKit 用 QGVAPWrapView (Tencent VAP) 完成 VAP 播放
        .package(url: "https://github.com/chenyuanyuan23/QGVAPlayer.git", revision: "760cf0b5ea3ac3f8a578195dd5a95307cce40f19"),
    ],
    targets: [
        .target(
            name: "LiveEffects",
            dependencies: [
                .product(name: "SVGAPlayer", package: "SVGAPlayer-iOS"),
                .product(name: "QGVAPlayer", package: "QGVAPlayer"),
            ],
            path: "Sources/LiveEffects",
            publicHeadersPath: "include"
        )
    ]
)
