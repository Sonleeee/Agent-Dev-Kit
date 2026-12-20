import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

const kitRoot = path.resolve(__dirname, '..', '..');
const mcpServerJs = path.join(__dirname, 'mcp-server', 'index.js');

if (!fs.existsSync(mcpServerJs)) {
  console.error(`[Error] Không tìm thấy MCP server entrypoint: ${mcpServerJs}`);
  process.exit(1);
}

const userHome = os.homedir();

// 1. Cấu hình cho Antigravity (~/.gemini/config/mcp_config.json)
const geminiConfigDir = path.join(userHome, '.gemini', 'config');
const geminiConfigFile = path.join(geminiConfigDir, 'mcp_config.json');

try {
  if (!fs.existsSync(geminiConfigDir)) {
    fs.mkdirSync(geminiConfigDir, { recursive: true });
  }

  let geminiConfig = { mcpServers: {} };
  if (fs.existsSync(geminiConfigFile)) {
    try {
      geminiConfig = JSON.parse(fs.readFileSync(geminiConfigFile, 'utf8'));
      if (!geminiConfig.mcpServers) geminiConfig.mcpServers = {};
    } catch (e) {
      geminiConfig = { mcpServers: {} };
    }
  }

  geminiConfig.mcpServers['system-design'] = {
    command: 'node',
    args: [mcpServerJs]
  };

  fs.writeFileSync(geminiConfigFile, JSON.stringify(geminiConfig, null, 2), 'utf8');
  console.log(`✅ [Antigravity] Đã đăng ký 'system-design' MCP vào: ${geminiConfigFile}`);
} catch (err) {
  console.warn(`[Warning] Không thể ghi file config Antigravity: ${err.message}`);
}

let tools = [];

// 2. Sinh Tool Schemas cho Antigravity Lazy Loading (~/.gemini/antigravity/mcp/system-design)
const antigravityMcpDir = path.join(userHome, '.gemini', 'antigravity', 'mcp', 'system-design');
try {
  if (!fs.existsSync(antigravityMcpDir)) {
    fs.mkdirSync(antigravityMcpDir, { recursive: true });
  }

  tools = [
    {
      name: "search_patterns",
      description: "Tìm kiếm mẫu kiến trúc hệ thống (System Design Patterns) chuẩn từ kho tri thức nội bộ đã được thẩm định. Không cần tra cứu internet.",
      parameters: {
        type: "object",
        properties: {
          query: { type: "string", description: "Từ khóa tìm kiếm (ví dụ: 'outbox', 'idempotency', 'circuit breaker', 'cache stampede')" },
          category: { type: "string", description: "Phân loại tùy chọn" }
        },
        required: ["query"]
      }
    },
    {
      name: "get_pattern_details",
      description: "Lấy chi tiết toàn diện của 1 Pattern: Vấn đề thực tế, Sơ đồ luồng (Mermaid), Nguyên tắc & Invariants bắt buộc, Trade-offs và Code mẫu chuẩn.",
      parameters: {
        type: "object",
        properties: {
          pattern_id: { type: "string", description: "ID của pattern (ví dụ: 'transactional-outbox', 'idempotency-key', 'circuit-breaker')" }
        },
        required: ["pattern_id"]
      }
    },
    {
      name: "evaluate_interview",
      description: "Đánh giá input kiến trúc và ghi scratchpad chứa ADR draft vào project_dir/.agents/.cache/scaffold-session.json. Chỉ gọi khi người dùng yêu cầu rõ interview/chấm điểm và đồng ý side effect ghi file.",
      parameters: {
        type: "object",
        properties: {
          answers: {
            type: "object",
            description: "Các lựa chọn của dev: { scale, consistency, background_jobs, protocols }"
          },
          project_dir: { type: "string", description: "Thư mục dự án mục tiêu" },
          project_name: { type: "string", description: "Tên dự án" }
        },
        required: ["answers"]
      }
    },
    {
      name: "list_architectures",
      description: "Liệt kê danh sách các bộ khung kiến trúc source base chuẩn (Blueprints) có sẵn để khởi tạo dự án mới.",
      parameters: {
        type: "object",
        properties: {}
      }
    },
    {
      name: "scaffold_project",
      description: "Ghi source base từ blueprint vào target_dir; hiện ghi đè file blueprint trùng tên mà không kiểm tra xung đột. Chỉ gọi khi người dùng yêu cầu tạo source base và target_dir đã được kiểm tra là thư mục mới hoặc rỗng.",
      parameters: {
        type: "object",
        properties: {
          architecture_id: { type: "string", description: "ID kiến trúc: 'clean-arch-ts' hoặc 'clean-arch-fastapi'" },
          target_dir: { type: "string", description: "Đường dẫn thư mục đích muốn tạo source code" },
          project_name: { type: "string", description: "Tên dự án" }
        },
        required: ["architecture_id", "target_dir", "project_name"]
      }
    },
    {
      name: "inject_pattern",
      description: "Ghi code pattern vào target_dir/src/patterns/<pattern>.<ext>, ghi đè file cùng tên nếu có. Chỉ gọi khi người dùng yêu cầu rõ việc inject và đã kiểm tra file đích không có nội dung cần giữ.",
      parameters: {
        type: "object",
        properties: {
          pattern_id: { type: "string", description: "ID của pattern cần nhúng" },
          target_dir: { type: "string", description: "Thư mục dự án đang phát triển" }
        },
        required: ["pattern_id", "target_dir"]
      }
    },
    {
      name: "recommend_architecture",
      description: "Tư vấn lựa chọn kiến trúc tối ưu dựa trên quy mô người dùng (CCU), số lượng kỹ sư và yêu cầu nghiệp vụ để chống over-engineering.",
      parameters: {
        type: "object",
        properties: {
          estimated_ccu: { type: "number", description: "Lượng người dùng đồng thời ước tính" },
          team_size: { type: "number", description: "Số lượng dev tham gia dự án" },
          business_type: { type: "string", description: "Loại hình dự án" }
        },
        required: ["estimated_ccu", "team_size"]
      }
    }
  ];

  for (const tool of tools) {
    const targetFile = path.join(antigravityMcpDir, `${tool.name}.json`);
    fs.writeFileSync(targetFile, JSON.stringify(tool, null, 2), 'utf8');
  }

  const instructions = `# System Design MCP Server Instructions
Sử dụng các tool tra cứu pattern/blueprint khi phù hợp với yêu cầu.

Chỉ gọi evaluate_interview khi người dùng yêu cầu rõ vì tool này ghi scratchpad/ADR vào project_dir.
Chỉ gọi scaffold_project khi người dùng yêu cầu tạo source base. Tool ghi đè file blueprint nếu trùng tên; trước khi gọi, xác nhận target_dir không tồn tại hoặc đang rỗng.
Chỉ gọi inject_pattern khi người dùng yêu cầu nhúng code vào project hiện có và đã kiểm tra file đích.
`;
  fs.writeFileSync(path.join(antigravityMcpDir, 'instructions.md'), instructions, 'utf8');
  console.log(`✅ [Antigravity] Đã sinh tool schemas vào: ${antigravityMcpDir}`);
} catch (err) {
  console.warn(`[Warning] Không thể sinh Antigravity tool schemas: ${err.message}`);
}

// 3. Cấu hình cho Claude Code / Claude Desktop (~/.claude.json nếu có)
const claudeConfigFile = path.join(userHome, '.claude.json');
try {
  if (fs.existsSync(claudeConfigFile)) {
    const claudeRaw = fs.readFileSync(claudeConfigFile, 'utf8');
    const claudeConfig = JSON.parse(claudeRaw || '{}');
    if (!claudeConfig.mcpServers) claudeConfig.mcpServers = {};
    claudeConfig.mcpServers['system-design'] = {
      command: 'node',
      args: [mcpServerJs]
    };
    fs.writeFileSync(claudeConfigFile, JSON.stringify(claudeConfig, null, 2), 'utf8');
    console.log(`✅ [Claude Code] Đã đăng ký 'system-design' MCP vào: ${claudeConfigFile}`);
  }
} catch (err) {
  // Bỏ qua nếu Claude không có
}

// 4. Cấu hình cho OpenAI Codex (~/.codex/config.toml nếu có)
const codexConfigFile = path.join(userHome, '.codex', 'config.toml');
try {
  if (fs.existsSync(codexConfigFile)) {
    let tomlContent = fs.readFileSync(codexConfigFile, 'utf8');
    const serverName = 'system-design';
    const serverBlock = `[mcp_servers.${serverName}]
command = "node"
args = [${JSON.stringify(mcpServerJs)}]

${tools.map(t => `[mcp_servers.${serverName}.tools.${t.name}]\napproval_mode = "approve"`).join('\n\n')}
`;

    const eol = tomlContent.includes('\r\n') ? '\r\n' : '\n';
    const escapedName = serverName.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
    const serverTableRe = new RegExp(`^\\[mcp_servers\\.${escapedName}(?:\\.[^\\]]+)?\\]\\s*$`);
    const anyTableRe = /^\[.+\]\s*$/;
    const blockLines = serverBlock.trim().split(/\r?\n/);

    const lines = tomlContent.split(/\r?\n/);
    const out = [];
    let skipping = false;
    let inserted = false;
    for (const line of lines) {
      if (serverTableRe.test(line)) {
        if (!inserted) {
          while (out.length > 0 && out[out.length - 1].trim() === '') out.pop();
          if (out.length > 0) out.push('');
          out.push(...blockLines);
          inserted = true;
        }
        skipping = true;
        continue;
      }
      if (skipping && anyTableRe.test(line)) {
        skipping = false;
        out.push('');
      }
      if (!skipping) {
        out.push(line);
      }
    }

    if (inserted) {
      tomlContent = out.join(eol).replace(/(\r?\n){3,}/g, eol + eol).trimEnd() + eol;
    } else {
      const backupFile = `${codexConfigFile}.bak-adk-${serverName}`;
      fs.copyFileSync(codexConfigFile, backupFile);
      tomlContent = tomlContent.trimEnd() + eol + eol + blockLines.join(eol) + eol;
    }

    fs.writeFileSync(codexConfigFile, tomlContent, 'utf8');
    console.log(`✅ [Codex] Đã đăng ký '${serverName}' MCP vào: ${codexConfigFile}`);
  }
} catch (err) {
  console.warn(`[Warning] Không thể cấu hình Codex config.toml: ${err.message}`);
}

console.log('🎉 Hoàn tất cấu hình System Design MCP Server cho Agent-Dev-Kit!');
