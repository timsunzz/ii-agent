<div align="center">
  <img src="assets/ii.png" width="200"/>

# II Agent

[![GitHub stars](https://img.shields.io/github/stars/Intelligent-Internet/ii-agent?style=social)](https://github.com/Intelligent-Internet/ii-agent/stargazers)
[![Discord Follow](https://dcbadge.limes.pink/api/server/yDWPsshPHB?style=flat)](https://discord.gg/yDWPsshPHB)
[![License](https://img.shields.io/badge/License-Apache%202.0-blue.svg)](https://opensource.org/licenses/Apache-2.0)
[![Blog](https://img.shields.io/badge/Blog-II--Agent-blue)](https://ii.inc/web/blog/post/ii-agent)
[![GAIA Benchmark](https://img.shields.io/badge/GAIA-Benchmark-green)](https://ii-agent-gaia.ii.inc/)

[English](README.md) | 简体中文

</div>

II-Agent 是一个开源的智能助手，旨在简化和增强多个领域的工作流程。它代表了我们与技术交互方式的重大进步——从被动工具转变为能够独立执行复杂任务的智能系统。

### 加入我们的 Discord 社区

📢 加入我们的 [Discord 频道](https://discord.gg/yDWPsshPHB)！期待在那里见到你！🎉

## 简介

<https://github.com/user-attachments/assets/2707b106-f37d-41a8-beff-8802b1c9b186>

## (新功能) 全栈 Web Agent 演示！

https://github.com/user-attachments/assets/8399f494-1e5a-43ba-9c7b-32861c51075e

https://github.com/user-attachments/assets/647e6bae-bc62-4c8b-9e6e-a7c8946caf56

## 概述

II Agent 围绕提供领先语言模型的代理接口而构建。它提供：

- 用于直接命令行交互的 CLI 界面
- 为现代 React 前端提供支持的 WebSocket 服务器
- 与多个 LLM 提供商的集成：
  - Anthropic Claude 模型（直接 API 或通过 Google Cloud Vertex AI）
  - Google Gemini 模型（直接 API 或通过 Google Cloud Vertex AI）
  - OpenAI 及兼容模型（包括本地模型如 LMStudio）

## GAIA 基准评估

II-Agent 已在 GAIA 基准上进行了评估，该基准在真实场景中评估基于 LLM 的代理，涵盖多个维度，包括多模态处理、工具利用和网络搜索。

我们在评估过程中发现了 GAIA 基准的几个问题：

- **标注错误**：数据集中存在多个不正确的标注（例如，误解日期范围、计算错误）
- **过时信息**：一些问题引用的网站或内容已不再可访问
- **语言歧义**：措辞不清导致对问题的不同理解

尽管存在这些挑战，II-Agent 在基准测试中表现出色，特别是在需要复杂推理、工具使用和多步骤规划的领域。

![GAIA Benchmark](assets/gaia.jpg)
您可以在此查看一些样本的完整追踪：[GAIA 基准追踪](https://ii-agent-gaia.ii.inc/)

## 系统要求

- Docker Compose
- Python 3.10+
- Node.js 18+（用于前端开发）
- 至少需要以下之一：
  - Anthropic API 密钥，或
  - Google Gemini API 密钥，或
  - 启用了 Vertex AI API 的 Google Cloud 项目

> \[!提示]
>
> - 为获得最佳性能，我们推荐使用 Claude 4.0 Sonnet 或 Claude Opus 4.0 模型。
> - 为了快速且经济，我们推荐使用 OpenAI 的 GPT-4.1。
> - Gemini 2.5 Pro 在性能和成本之间取得了良好的平衡。

## 安装

### Docker 安装（推荐）

1. 克隆仓库
```bash
git clone https://github.com/Intelligent-Internet/ii-agent.git
cd ii-agent
```

2. 配置环境变量

复制环境变量示例文件：
```bash
cp .env.example .env
cp frontend/.env.example frontend/.env
```

编辑 `.env` 文件，至少配置一个 LLM API 密钥：
- `ANTHROPIC_API_KEY` - 用于 Claude 模型
- `GOOGLE_API_KEY` - 用于 Gemini 模型
- 或配置 Google Cloud Vertex AI 凭据

3. 启动服务

如果您使用 Anthropic Client：

<img width="821" alt="Screenshot 2025-07-08 at 17 50 34" src="https://github.com/user-attachments/assets/094f73aa-7384-4500-a670-528853f92ae7" />

```bash
chmod +x start.sh
./start.sh
```

我们的 II-Agent 支持 Claude、Gemini 和 OpenAI 等流行模型。如果您想使用 OpenRouter 的模型，只需使用 OpenRouter API 密钥配置 OpenAI 端点即可。

如果您使用 Vertex AI，请运行以下命令：

```bash
chmod +x start.sh
GOOGLE_APPLICATION_CREDENTIALS=absolute-path-to-credential ./start.sh
```

（可选）您可以填写 Google API 凭据以连接到 Google Drive。按回车键跳过这些步骤。

### 运行环境

<img width="821" alt="Screenshot 2025-07-08 at 17 48 08" src="https://github.com/user-attachments/assets/b1fb9f11-b1ef-4f62-bbea-9b67eba45322" />

您现在可以直接从前端设置页面选择各种模型、设置 API 密钥和配置环境，为您的代理配备强大的工具和功能。您还可以更改代理的运行时环境。目前，我们支持三种运行时模式：本地（Local）、Docker 和 E2B。

- **Docker 和 E2B**：强烈推荐用于全栈 Web 应用程序开发
- **本地模式**：最适合轻量级任务，如基本网页构建和研究

此外，代理配备了内置的 NeonDB 和 Vercel 集成，可以使用无服务器数据库和无服务器基础设施无缝地云部署全栈应用程序。

## 核心能力

II-Agent 是一个多功能的开源助手，旨在提升您在各个领域的生产力：

| 领域 | II-Agent 能做什么 |
| --- | --- |
| 研究与事实核查 | 多步骤网络搜索、来源三角验证、结构化笔记、快速摘要 |
| 内容生成 | 博客和文章草稿、课程计划、创意散文、技术手册、网站创建 |
| 数据分析与可视化 | 数据清洗、统计分析、趋势检测、图表制作和自动化报告生成 |
| 软件开发 | 代码合成、重构、调试、测试编写，以及跨多种语言的分步教程 |
| 动态网站开发 | 全栈 Web 应用创建，包括实时托管、框架模板和实时部署 |
| 工作流自动化 | 脚本生成、浏览器自动化、文件管理、流程优化 |
| 问题解决 | 问题分解、替代路径探索、分步指导、故障排除 |

## 方法论

II-Agent 系统代表了构建多功能 AI 代理的复杂方法。我们的方法论集中在：

1. **核心代理架构和 LLM 交互**

   - 使用动态定制上下文的系统提示
   - 全面的交互历史管理
   - 智能上下文管理以处理令牌限制
   - 系统化的 LLM 调用和能力选择
   - 通过执行循环进行迭代优化

2. **规划与反思**

   - 用于复杂问题解决的结构化推理
   - 问题分解和顺序思考
   - 透明的决策过程
   - 假设形成和测试

3. **执行能力**

   - 具有智能代码编辑的文件系统操作
   - 安全环境中的命令行执行
   - 高级 Web 交互和浏览器自动化
   - 任务完成和报告
   - 针对各种模态的专门能力（实验性）（PDF、音频、图像、视频、幻灯片）
   - 深度研究集成

4. **上下文管理**

   - 令牌使用估算和优化
   - 对冗长交互的策略性截断
   - 大输出的基于文件的归档

5. **实时通信**
   - 基于 WebSocket 的交互式界面
   - 每个客户端的隔离代理实例
   - 流式操作事件以实现响应式用户体验

## 结论

II-Agent 框架围绕 Claude 4.0 Sonnet 或 Gemini 2.5 Pro 等大型语言模型的推理能力构建，为构建多功能 AI 代理提供了全面而强大的方法论。通过强大的 LLM、丰富的执行能力集、明确的规划和反思机制以及智能上下文管理策略的协同组合，II-Agent 能够很好地解决广泛的复杂多步骤任务。其开源性质和可扩展设计为在快速发展的代理 AI 领域的持续研究和开发提供了坚实的基础。

## 致谢

我们要向以下项目和个人表示诚挚的感谢，他们的宝贵贡献帮助塑造了这个项目：

- **AugmentCode**：我们整合并改编了 [AugmentCode 项目](https://github.com/augmentcode/augment-swebench-agent)的几个关键组件。AugmentCode 专注于 SWE-bench，这是一个在流行开源项目的 GitHub issues 上测试 AI 系统真实世界软件工程任务的基准。他们的系统提供了用于 bash 命令执行、文件操作和专为软件工程任务设计的顺序问题解决能力的工具。

- **Manus**：我们的系统提示架构从 Manus 的工作中汲取灵感，这帮助我们创建了更有效和上下文感知的 AI 交互。

- **Index Browser Use**：我们在 [Index Browser Use 项目](https://github.com/lmnr-ai/index/tree/main)的基础上进行了扩展，特别是在我们的 Web 交互和浏览能力方面。他们的基础工作使我们能够创建更复杂的基于 Web 的代理行为。

我们致力于开源协作，并相信承认帮助我们构建这个项目的工作。如果您认为您的工作已在本项目中使用但未得到适当承认，请与我们联系。

## 常见问题

### 如何配置 API 密钥？

在项目根目录创建 `.env` 文件，参考 `.env.example` 配置所需的 API 密钥。

### 支持哪些 LLM 模型？

- Anthropic Claude 系列（Claude 4.0 Sonnet、Opus 等）
- Google Gemini 系列（Gemini 2.5 Pro 等）
- OpenAI GPT 系列
- 通过 LMStudio 的本地模型

### 如何使用本地模型？

参考 [RUNNING_WITH_LOCAL_MODELS.md](RUNNING_WITH_LOCAL_MODELS.md) 文档配置本地模型支持。

### Docker 容器启动失败怎么办？

1. 检查 Docker 是否正在运行
2. 确保端口没有被占用（3000、8000、8080 等）
3. 检查 `.env` 文件配置是否正确
4. 查看日志：`docker compose logs`

### 如何停止服务？

```bash
chmod +x stop.sh
./stop.sh
```

或者：

```bash
docker compose down
```

## 贡献

欢迎贡献！请查看我们的贡献指南。

## 许可证

本项目采用 Apache 2.0 许可证。详见 [LICENSE](LICENSE) 文件。

## 联系方式

- 官网：[ii.inc](https://ii.inc)
- Discord：[加入我们](https://discord.gg/yDWPsshPHB)
- Email：info@ii.inc
