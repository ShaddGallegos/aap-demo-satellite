(() => {
  "use strict";
  const state = { snapshot: null };
  const byId = (id) => document.getElementById(id);
  const text = (value) => String(value ?? "Unknown");
  const escapeHtml = (value) => text(value).replace(/[&<>'"]/g, (char) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", "'": "&#39;", '"': "&quot;" })[char]);
  const severity = (value) => ["critical", "high", "medium", "low", "healthy"].includes(String(value).toLowerCase()) ? String(value).toLowerCase() : "unknown";
  const badge = (value) => `<span class="badge severity-${severity(value)}">${escapeHtml(text(value))}</span>`;
  const formatTime = (value) => value ? new Intl.DateTimeFormat(undefined, { dateStyle: "medium", timeStyle: "medium" }).format(new Date(value)) : "Unknown";
  const setAlert = (message, type = "info") => { const element = byId("source-state"); element.className = `alert alert-${type}`; element.textContent = message; };
  const number = (value) => Number.isFinite(Number(value)) ? Number(value) : null;
  const percent = (value) => { const parsed = number(value); return parsed === null ? "Unknown" : `${Math.round(parsed)}%`; };

  function validate(snapshot) {
    if (!snapshot || typeof snapshot !== "object" || !snapshot.fleet || !Array.isArray(snapshot.nodes)) throw new Error("The evidence snapshot has an unsupported format.");
    return snapshot;
  }
  function renderSummary(snapshot) {
    const fleet = snapshot.fleet;
    byId("total-nodes").textContent = text(fleet.total_nodes ?? snapshot.nodes.length);
    byId("node-coverage").textContent = `${text(fleet.healthy_nodes ?? "Unknown")} reporting healthy`;
    byId("active-incidents").textContent = text(fleet.active_incidents ?? (snapshot.incidents || []).length);
    byId("incident-summary").textContent = text(fleet.incident_summary || "Severity evidence unavailable");
    byId("pqc-score").textContent = percent(fleet.pqc_readiness_percent);
    byId("pqc-summary").textContent = text(fleet.pqc_summary || "Readiness not assessed");
    byId("remediation-jobs").textContent = text(fleet.active_remediation_jobs ?? "Unknown");
    byId("last-updated").textContent = `Evidence updated ${formatTime(snapshot.generated_at)}`;
    const sources = Object.entries(snapshot.source_status || {}).map(([source, status]) => `${source}: ${status}`).join("; ");
    setAlert(sources ? `Evidence source status — ${sources}` : "No source status was provided.", sources.includes("error") ? "error" : sources.includes("unavailable") ? "warning" : "info");
  }
  function renderIssues(items = []) {
    byId("issues").innerHTML = items.length ? items.map((item) => `<tr><td>${badge(item.severity)}</td><td><strong>${escapeHtml(item.title)}</strong><div class="metadata">${escapeHtml(item.detail || "No detail supplied")}</div></td><td>${escapeHtml((item.affected_nodes || []).join(", ") || "Unknown")}</td><td>${escapeHtml(item.status || "Open")}</td><td>${escapeHtml(formatTime(item.updated_at))}</td></tr>`).join("") : '<tr><td colspan="5" class="empty">No issue evidence is available.</td></tr>';
  }
  function renderNodes(nodes) {
    const query = byId("node-filter").value.toLowerCase();
    const visible = nodes.filter((node) => [node.name, node.platform, node.status].join(" ").toLowerCase().includes(query));
    byId("nodes").innerHTML = visible.length ? visible.map((node) => `<tr><td><strong>${escapeHtml(node.name)}</strong><div class="metadata">${escapeHtml(node.role || "Role unknown")}</div></td><td>${escapeHtml(node.platform || "Unknown")}</td><td>${percent(node.cpu_percent)}</td><td>${percent(node.memory_percent)}</td><td>${badge(node.pqc_status || "unknown")}</td><td>${badge(node.status || "unknown")}</td></tr>`).join("") : '<tr><td colspan="6" class="empty">No nodes match this filter.</td></tr>';
  }
  function renderRecommendations(items = []) {
    byId("recommendations").innerHTML = items.length ? items.map((item) => `<li>${badge(item.severity || "info")}<strong>${escapeHtml(item.title)}</strong><p class="metadata">${escapeHtml(item.recommendation || "No action recommendation supplied")}</p><p class="metadata">Affected: ${escapeHtml((item.affected_nodes || []).join(", ") || "Unknown")} · ${escapeHtml(item.approval_required ? "Approval required" : "Review scope before action")}</p></li>`).join("") : '<li class="empty">No recommendation evidence is available.</li>';
  }
  function renderActivity(items = []) {
    byId("activity").innerHTML = items.length ? items.map((item) => `<li>${badge(item.severity || "low")}<strong>${escapeHtml(item.summary)}</strong><p class="metadata">${escapeHtml(item.node || "Node unknown")} · ${escapeHtml(formatTime(item.observed_at))}</p></li>`).join("") : '<li class="empty">No approved activity evidence is available.</li>';
  }
  function renderTopology(snapshot) {
    const dependencies = snapshot.dependencies || [];
    const nodes = [...new Set(dependencies.flatMap((edge) => [edge.source, edge.target]))].slice(0, 12);
    if (!nodes.length) { byId("topology").textContent = "No dependency evidence is available."; return; }
    const positions = Object.fromEntries(nodes.map((node, index) => [node, { x: 80 + (index % 4) * 210, y: 55 + Math.floor(index / 4) * 105 }]));
    const edges = dependencies.filter((edge) => positions[edge.source] && positions[edge.target]).map((edge) => { const a = positions[edge.source], b = positions[edge.target]; return `<line class="topology-edge ${severity(edge.impact) === "critical" ? "topology-impact" : ""}" x1="${a.x}" y1="${a.y}" x2="${b.x}" y2="${b.y}" />`; }).join("");
    const labels = nodes.map((node) => { const point = positions[node]; return `<g><rect class="topology-node" x="${point.x - 68}" y="${point.y - 19}" width="136" height="38" rx="2"/><text class="topology-label" x="${point.x}" y="${point.y + 4}" text-anchor="middle">${escapeHtml(node).slice(0, 20)}</text></g>`; }).join("");
    byId("topology").innerHTML = `<svg viewBox="0 0 820 280" aria-hidden="true">${edges}${labels}</svg>`;
    byId("topology-description").textContent = dependencies.map((edge) => `${edge.source} ${edge.relationship || "depends on"} ${edge.target}; impact ${edge.impact || "unknown"}.`).join(" ");
  }
  function render(snapshot) { renderSummary(snapshot); renderIssues(snapshot.incidents); renderNodes(snapshot.nodes); renderRecommendations(snapshot.recommendations); renderActivity(snapshot.activity); renderTopology(snapshot); }
  async function load() { try { const response = await fetch("api/v1/snapshot", { cache: "no-store" }); if (!response.ok) throw new Error(response.status === 404 ? "No evidence snapshot has been published yet." : `The reporting service returned ${response.status}.`); state.snapshot = validate(await response.json()); render(state.snapshot); } catch (error) { setAlert(error.message, "warning"); byId("last-updated").textContent = "Evidence unavailable"; } }
  function exportHtml() { if (!state.snapshot) { setAlert("A snapshot is required before an HTML export can be created.", "warning"); return; } const clone = document.documentElement.cloneNode(true); clone.querySelectorAll("script").forEach((element) => element.remove()); clone.querySelector("#source-state").textContent = `Standalone export generated ${new Date().toISOString()}. ${byId("source-state").textContent}`; const file = new Blob(["<!doctype html>\n", clone.outerHTML], { type: "text/html" }); const link = document.createElement("a"); link.href = URL.createObjectURL(file); link.download = "fleet-report.html"; link.click(); URL.revokeObjectURL(link.href); }
  byId("refresh").addEventListener("click", load); byId("export-html").addEventListener("click", exportHtml); byId("node-filter").addEventListener("input", () => state.snapshot && renderNodes(state.snapshot.nodes)); load(); window.setInterval(load, 5000);
})();
