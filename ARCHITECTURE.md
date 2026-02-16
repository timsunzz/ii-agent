# II-Agent System Architecture: How Agents Invoke Tools

## Overview

II-Agent is an open-source, LLM-powered agent platform that enables intelligent assistants to accomplish complex tasks by iteratively invoking tools through the function-calling paradigm. The system is structured in clearly separated layers: an LLM client abstraction, a tool system, an agent loop, a message history, and a server/WebSocket layer that ties everything together for real-time interaction with users.

This document analyzes each architectural layer and traces the complete path from a user query to tool invocation and result feedback.

---

## 1. High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        Frontend (React)                         │
└──────────────────────────┬──────────────────────────────────────┘
                           │ WebSocket
┌──────────────────────────▼──────────────────────────────────────┐
│                   Server / ChatSession Layer                    │
│  (FastAPI WebSocket endpoint, session management, event routing)│
└──────────────────────────┬──────────────────────────────────────┘
                           │
┌──────────────────────────▼──────────────────────────────────────┐
│                      Agent Layer                                │
│  ┌─────────────────────┐  ┌──────────────────────┐             │
│  │  FunctionCallAgent  │  │   ReviewerAgent      │             │
│  │  (primary agent)    │  │   (evaluator agent)  │             │
│  └────────┬────────────┘  └──────────┬───────────┘             │
│           │                          │                          │
│  ┌────────▼──────────────────────────▼───────────┐             │
│  │            AgentToolManager                    │             │
│  │  (tool registry, dispatch, stop conditions)    │             │
│  └────────┬──────────────────────────────────────┘             │
└───────────┼─────────────────────────────────────────────────────┘
            │
┌───────────▼─────────────────────────────────────────────────────┐
│                        Tool Layer                                │
│  ┌──────────┐ ┌───────────┐ ┌─────────┐ ┌──────────────┐       │
│  │ ShellExec│ │StrReplace │ │WebSearch│ │ BrowserTools │ ...   │
│  └────┬─────┘ └─────┬─────┘ └────┬────┘ └──────┬───────┘       │
│       │             │            │              │                │
│  ┌────▼─────────────▼────────────▼──────────────▼───────┐       │
│  │          Clients (Terminal, StrReplace, Search)       │       │
│  └────┬─────────────────────────────────────────────────┘       │
└───────┼─────────────────────────────────────────────────────────┘
        │
┌───────▼─────────────────────────────────────────────────────────┐
│                    Sandbox / Execution Layer                      │
│  ┌────────────┐  ┌────────────────┐  ┌───────────────┐          │
│  │LocalSandbox│  │ DockerSandbox  │  │  E2BSandbox   │          │
│  └────────────┘  └────────────────┘  └───────────────┘          │
└──────────────────────────────────────────────────────────────────┘
        │
┌───────▼─────────────────────────────────────────────────────────┐
│                      LLM Client Layer                            │
│  ┌─────────────────┐  ┌──────────────┐  ┌────────────────┐      │
│  │AnthropicDirect  │  │ OpenAIDirect │  │ GeminiDirect   │      │
│  └─────────────────┘  └──────────────┘  └────────────────┘      │
│           All implement abstract LLMClient.generate()            │
└──────────────────────────────────────────────────────────────────┘
```

---

## 2. LLM Client Layer (`src/ii_agent/llm/`)

### Abstract Interface

The `LLMClient` abstract base class (`llm/base.py`) defines a single key method:

```python
def generate(
    self,
    messages: LLMMessages,
    max_tokens: int,
    system_prompt: str | None = None,
    tools: list[ToolParam] = [],
    ...
) -> Tuple[list[AssistantContentBlock], dict[str, Any]]
```

This is a **provider-agnostic** interface. Every LLM integration must translate the internal message types into its own API format and back.

### Internal Message Types

The system uses a **canonical set of message types** that all providers translate to/from:

| Type | Role | Purpose |
|------|------|---------|
| `TextPrompt` | User | User text input |
| `ImageBlock` | User | User-attached images |
| `TextResult` | Assistant | LLM text output |
| `ToolCall` | Assistant | LLM requests to invoke a tool (id, name, input) |
| `ToolFormattedResult` | User | Tool execution results fed back to the LLM |
| `AnthropicThinkingBlock` | Assistant | Extended thinking (Claude models) |

Messages are organized as `LLMMessages = list[list[GeneralContentBlock]]`, where each inner list represents one conversational turn.

### Provider Implementations

- **`AnthropicDirectClient`** (`llm/anthropic.py`): Translates to/from Anthropic's `messages.create()` API. Supports prompt caching (last 4 message turns get `cache_control` breakpoints), extended thinking for Claude 4 models, and Vertex AI.
- **`OpenAIDirectClient`** (`llm/openai.py`): Translates to/from OpenAI's `chat.completions.create()` API. Supports Azure endpoints, custom base URLs (e.g. OpenRouter), and chain-of-thought models.
- **`GeminiDirectClient`** (`llm/gemini.py`): Translates to/from Google's `genai` SDK. Supports both direct API and Vertex AI.

A factory function `get_client(config)` in `llm/__init__.py` selects the correct client based on the `APITypes` enum in the configuration.

---

## 3. Tool System (`src/ii_agent/tools/`)

### Tool Base Class

Every tool inherits from `LLMTool` (`tools/base.py`):

```python
class LLMTool(ABC):
    name: str           # Unique identifier (e.g. "shell_exec")
    description: str    # Natural language description for the LLM
    input_schema: dict  # JSON Schema for the tool's parameters

    @abstractmethod
    async def run_impl(self, tool_input, message_history) -> ToolImplOutput: ...

    def get_tool_param(self) -> ToolParam:
        return ToolParam(name=self.name, description=self.description,
                         input_schema=self.input_schema)
```

Key design decisions:
- **`run_async()`** is a `@final` method that handles JSON Schema validation and error wrapping, then delegates to the abstract `run_impl()`.
- **`get_tool_param()`** produces the `ToolParam` dataclass that gets passed directly to the LLM API as a function/tool definition.
- **`should_stop`** property allows special tools (like completion tools) to signal the end of an agent loop.

### Tool Output

Tools return `ToolImplOutput`:
```python
@dataclass
class ToolImplOutput:
    tool_output: list[dict[str, Any]] | str  # Shown to the LLM
    tool_result_message: str                  # For logging
    auxiliary_data: dict[str, Any]            # Extra metadata
```

The `tool_output` can be either a plain string or a list of content blocks (for multimodal output like images).

### Tool Categories

The system includes approximately **40+ tools** organized by function:

| Category | Tools | Purpose |
|----------|-------|---------|
| **Shell** | `ShellExecTool`, `ShellViewTool`, `ShellWaitTool`, `ShellKillProcessTool`, `ShellWriteToProcessTool` | Execute commands in managed terminal sessions |
| **File Editing** | `StrReplaceEditorTool` | Create, view, and edit files with precise string replacement |
| **Web** | `WebSearchTool`, `VisitWebpageTool` | Search the web and extract page content |
| **Browser** | `BrowserNavigationTool`, `BrowserClickTool`, `BrowserEnterTextTool`, `BrowserScrollDownTool`, etc. (13 tools) | Full browser automation via Playwright |
| **Communication** | `MessageTool` | Send messages/updates to the user |
| **Completion** | `CompleteTool`, `ReturnControlToUserTool`, `CompleteToolReviewer`, `ReturnControlToGeneralAgentTool` | Signal task completion or control handoff |
| **Reasoning** | `SequentialThinkingTool` | Structured step-by-step reasoning |
| **Memory** | `SimpleMemoryTool`, `CompactifyMemoryTool` | Manage agent memory across turns |
| **Media** | `ImageGenerateTool`, `VideoGenerateFromTextTool`, `AudioTranscribeTool`, `SpeechGenerationTool`, etc. | Generate and process multimedia |
| **Research** | `DeepResearchTool` | Conduct multi-step deep research |
| **Development** | `FullStackInitTool`, `DeployTool`, `StaticDeployTool`, `RegisterDeploymentTool`, `SlideDeckInitTool` | Web app scaffolding and deployment |
| **Data** | `DatabaseConnection`, `PdfTextExtractTool`, `DisplayImageTool` | Access databases and process documents |
| **LLM** | `OpenAILLMTool` | Delegate to a secondary LLM for specialized tasks |

### Tool Registration: `get_system_tools()`

The `get_system_tools()` factory function (`tools/tool_manager.py`) is the central tool registration point. It constructs the full list of tool instances based on:

1. **Workspace mode** (local vs. sandbox): Determines which deployment tools are available.
2. **Settings**: Third-party API keys enable/disable tools like `DeployTool`, `DatabaseConnection`, `OpenAILLMTool`.
3. **Feature flags** (`tool_args` dict): Controls optional tools like `SequentialThinkingTool`, `DeepResearchTool`, browser tools, media generation, memory tools.

Tools receive their dependencies via constructor injection (e.g., `TerminalClient`, `WorkspaceManager`, `Browser` instance).

### Tool Clients

Many tools delegate actual work to **client classes** that abstract the execution environment:

- **`TerminalClient`** (`tools/clients/terminal_client.py`): A factory that creates either a `LocalTerminalClient` (uses `PexpectSessionManager` for local shell execution) or a `RemoteTerminalClient` (sends HTTP requests to a sandbox server). This is how the same `ShellExecTool` works across Local, Docker, and E2B sandboxes.
- **`StrReplaceClient`**: Similar local/remote abstraction for file editing.
- **`WebSearchClient`**: Abstracts different search providers (DuckDuckGo, Tavily).

---

## 4. Agent Layer (`src/ii_agent/agents/`)

### Agent as Tool (Compositional Design)

A key architectural insight: `BaseAgent` extends `LLMTool`. This means **agents are themselves tools** and can potentially be composed or invoked as tools by other agents. Both `FunctionCallAgent` and `ReviewerAgent` have `name`, `description`, and `input_schema` just like any tool.

### FunctionCallAgent: The Core Agent Loop

`FunctionCallAgent` (`agents/function_call.py`) is the primary agent. Its `run_impl()` method implements the **iterative agentic loop**:

```
┌──────────────────────────────────────────────┐
│              Agent Loop (per turn)             │
│                                                │
│  1. Truncate history if needed                 │
│  2. Collect ToolParams from all tools          │
│  3. Call LLM: client.generate(                 │
│       messages, tools, system_prompt)          │
│  4. Add LLM response to history               │
│  5. Extract pending tool calls                 │
│     ├─ No tool calls → task complete, return   │
│     └─ One tool call → continue                │
│  6. Emit TOOL_CALL event to frontend           │
│  7. Execute: tool_manager.run_tool(call, hist) │
│  8. Add tool result to history                 │
│  9. Emit TOOL_RESULT event to frontend         │
│ 10. Check should_stop → if yes, return         │
│ 11. Loop back to step 1                        │
└──────────────────────────────────────────────┘
```

Key constraints:
- **One tool call per turn**: The system enforces a single tool call per LLM turn (`"Only one tool call per turn is supported"`), ensuring sequential, predictable execution.
- **Max turns**: Configurable limit (default 200) prevents runaway loops.
- **Interruption support**: The `interrupted` flag can be set externally (e.g., user clicks cancel) to gracefully stop the loop.

### ReviewerAgent: The Evaluator

`ReviewerAgent` (`agents/reviewer.py`) follows the same loop pattern but serves a different purpose: it reviews the primary agent's work. Key differences:
- It receives the task description and the primary agent's result as input.
- It has its own `MessageHistory` and `ContextManager`.
- It uses `ReturnControlToGeneralAgentTool` instead of `ReturnControlToUserTool` as its completion tool.
- When it calls this completion tool, it generates a summary review that gets fed back to the primary agent as improvement feedback.

### AgentToolManager

`AgentToolManager` (`tools/tool_manager.py`) manages the tool lifecycle for an agent:

```python
class AgentToolManager:
    def __init__(self, tools, logger, interactive_mode, reviewer_mode=False):
        # Selects appropriate completion tool based on mode
        self.complete_tool = ReturnControlToUserTool() if interactive_mode else CompleteTool()
        self.tools = tools

    def get_tools(self) -> list[LLMTool]:
        return self.tools + [self.complete_tool]  # Always includes completion

    def get_tool(self, name) -> LLMTool:  # Lookup by name

    async def run_tool(self, tool_params, history):
        llm_tool = self.get_tool(tool_params.tool_name)
        result = await llm_tool.run_async(tool_input, history)
        return result

    def should_stop(self):
        return self.complete_tool.should_stop
```

The completion tool is automatically appended to the tool list, ensuring the LLM always has the option to signal that it is done.

---

## 5. Message History & Context Management

### MessageHistory (`llm/message_history.py`)

`MessageHistory` stores the full conversation as a list of turns, where each turn is a list of `GeneralContentBlock` objects. It handles:

- **Adding user prompts** (with optional image blocks)
- **Adding assistant turns** (text + tool calls, enforcing max one tool call per turn)
- **Adding tool results** (matched by `tool_call_id`)
- **Tool call integrity**: Ensures every `ToolCall` has a matching `ToolFormattedResult` and vice-versa when restoring or truncating history.
- **Serialization**: Can save/restore from file store using pickle + base64 encoding.
- **Truncation**: Delegates to `ContextManager.apply_truncation_if_needed()`.

### Context Management

The `LLMSummarizingContextManager` handles token budget management:
- Counts tokens in the conversation.
- When the token count exceeds the budget, it truncates older messages.
- Can generate conversation summaries to preserve context while reducing token count.
- The `/compact` command triggers a full conversation summary and history reset.

---

## 6. Server & WebSocket Layer (`src/ii_agent/server/`)

### ChatSession: The Session Controller

`ChatSession` (`server/websocket/chat_session.py`) manages a single user session:

1. **Initialization** (`_handle_init_agent`):
   - Creates an `LLMClient` from settings
   - Creates a `WorkspaceManager` and `SandboxManager`
   - Starts the sandbox (Docker/E2B/Local)
   - Calls `get_system_tools()` to create all tools
   - Instantiates `FunctionCallAgent` with those tools
   - Optionally creates a `ReviewerAgent`

2. **Query Handling** (`_handle_query`):
   - Creates an asyncio task to run `agent.run_agent_async()`
   - The agent loop runs independently, emitting events via a message queue

3. **Real-time Event Streaming**:
   - The agent pushes `RealtimeEvent` objects to an `asyncio.Queue`
   - A background task (`_process_messages`) reads from the queue and sends events via WebSocket
   - Event types include: `AGENT_THINKING`, `TOOL_CALL`, `TOOL_RESULT`, `AGENT_RESPONSE`, `ERROR`, etc.

### Event Flow Diagram

```
User Input ──► WebSocket ──► ChatSession._handle_query()
                                    │
                                    ▼
                          agent.run_agent_async()
                                    │
                          ┌─────────▼──────────┐
                          │   Agent Loop        │
                          │                     │
                          │  LLM generates      │
                          │       │             │
                          │  ┌────▼────┐        │
                          │  │ToolCall │        │
                          │  └────┬────┘        │
                          │       │ emit        │
                          │       ▼ TOOL_CALL   │
                          │  Queue ──────────► WebSocket ──► Frontend
                          │       │             │
                          │  tool.run_async()   │
                          │       │             │
                          │  ┌────▼──────┐      │
                          │  │ToolResult │      │
                          │  └────┬──────┘      │
                          │       │ emit        │
                          │       ▼ TOOL_RESULT │
                          │  Queue ──────────► WebSocket ──► Frontend
                          │       │             │
                          │  [next turn...]     │
                          └─────────────────────┘
```

---

## 7. Sandbox & Execution Environment

The sandbox system (`src/ii_agent/sandbox/`) provides isolated execution environments:

- **`LocalSandbox`**: Tools execute directly on the host machine. The `LocalTerminalClient` uses `PexpectSessionManager` to manage persistent shell sessions.
- **`DockerSandbox`**: Spins up a Docker container. The `RemoteTerminalClient` sends HTTP requests to a server running inside the container.
- **`E2BSandbox`**: Uses E2B's cloud sandboxes. Same remote client pattern.

The `SandboxManager` abstracts sandbox lifecycle (start, connect, expose ports) and the `TerminalClient` factory selects the right client implementation. This means **all tools work identically across execution environments** -- a `ShellExecTool` call follows the same code path whether it runs locally or in a Docker container.

The `BashTool` (used in CLI/GAIA benchmark mode) is a simpler alternative that uses `pexpect` directly for a persistent local shell session, with support for `CommandFilter` chains (SSH, Docker) to transform commands before execution.

---

## 8. System Prompt & Agent Configuration

The `SystemPromptBuilder` (`prompts/system_prompt.py`) dynamically constructs the system prompt based on:
- **Workspace mode** (local vs. sandbox): Adjusts file path rules, deployment rules
- **Sequential thinking mode**: Swaps planning module references

The system prompt defines the agent's identity, capabilities, rules for tool use, and behavioral guidelines. It is passed to every `LLM.generate()` call, ensuring the LLM understands what tools are available and how to use them.

---

## 9. Complete Tool Invocation Flow

Here is the complete trace of how a tool gets invoked, from user message to result:

### Phase 1: Setup (one-time, at session init)

1. `ChatSession._handle_init_agent()` is called when the frontend sends an `init_agent` message.
2. An `LLMClient` is created via `get_client(llm_config)`.
3. A `SandboxManager` starts the appropriate sandbox.
4. `get_system_tools()` creates tool instances, injecting dependencies like `TerminalClient`, `WorkspaceManager`, `Browser`.
5. A `FunctionCallAgent` is constructed with the tool list, LLM client, system prompt, and message history.

### Phase 2: Agent Loop (per user query)

6. The user sends a query via WebSocket. `ChatSession._handle_query()` calls `agent.run_agent_async(instruction)`.
7. The instruction is added to `MessageHistory` as a `TextPrompt`.
8. **Turn begins**: `_validate_tool_parameters()` calls `tool.get_tool_param()` on every tool, collecting `ToolParam` objects.
9. `client.generate(messages, tools=tool_params, system_prompt=...)` sends the conversation + tool definitions to the LLM.
10. The LLM client (e.g., `AnthropicDirectClient`) translates internal messages to provider format, makes the API call, and translates the response back.
11. The response is added to `MessageHistory`. If it contains a `ToolCall`, `history.get_pending_tool_calls()` extracts it.

### Phase 3: Tool Execution

12. `tool_manager.run_tool(tool_call, history)` looks up the tool by `tool_name`.
13. `llm_tool.run_async(tool_input, history)` is called:
    - JSON Schema validation via `jsonschema.validate()`
    - Delegates to `run_impl()`
14. The specific tool executes (e.g., `ShellExecTool.run_impl()` calls `terminal_client.shell_exec()`).
15. The tool returns a `ToolImplOutput`.

### Phase 4: Result Feedback

16. The result is added to `MessageHistory` as a `ToolFormattedResult`.
17. Events (`TOOL_CALL`, `TOOL_RESULT`) are emitted to the WebSocket.
18. If the tool was a completion tool (`should_stop == True`), the loop ends.
19. Otherwise, the loop continues from step 8.

---

## 10. Key Design Patterns

### Agents as Tools (Compositional Agents)
`BaseAgent extends LLMTool`, making agents composable. The `ReviewerAgent` could theoretically be invoked as a tool by the primary agent, and the `FunctionCallAgent` itself has a tool-like interface.

### Provider Abstraction
The `LLMClient` interface isolates the rest of the system from provider-specific details. Adding a new LLM provider requires only implementing `generate()` with the appropriate translation logic.

### Client Abstraction for Execution Environments
The `TerminalClient` / `StrReplaceClient` pattern provides a uniform interface regardless of whether tools run locally, in Docker, or in E2B. This is achieved through a factory class that selects `LocalTerminalClient` or `RemoteTerminalClient`.

### Event-Driven Real-Time Communication
The `asyncio.Queue` + WebSocket pattern decouples the agent loop from the frontend. The agent pushes `RealtimeEvent` objects; a separate task drains the queue and sends them to the client.

### Single Tool Call Per Turn
The system enforces one tool call per LLM turn, simplifying execution flow and error handling. This is a deliberate choice for predictability over parallelism.

### Dynamic Tool Assembly
Tools are not hardcoded into agents. The `get_system_tools()` factory dynamically assembles the tool set based on configuration, feature flags, and available integrations.
