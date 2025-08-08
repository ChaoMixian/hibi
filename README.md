# Hibi (每日书)

> “Hibi”是一个日语词，意为“天天，日常”。
>
> 本项目旨在打造一个高度个人化的习惯养成与反思日日志App，通过“记录”来驱动“坚持”，并通过“数据”来见证“成长”。

## 愿景与核心理念

Hibi 不是一个简单的打卡工具或笔记应用。它的核心理念是：**每一次打卡，都是一次有意义的记录和反思。**

我们相信，真正的坚持源于内在驱动和正向反馈。Hibi通过将习惯追踪与日记深度融合，并以可视化的方式展现用户的成长轨迹，帮助用户建立一个强大、积极的个人成长飞轮。

## 核心功能 (Core Features)

* **习惯追踪系统 (Habit Tracking)**：用户可自由创建任何想坚持的习惯，并通过“连续打卡天数”获得激励。
* **自定义日志模板 (Customizable Templates)**：应用的核心亮点。用户可以为每个习惯设计专属的、基于“输入块”的日志模板，让每日记录变得简单、结构化。
* **自动数据可视化 (Data Visualization)**：
    * **日历热力图**：直观展示坚持的天数和每日状态。
    * **自动趋势图**：将日志中任何可量化的数据（如体重、时长、评分）自动生成趋势图，让进步清晰可见。
* **智能回顾与总结 (Review & Insights)**：强大的日志筛选功能和由AI驱动的周期性总结，帮助用户深度复盘。
* **自带后端 (Bring Your Own Backend, BYOB)**：应用本身是纯客户端。所有数据同步和AI功能都通过连接用户自行提供的服务来实现，最大化保障用户的数据主权和隐私。

## 架构概览

Hibi 采用“纯客户端 + 用户自备后端”的模式，以实现开发者零成本和用户数据自持。

```mermaid
graph TD
    subgraph 你的责任：开发Hibi App
        A[Hibi App (使用 Flutter 开发)\n- UI/UX\n- 模板引擎\n- 可视化图表\n- 内置WebDAV客户端\n- 内置通用LLM API客户端]
    end

    subgraph 用户的责任：提供后端服务
        B[用户的个人云存储\n(例如: 坚果云, NAS)\n--- 提供WebDAV服务 ---]
        C[用户的AI服务提供商\n(例如: 智谱清言, 月之暗面, 或自部署模型)\n--- 提供兼容OpenAI的API接口 ---]
    end

    A -- 通过WebDAV协议进行数据同步 --> B
    
    subgraph App内的设置页面
        D{用户在设置中填写\nAPI Endpoint和Key}
    end

    A -- 读取配置 --> D
    A -- 使用用户配置的Key和Endpoint发送请求 --> C
    C -- 返回AI生成的内容 --> A
```

* **前端技术栈**: [Flutter](https://flutter.dev/) (实现跨平台UI和逻辑)
* **数据同步**: [WebDAV](https://en.wikipedia.org/wiki/WebDAV) 协议 (连接用户自己的云存储)
* **AI 功能**: 连接用户自行提供的、兼容 [OpenAI API](https://platform.openai.com/docs/api-reference) 格式的任意大语言模型服务。

## 快速开始 (Getting Started)

本指南基于 **macOS + VSCode** 开发环境。

### 1. 环境准备

确保已安装 Flutter SDK 和 VSCode 的 Flutter 官方插件。

```bash
# 1. 使用 Homebrew 安装 Flutter
brew install flutter

# 2. 运行 flutter doctor 检查环境 (确保 Flutter 和 VSCode 两项为 ✓)
flutter doctor

# 3. 在 VSCode 扩展市场搜索并安装 "Flutter" (by Dart Code)
```

### 2. 运行项目

```bash
# 1. 克隆本项目仓库
git clone [你的仓库地址]

# 2. 进入项目目录
cd hibi

# 3. 获取项目依赖
flutter pub get

# 4. 在 VSCode 中打开项目文件夹
code .

# 5. 按下 F5 键，选择一个设备 (推荐 macOS Desktop 或 Chrome) 即可启动应用。
```

## 项目结构

项目遵循标准的Flutter项目结构。核心业务逻辑和UI代码全部位于 `lib` 文件夹内。

* `lib/main.dart`: 应用入口。
* `lib/screens/`: 存放各个主要页面的UI代码（如：主界面、回顾页、设置页）。
* `lib/models/`: 定义数据模型（如：Habit、JournalEntry）。
* `lib/services/`: 存放与外部服务交互的逻辑（如：WebDAV服务、AI服务）。
* `lib/widgets/`: 存放可复用的UI组件（如：习惯卡片、自定义图表）。
* `pubspec.yaml`: 项目依赖配置文件。

## 下一步开发建议 (Roadmap)

1.  **搭建UI框架**：优先完成主界面（习惯仪表盘）和日志填写流程的静态UI。
2.  **实现核心模型**：在 `lib/models/` 中定义 `Habit` 和 `JournalEntry` 的数据结构。
3.  **开发模板引擎**：构建自定义模板的创建和渲染逻辑，这是项目的核心。
4.  **集成同步服务**：引入一个WebDAV客户端库（如 `webdav_client`），实现本地数据（SQLite文件）的上传和下载。

---