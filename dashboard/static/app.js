"use strict";

const DASHBOARD_PREFERENCES_KEY = "aap-demo-dashboard-preferences-v1";
const DEFAULT_DASHBOARD_PREFERENCES = Object.freeze({
  density: "comfortable", homeView: "overview", navigationLayout: "groups",
});

const state = {
  sessionToken: "",
  payload: null,
  activeCategory: "All",
  activeView: "overview",
  activeDemo: "lightwell",
  activeWorkbook: "getting-started",
  activePatchLab: "windows",
  activeRole: "operator",
  selectedService: null,
  polling: null,
  dismissedOperationId: null,
  dismissTimer: null,
  restarting: false,
  refreshing: false,
  logsRefreshing: false,
  logs: {records: [], scope: ""},
  securityStatus: {state: "not_checked"},
  securityStatusRefreshing: false,
  securityReviewFilter: "all",
  logSource: "all",
  logSeverity: "all",
  logSort: "newest",
  mail: {messages: []},
  mailFilter: "all",
  selectedMail: null,
  aiTriageBusy: false,
  blueprintDraft: null,
  draggingBlueprintAddon: null,
  esdCatalogDecisions: {},
  rhisCatalogPlans: {},
  rhisSelectedComponents: [],
  rhisRequestedAction: "install",
  rhisPlanComponents: [],
  lastBackgroundRefreshAt: 0,
  esdImageDecision: "",
  scenarioApproval: null,
  dashboardPreferences: {...DEFAULT_DASHBOARD_PREFERENCES},
  visibleViews: new Set(["overview", "platform-plans", "demos", "howto", "rhokp", "patch-labs", "readiness", "observability", "install", "addons", "capabilities", "access", "mail"]),
};

const dashboardViews = [
  "overview", "platform-plans", "demos", "howto", "rhokp", "patch-labs", "readiness",
  "observability", "install", "addons", "capabilities", "access", "mail",
];

const elements = {
  alert: document.querySelector("#alert"),
  blueprintGrid: document.querySelector("#blueprint-grid"),
  blueprintMessage: document.querySelector("#blueprint-message"),
  blueprintPanel: document.querySelector("#blueprint-panel"),
  blueprintStatus: document.querySelector("#blueprint-status"),
  securityStatusPanel: document.querySelector("#security-status-panel"),
  securityStatusBadge: document.querySelector("#security-status-badge"),
  securityStatusGrid: document.querySelector("#security-status-grid"),
  securityStatusMessage: document.querySelector("#security-status-message"),
  securityStatusActions: document.querySelector("#security-status-actions"),
  securityStatusComponents: document.querySelector("#security-status-components"),
  securityStatusRefresh: document.querySelector("#security-status-refresh"),
  observabilityGrafana: document.querySelector("#observability-grafana"),
  observabilityLiveStatus: document.querySelector("#observability-live-status"),
  observabilityRefresh: document.querySelector("#observability-refresh"),
  observabilityServiceDetail: document.querySelector("#observability-service-detail"),
  observabilityServicesList: document.querySelector("#observability-services-list"),
  observabilitySummaryGrid: document.querySelector("#observability-summary-grid"),
  observabilityTopology: document.querySelector("#observability-topology"),
  observabilityWorkspaceSummary: document.querySelector("#observability-workspace-summary"),
  aiTriageClear: document.querySelector("#ai-triage-clear"),
  aiTriageConsent: document.querySelector("#ai-triage-consent"),
  aiTriageCopy: document.querySelector("#ai-triage-copy"),
  aiTriageAvailability: document.querySelector("#ai-triage-availability"),
  aiTriageDisable: document.querySelector("#ai-triage-disable"),
  aiTriageEndpoint: document.querySelector("#ai-triage-endpoint"),
  aiTriageEnable: document.querySelector("#ai-triage-enable"),
  aiTriageEndpointField: document.querySelector("#ai-triage-endpoint-field"),
  aiTriageForm: document.querySelector("#ai-triage-form"),
  aiTriageModel: document.querySelector("#ai-triage-model"),
  aiTriagePrompt: document.querySelector("#ai-triage-prompt"),
  aiTriageProvider: document.querySelector("#ai-triage-provider"),
  aiTriageResponse: document.querySelector("#ai-triage-response"),
  aiTriageStatus: document.querySelector("#ai-triage-status"),
  aiTriageSubmit: document.querySelector("#ai-triage-submit"),
  activityTimeline: document.querySelector("#activity-timeline"),
  blueprintBuilder: document.querySelector("#blueprint-builder"),
  openBlueprintBuilder: document.querySelector("#open-blueprint-builder"),
  workflowGrid: document.querySelector("#workflow-grid"),
  workflowMessage: document.querySelector("#workflow-message"),
  workflowPanel: document.querySelector("#workflow-panel"),
  workflowLogs: document.querySelector("#workflow-logs"),
  workflowStatus: document.querySelector("#workflow-status"),
  deferredWorkPanel: document.querySelector("#deferred-work-panel"),
  deferredWorkList: document.querySelector("#deferred-work-list"),
  addonGrid: document.querySelector("#addon-grid"),
  categoryFilter: document.querySelector("#category-filter"),
  demoMenu: document.querySelector("#demo-menu"),
  demoContent: document.querySelector("#demo-content"),
  viewMenu: document.querySelector("#view-menu"),
  viewMenuSelect: document.querySelector("#view-menu-select"),
  advancedTools: document.querySelector("#advanced-tools"),
  dashboardDensity: document.querySelector("#dashboard-density"),
  dashboardHomeView: document.querySelector("#dashboard-home-view"),
  dashboardNavigationLayout: document.querySelector("#dashboard-navigation-layout"),
  dashboardPreferences: document.querySelector("#dashboard-preferences"),
  dashboardPreferencesReset: document.querySelector("#dashboard-preferences-reset"),
  rhokpPanel: document.querySelector("#rhokp-view"),
  workbookMenu: document.querySelector("#workbook-menu"),
  workbookContent: document.querySelector("#workbook-content"),
  patchLabMenu: document.querySelector("#patch-lab-menu"),
  patchLabContent: document.querySelector("#patch-lab-content"),
  capacityGrid: document.querySelector("#capacity-grid"),
  capacityMessage: document.querySelector("#capacity-message"),
  capacityPanel: document.querySelector("#capacity-panel"),
  capacityStatus: document.querySelector("#capacity-status"),
  capabilitiesList: document.querySelector("#capabilities-list"),
  clusterIndicator: document.querySelector("#cluster-indicator"),
  clusterState: document.querySelector("#cluster-state"),
  clusterSummary: document.querySelector("#cluster-summary"),
  environmentOs: document.querySelector("#environment-os"),
  enterpriseStatus: document.querySelector("#enterprise-status"),
  lastUpdated: document.querySelector("#last-updated"),
  logsList: document.querySelector("#logs-list"),
  logsClear: document.querySelector("#logs-clear"),
  logsExport: document.querySelector("#logs-export"),
  logsLiveStatus: document.querySelector("#logs-live-status"),
  logsRefresh: document.querySelector("#logs-refresh"),
  logsScope: document.querySelector("#logs-scope"),
  logsSeverityFilter: document.querySelector("#logs-severity-filter"),
  logsSourceFilter: document.querySelector("#logs-source-filter"),
  logsSort: document.querySelector("#logs-sort"),
  logsSummary: document.querySelector("#logs-summary"),
  notificationLogs: document.querySelector("#notification-logs"),
  mailContent: document.querySelector("#mail-content"),
  mailActions: document.querySelector("#mail-actions"),
  mailFilter: document.querySelector("#mail-filter"),
  mailFilterSummary: document.querySelector("#mail-filter-summary"),
  mailList: document.querySelector("#mail-list"),
  mailSubject: document.querySelector("#mail-subject"),
  namespaceList: document.querySelector("#namespace-list"),
  readinessList: document.querySelector("#readiness-list"),
  readinessObservation: document.querySelector("#readiness-observation"),
  operationDetails: document.querySelector("#operation-details"),
  operationDismiss: document.querySelector("#operation-dismiss"),
  operationMessage: document.querySelector("#operation-message"),
  operationOutput: document.querySelector("#operation-output"),
  operationPanel: document.querySelector("#operation-panel"),
  operationStatus: document.querySelector("#operation-status"),
  refreshButton: document.querySelector("#refresh-button"),
  restartButton: document.querySelector("#restart-button"),
  routesList: document.querySelector("#routes-list"),
  roleFocusActions: document.querySelector("#role-focus-actions"),
  roleFocusHeading: document.querySelector("#role-focus-heading"),
  roleFocusMessage: document.querySelector("#role-focus-message"),
  roleSwitcherStatus: document.querySelector("#role-switcher-status"),
  serviceDetail: document.querySelector("#service-detail"),
  servicesList: document.querySelector("#services-list"),
  summaryGrid: document.querySelector("#summary-grid"),
  scenarioPanel: document.querySelector("#scenario-panel"),
  scenarioHeading: document.querySelector("#scenario-heading"),
  scenarioMessage: document.querySelector("#scenario-message"),
  scenarioStatus: document.querySelector("#scenario-status"),
  scenarioCapabilities: document.querySelector("#scenario-capabilities"),
  scenarioLifecycle: document.querySelector("#scenario-lifecycle"),
  scenarioReadiness: document.querySelector("#scenario-readiness"),
  brandProduct: document.querySelector("#brand-product"),
  dashboardTitle: document.querySelector("#dashboard-title"),
  dashboardContext: document.querySelector("#dashboard-context"),
  esdOverviewPanel: document.querySelector("#esd-overview-panel"),
  esdOverviewStatus: document.querySelector("#esd-overview-status"),
  esdOverviewMessage: document.querySelector("#esd-overview-message"),
  esdOverviewGrid: document.querySelector("#esd-overview-grid"),
  esdCatalogStatus: document.querySelector("#esd-catalog-status"),
  esdCatalogMessage: document.querySelector("#esd-catalog-message"),
  esdCatalogGrid: document.querySelector("#esd-catalog-grid"),
  rhisPlanDialog: document.querySelector("#rhis-plan-dialog"),
  rhisPlanFields: document.querySelector("#rhis-plan-fields"),
  rhisPlanMessage: document.querySelector("#rhis-plan-message"),
  rhisPlanSave: document.querySelector("#rhis-plan-save"),
  rhisPlanStatus: document.querySelector("#rhis-plan-status"),
  rhisPlanTitle: document.querySelector("#rhis-plan-title"),
  rhisPlanValidation: document.querySelector("#rhis-plan-validation"),
  rhisMonitoringStatus: document.querySelector("#rhis-monitoring-status"),
  rhisMonitoringMessage: document.querySelector("#rhis-monitoring-message"),
  rhisSystemGrid: document.querySelector("#rhis-system-grid"),
  rhisNodeGrid: document.querySelector("#rhis-node-grid"),
};

function escapeHtml(value) {
  return String(value ?? "")
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#039;");
}

function localAIAddon(payload = state.payload) {
  return (payload?.addons || []).find((addon) => addon.id === "ollama") || null;
}

function renderAITriageAvailability(payload = state.payload) {
  const projectProvider = elements.aiTriageProvider.value === "project";
  const configured = localAIAddon(payload)?.enabled === true;
  const unavailable = state.aiTriageBusy || payload?.operation?.status === "running" || !payload;
  elements.aiTriageEnable.hidden = !projectProvider || configured;
  elements.aiTriageDisable.hidden = !projectProvider || !configured;
  elements.aiTriageEnable.disabled = unavailable;
  elements.aiTriageDisable.disabled = unavailable;
  elements.aiTriageSubmit.disabled = state.aiTriageBusy || (projectProvider && !configured);
  if (state.aiTriageBusy) return;
  if (projectProvider && configured) {
    elements.aiTriageStatus.className = "pill enabled";
    elements.aiTriageStatus.textContent = "Local assistant configured";
    elements.aiTriageAvailability.textContent = "The owned local assistant is configured. Paste only redacted local evidence and opt in for one advisory response.";
  } else if (projectProvider) {
    elements.aiTriageStatus.className = "pill disabled";
    elements.aiTriageStatus.textContent = "Local assistant disabled";
    elements.aiTriageAvailability.textContent = "Enable local AI to install or start the owned Ollama assistant. It never enables a hosted provider.";
  } else {
    elements.aiTriageStatus.className = "pill disabled";
    elements.aiTriageStatus.textContent = "Custom local endpoint";
    elements.aiTriageAvailability.textContent = "Only a loopback Ollama-compatible endpoint is accepted. The dashboard does not store an endpoint, API key, or model credential.";
  }
}

function renderEnterpriseStatus(payload) {
  const scenario = payload.scenario?.name || "Platform workspace";
  const running = payload.inventory?.cluster?.state === "running";
  const activity = payload.operation?.status === "running" ? "Operation in progress" : "No active operation";
  elements.enterpriseStatus.innerHTML = [
    `<span><strong>Workspace</strong>${escapeHtml(scenario)}</span>`,
    "<span><strong>Scope</strong>Local-only</span>",
    `<span><strong>Health</strong><b class="pill ${running ? "enabled" : "warning"}">${running ? "Local control plane observed" : "Needs attention"}</b></span>`,
    `<span><strong>Activity</strong>${escapeHtml(activity)}</span>`,
  ].join("");
}

function renderActivityTimeline(payload) {
  const observation = payload.observation || {};
  const activities = [
    {title: "Inventory refreshed", detail: observation.collected_at || "Local status is being collected."},
    payload.scenario && {title: "Scenario selected", detail: `${payload.scenario.name} is active in its ${payload.scenario.phase || "design"} phase.`},
    payload.operation && payload.operation.status !== "idle" && {title: "Latest dashboard operation", detail: payload.operation.message || payload.operation.status},
    payload.scenario_approval?.current && {title: "Scoped local approval", detail: `Current until ${payload.scenario_approval.current.expires_at}.`},
  ].filter(Boolean);
  elements.activityTimeline.innerHTML = activities.map((item) => `<li><strong>${escapeHtml(item.title)}</strong><span>${escapeHtml(item.detail)}</span></li>`).join("");
}

async function refreshSessionToken() {
  const response = await fetch("/api/session", {
    headers: {"Content-Type": "application/json"},
  });
  const payload = await response.json().catch(() => ({}));
  if (!response.ok || typeof payload.token !== "string" || !payload.token) {
    throw new Error(payload.error || "Could not refresh the dashboard session");
  }
  state.sessionToken = payload.token;
}

async function api(path, options = {}, mayRefreshSession = true) {
  const response = await fetch(path, {
    ...options,
    headers: {
      "Content-Type": "application/json",
      ...(state.sessionToken ? {"X-AAP-Demo-Token": state.sessionToken} : {}),
      ...(options.headers || {}),
    },
  });
  const payload = await response.json().catch(() => ({}));
  // A dashboard restart rotates its memory-only token. The server rejects the
  // request before reading its body, so one retry with a fresh token cannot
  // duplicate an add-on operation or other state-changing request.
  if (response.status === 403 && payload.error === "Invalid session token" && mayRefreshSession && path !== "/api/session") {
    await refreshSessionToken();
    return api(path, options, false);
  }
  if (!response.ok) {
    throw new Error(payload.error || `Request failed with status ${response.status}`);
  }
  return payload;
}

function showAlert(message) {
  elements.alert.textContent = message;
  elements.alert.classList.remove("hidden");
}

function clearAlert() {
  elements.alert.textContent = "";
  elements.alert.classList.add("hidden");
}

function summaryCard(label, value, tone = "") {
  return `<article class="summary-card ${escapeHtml(tone)}"><span>${escapeHtml(label)}</span><strong>${escapeHtml(value)}</strong></article>`;
}

const MAIL_FILTER_LABELS = {
  all: "All notifications",
  attention: "Needs attention",
  warning: "Warnings",
  error: "Errors",
  failure: "Failures",
  security: "Security",
};

function notificationFilterForWorkflow(status) {
  const normalized = String(status || "").toLowerCase();
  if (/(fail|fatal)/.test(normalized)) return "failure";
  if (/error/.test(normalized)) return "error";
  if (/(warn|defer|interrupt|running)/.test(normalized)) return "warning";
  return "attention";
}

function notificationFilterForService(service) {
  const normalized = `${service?.state || ""} ${service?.detail || ""}`.toLowerCase();
  if (/(fail|fatal)/.test(normalized)) return "failure";
  if (/error/.test(normalized)) return "error";
  if (/(warn|degrad|attention)/.test(normalized)) return "warning";
  return "all";
}

function notificationFilterLabel(filter) {
  return MAIL_FILTER_LABELS[filter] || MAIL_FILTER_LABELS.all;
}

function openNotifications(filter = "all") {
  state.mailFilter = Object.hasOwn(MAIL_FILTER_LABELS, filter) ? filter : "all";
  state.selectedMail = null;
  selectView("mail");
  renderMail(state.mail);
  if (state.selectedMail) void loadMailMessage(state.selectedMail);
  elements.mailFilter?.querySelector("button[aria-pressed='true']")?.focus();
}

function openNotificationLogs() {
  selectView("mail");
  renderLogs(state.logs);
  window.requestAnimationFrame(() => {
    elements.notificationLogs?.scrollIntoView({behavior: "smooth", block: "start"});
    elements.notificationLogs?.focus({preventScroll: true});
  });
}

function observabilityNotificationCard(label, value, tone, filter, description) {
  return `<button class="summary-card observability-notification-card ${escapeHtml(tone)}" type="button"
    data-observability-notifications="${escapeHtml(filter)}" aria-label="${escapeHtml(description || `Open ${notificationFilterLabel(filter).toLowerCase()}`)}">
    <span>${escapeHtml(label)}</span><strong>${escapeHtml(value)}</strong><small>Open ${escapeHtml(notificationFilterLabel(filter).toLowerCase())}</small>
  </button>`;
}

function renderSummary(inventory) {
  const cluster = inventory.cluster;
  const running = cluster.state === "running";
  elements.clusterIndicator.className = `status-dot ${running ? "running" : "stopped"}`;
  elements.clusterState.textContent = running ? "Cluster running" : `Cluster ${cluster.state}`;
  elements.clusterSummary.textContent =
    `${cluster.name || "Local cluster"} · Kubernetes ${cluster.kubernetes_version} · ${inventory.host.architecture}`;
  elements.environmentOs.textContent =
    `Host OS: ${inventory.host.os || "Unknown"}` +
    (cluster.vm?.guest_os ? ` · CRC guest OS: ${cluster.vm.guest_os}` : "") +
    (inventory.host.aap_subscription ? ` · AAP subscription: ${inventory.host.aap_subscription}` : "");

  const healthyNamespaces = inventory.namespaces.filter((namespace) => namespace.ready).length;
  const readyPods = inventory.pods.filter(
    (pod) => pod.phase === "Running" && pod.ready_containers === pod.total_containers,
  ).length;
  const capacity = inventory.storage?.capacity_planning || {};
  const disk = capacity.actual_vm_disk_gib == null
    ? (cluster.vm?.disk || "Unavailable")
    : `${capacity.actual_vm_used_gib} / ${capacity.actual_vm_disk_gib} GiB`;
  const diskPercent = capacity.actual_vm_disk_gib
    ? Math.round((capacity.actual_vm_used_gib / capacity.actual_vm_disk_gib) * 100)
    : Number.parseInt(String(disk).match(/\((\d+)% used\)/)?.[1] || "0", 10);
  const diskTone = diskPercent >= 90 ? "critical" : diskPercent >= 80 ? "warning" : "";
  const fleetV2Count = (inventory.fleet_v2 || []).length;
  const fleetTotal = (inventory.fleet || []).length + fleetV2Count;
  const serviceState = (id) => {
    const service = (state.payload?.services || []).find((item) => item.id === id);
    return service?.state === "healthy" ? "Installed" : service ? "Attention" : "Not installed";
  };
  elements.summaryGrid.innerHTML = [
    summaryCard("Namespaces ready", `${healthyNamespaces}/${inventory.namespaces.length}`),
    summaryCard("Pods ready", `${readyPods}/${inventory.pods.length}`),
    summaryCard("Active routes", inventory.routes.filter((route) => route.admitted).length),
    summaryCard("Fleet nodes", fleetTotal || "0"),
    summaryCard("Disk usage", disk, diskTone),
    summaryCard("Blueprints", state.payload?.environment_blueprints?.length || "0"),
    summaryCard("Local Gitea", serviceState("gitea"), serviceState("gitea") === "Installed" ? "" : "warning"),
    summaryCard("Local Grafana", serviceState("grafana"), serviceState("grafana") === "Installed" ? "" : "warning"),
    summaryCard("Python v2 CLI", inventory.tool?.v2_available ? "Available" : "Not installed"),
  ].join("");
}

const scenarioNavigation = {
  default: {
    primary: ["overview", "platform-plans", "demos", "howto", "rhokp", "readiness", "observability", "access", "mail"],
    advanced: ["patch-labs", "addons", "capabilities"],
  },
  demo: {
    primary: ["overview", "demos", "howto", "rhokp", "readiness", "observability", "access", "mail"],
    advanced: ["platform-plans", "patch-labs", "addons", "capabilities"],
  },
  poc: {
    primary: ["overview", "platform-plans", "howto", "rhokp", "readiness", "observability", "access", "mail"],
    advanced: ["demos", "patch-labs", "addons", "capabilities"],
  },
  consulting: {
    primary: ["overview", "platform-plans", "howto", "rhokp", "observability", "access", "mail"],
    advanced: ["readiness", "patch-labs", "addons", "capabilities"],
  },
  aas: {
    primary: ["overview", "platform-plans", "rhokp", "observability", "access", "mail"],
    advanced: ["howto", "readiness", "addons", "capabilities"],
  },
  esd: {
    primary: ["overview", "install", "rhokp", "observability", "mail"],
    advanced: [],
  },
  education: {
    primary: ["overview", "howto", "rhokp", "readiness", "observability", "mail"],
    advanced: ["platform-plans", "demos", "patch-labs", "addons", "capabilities", "access"],
  },
};

const scenarioFocus = {
  demo: {
    title: "Demo next step",
    message: "Review readiness before opening a guided product demonstration.",
    actions: [["readiness", "Check readiness"]],
  },
  poc: {
    title: "PoC next step",
    message: "Review the bounded local platform plan before recording evaluation evidence.",
    actions: [["platform-plans", "Review the plan"]],
  },
  consulting: {
    title: "Consulting next step",
    message: "Record the local assessment plan before seeking customer connectivity or credentials.",
    actions: [["platform-plans", "Review the plan"]],
  },
  aas: {
    title: "Service next step",
    message: "Review observed service evidence before proposing any tenant or connectivity work.",
    actions: [["observability", "Review observability"]],
  },
  esd: {
    title: "RHIS next step",
    message: "Choose compatible RHIS systems and prepare one non-secret environment plan.",
    actions: [["install", "Plan RHIS systems"]],
  },
  education: {
    title: "Education next step",
    message: "Begin with the guided learning material and verify local readiness before a lab exercise.",
    actions: [["howto", "Open learning guidance"]],
  },
};

function scenarioNavigationProfile(scenario) {
  return scenarioNavigation[scenario?.id] || scenarioNavigation.default;
}

function renderScenarioNavigation(scenario) {
  const navigation = scenarioNavigationProfile(scenario);
  const visible = new Set([...navigation.primary, ...navigation.advanced]);
  state.visibleViews = visible;
  document.body.classList.toggle("scenario-dashboard", Boolean(scenario));
  elements.viewMenu.querySelectorAll("button[data-view]").forEach((button) => {
    button.hidden = !visible.has(button.dataset.view);
  });
  elements.viewMenuSelect.querySelectorAll("option").forEach((option) => {
    const allowed = visible.has(option.value);
    option.hidden = !allowed;
    option.disabled = !allowed;
  });
  elements.advancedTools.hidden = navigation.advanced.length === 0;
  if (navigation.advanced.length === 0) collapseAdvancedTools();
  if (!visible.has(state.activeView)) selectView("overview");
  elements.viewMenuSelect.value = state.activeView;
}

function collapseAdvancedTools({restoreFocus = false} = {}) {
  if (!elements.advancedTools?.open) return;
  elements.advancedTools.open = false;
  if (restoreFocus) elements.advancedTools.querySelector("summary")?.focus?.();
}

function readDashboardPreferences() {
  try {
    const value = JSON.parse(window.localStorage?.getItem(DASHBOARD_PREFERENCES_KEY) || "{}");
    return {
      density: value?.density === "compact" ? "compact" : "comfortable",
      homeView: dashboardViews.includes(value?.homeView) ? value.homeView : "overview",
      navigationLayout: value?.navigationLayout === "selector" ? "selector" : "groups",
    };
  } catch (_) {
    return {...DEFAULT_DASHBOARD_PREFERENCES};
  }
}

function applyDashboardPreferences(preferences) {
  state.dashboardPreferences = preferences;
  document.body.classList.toggle("compact-density", preferences.density === "compact");
  document.body.classList.toggle("section-selector-navigation", preferences.navigationLayout === "selector");
  elements.dashboardDensity.value = preferences.density;
  elements.dashboardHomeView.value = preferences.homeView;
  elements.dashboardNavigationLayout.value = preferences.navigationLayout;
}

function saveDashboardPreferences() {
  const preferences = {
    density: elements.dashboardDensity.value === "compact" ? "compact" : "comfortable",
    homeView: dashboardViews.includes(elements.dashboardHomeView.value)
      ? elements.dashboardHomeView.value : "overview",
    navigationLayout: elements.dashboardNavigationLayout.value === "selector" ? "selector" : "groups",
  };
  try {
    window.localStorage?.setItem(DASHBOARD_PREFERENCES_KEY, JSON.stringify(preferences));
  } catch (_) {
    showAlert("Display options could not be saved in this browser. They remain active for this page.");
  }
  applyDashboardPreferences(preferences);
}

function resetDashboardPreferences() {
  try {
    window.localStorage?.removeItem(DASHBOARD_PREFERENCES_KEY);
  } catch (_) {
    // The in-memory reset still gives the user a predictable safe result.
  }
  applyDashboardPreferences({...DEFAULT_DASHBOARD_PREFERENCES});
  elements.dashboardPreferences.open = false;
}

const roleFocus = {
  operator: {
    title: "Operator workspace",
    message: "Review current workflow state, deferred work, and redacted diagnostics before taking an explicitly approved action.",
    actions: [["mail-logs", "Review diagnostics"], ["access", "Open service catalog"], ["mail", "Review notifications"]],
    preferredViews: ["access", "overview", "mail"],
    selection: "Services, diagnostics, and notifications are prioritized.",
  },
  learner: {
    title: "Learning workspace",
    message: "Start with guided workbooks and readiness evidence, then open a native console only when the learning step calls for it.",
    actions: [["howto", "Open guided workbooks"], ["readiness", "Check demo readiness"], ["demos", "Explore demos"]],
    preferredViews: ["howto", "rhokp", "overview"],
    selection: "Guidance, readiness, and demos are prioritized.",
  },
  observer: {
    title: "Observability workspace",
    message: "Compare the live local inventory with normalized event evidence. Grafana is linked when installed, but no telemetry source is assumed.",
    actions: [["observability", "Open observability"], ["mail-logs", "Review events"], ["overview", "View environment summary"]],
    preferredViews: ["observability", "mail", "overview"],
    selection: "Observability and local event evidence are prioritized.",
  },
};

function roleLandingView(role) {
  const candidates = roleFocus[role]?.preferredViews || roleFocus.operator.preferredViews;
  return candidates.find((view) => state.visibleViews.has(view)) || "overview";
}

function selectRole(role) {
  if (!Object.prototype.hasOwnProperty.call(roleFocus, role)) return;
  state.activeRole = role;
  renderRoleFocus();
  selectView(roleLandingView(role));
}

function renderRoleFocus() {
  const scenario = state.payload?.scenario;
  const scenarioGuide = scenarioFocus[scenario?.id];
  const role = roleFocus[state.activeRole] || roleFocus.operator;
  const collectedAt = state.payload?.observation?.collected_at;
  const blocker = (scenario?.workspace?.readiness || []).find(
    (item) => !["ready", "complete"].includes(item.state),
  );
  const scenarioContext = scenarioGuide
    ? ` Scenario next step: ${scenarioGuide.message} Current state: ${String(scenario.phase || "planned").replace(/-/g, " ")}. Blocker: ${blocker ? `${blocker.label}: ${blocker.detail}` : "none reported by local evidence"}. ${collectedAt ? `Local evidence recorded ${collectedAt}.` : "Local evidence time is not available yet."}`
    : "";
  const actions = scenarioGuide
    ? [...scenarioGuide.actions, ...role.actions.filter(([view]) => !scenarioGuide.actions.some(([scenarioView]) => scenarioView === view))]
    : role.actions;
  elements.roleFocusHeading.textContent = role.title;
  elements.roleFocusMessage.textContent = `${role.message}${scenarioContext}`;
  elements.roleFocusActions.innerHTML = actions.map(([view, label]) =>
    `<button class="button secondary" type="button" data-role-view="${escapeHtml(view)}">${escapeHtml(label)}</button>`,
  ).join("");
  elements.roleFocusActions.querySelectorAll("button[data-role-view]").forEach((button) => {
    button.addEventListener("click", () => {
      if (button.dataset.roleView === "mail-logs") openNotificationLogs();
      else selectView(button.dataset.roleView);
    });
  });
  document.querySelectorAll("button[data-role]").forEach((button) => {
    const active = button.dataset.role === state.activeRole;
    button.classList.toggle("active", active);
    button.setAttribute("aria-pressed", String(active));
  });
  if (elements.roleSwitcherStatus) {
    elements.roleSwitcherStatus.textContent = `${role.title}: ${role.selection}`;
  }
}

function selectService(serviceId) {
  state.selectedService = serviceId;
  renderServiceCatalog(state.payload?.services || []);
  renderObservabilityWorkspace(
    state.payload?.inventory || {}, state.payload?.services || [], state.payload?.grafana_services || [],
  );
}

function openServiceLogs(service) {
  state.logSource = service.source;
  state.logSeverity = "all";
  openNotificationLogs();
}

function servicePillClass(service) {
  return service.state === "healthy" ? "running" : service.state === "disabled" ? "disabled" : "degraded";
}

function serviceWorkflowText() {
  const workflow = state.payload?.workflow;
  if (!workflow) return "No local workflow journal is available.";
  const progress = workflow.planned_total
    ? `${workflow.completed_phases || 0}/${workflow.planned_total} planned phases complete`
    : "workflow progress unavailable";
  return workflow.current_phase?.name
    ? `${workflow.workflow || "Local workflow"}: ${progress}; currently ${workflow.current_phase.name}.`
    : `${workflow.workflow || "Local workflow"}: ${workflow.status || "unknown"}; ${progress}.`;
}

function serviceResourceText() {
  const inventory = state.payload?.inventory || {};
  const readyPods = (inventory.pods || []).filter(
    (pod) => pod.phase === "Running" && pod.ready_containers === pod.total_containers,
  ).length;
  return `${readyPods}/${(inventory.pods || []).length} pods ready · ${(inventory.routes || []).filter((route) => route.admitted).length} admitted routes · ${(inventory.namespaces || []).length} namespaces observed`;
}

function serviceDetailMarkup(service, observability = false) {
  const note = observability
    ? "This view refreshes from local, redacted inventory. It does not claim per-service traffic, logs, CPU, memory, or time-series telemetry unless an approved source is configured in Grafana."
    : "Recovery remains explicit: review local evidence first, then use only the targeted action shown by the workflow or native product console.";
  return `
    <div class="service-detail-heading"><div><p class="eyebrow">${escapeHtml(service.category)}</p><h3>${escapeHtml(service.name)}</h3></div><span class="pill ${servicePillClass(service)}">${escapeHtml(service.state)}</span></div>
    <dl class="service-metadata"><div><dt>Current status</dt><dd>${escapeHtml(service.detail)}</dd></div><div><dt>Source node</dt><dd>${escapeHtml(service.node)}</dd></div><div><dt>Event source</dt><dd><code>${escapeHtml(service.source)}</code></dd></div><div><dt>Workflow position</dt><dd>${escapeHtml(serviceWorkflowText())}</dd></div><div><dt>Observed resource context</dt><dd>${escapeHtml(serviceResourceText())}</dd></div></dl>
    <p class="muted">${escapeHtml(note)}</p>
    ${featureGuidanceMarkup(service.id)}
    <div class="service-detail-actions">
      <button class="button secondary" type="button" data-service-logs>View related local events</button>
      <button class="button secondary" type="button" data-service-notifications data-service-notification-filter="${escapeHtml(notificationFilterForService(service))}">Open ${escapeHtml(notificationFilterLabel(notificationFilterForService(service)).toLowerCase())}</button>
      ${service.url ? `<a class="button secondary" href="${escapeHtml(service.url)}" target="_blank" rel="noopener noreferrer">Open native console</a>` : ""}
    </div>`;
}

function bindServiceDetail(container, service) {
  container.querySelector("button[data-service-logs]")?.addEventListener("click", () => openServiceLogs(service));
  container.querySelector("button[data-service-notifications]")?.addEventListener("click", (event) => {
    openNotifications(event.currentTarget.dataset.serviceNotificationFilter || "all");
  });
  bindFeatureGuidance(container);
}

function renderServiceCatalog(services) {
  const items = Array.isArray(services) ? services : [];
  if (!items.some((service) => service.id === state.selectedService)) {
    state.selectedService = items[0]?.id || null;
  }
  elements.servicesList.innerHTML = items.length ? items.map((service) => `
    <button class="service-item ${service.id === state.selectedService ? "active" : ""}" type="button" data-service-id="${escapeHtml(service.id)}">
      <span><strong>${escapeHtml(service.name)}</strong><small>${escapeHtml(service.category)} · ${escapeHtml(service.node)}</small></span>
      <span class="pill ${service.state === "healthy" ? "running" : service.state === "disabled" ? "disabled" : "degraded"}">${escapeHtml(service.state)}</span>
    </button>`).join("") : '<p class="empty-state">No service context is available from the latest local inventory.</p>';
  elements.servicesList.querySelectorAll("button[data-service-id]").forEach((button) => {
    button.addEventListener("click", () => selectService(button.dataset.serviceId));
  });
  const service = items.find((item) => item.id === state.selectedService);
  if (!service) {
    elements.serviceDetail.innerHTML = '<p class="empty-state">Choose a service to view its operational context.</p>';
    return;
  }
  elements.serviceDetail.innerHTML = serviceDetailMarkup(service);
  bindServiceDetail(elements.serviceDetail, service);
}

function formatGib(value) {
  return value == null ? "Unavailable" : `${value} GiB`;
}

function renderCapacity(inventory) {
  const capacity = inventory.storage?.capacity_planning;
  if (!capacity) {
    elements.capacityPanel.classList.add("hidden");
    return;
  }
  elements.capacityPanel.classList.remove("hidden", "warning");
  const undersized = capacity.needs_rebuild;
  const pendingConfig = capacity.configured_not_applied;
  if (undersized || pendingConfig) {
    elements.capacityPanel.classList.add("warning");
  }
  elements.capacityStatus.className = `pill ${undersized || pendingConfig ? "degraded" : "running"}`;
  elements.capacityStatus.textContent = undersized ? "Undersized" : pendingConfig ? "Config not applied" : "Planned";
  elements.capacityGrid.innerHTML = [
    summaryCard("Current VM disk", formatGib(capacity.actual_vm_disk_gib)),
    summaryCard("VM free", formatGib(capacity.actual_vm_free_gib), undersized ? "critical" : ""),
    summaryCard("Recommended", formatGib(capacity.recommended_vm_disk_gib), undersized ? "warning" : ""),
    summaryCard("Host-only estimate", formatGib(capacity.host_only_gib)),
  ].join("");
  if (undersized) {
    elements.capacityMessage.textContent =
      `This VM is below the ${capacity.recommended_vm_disk_gib} GiB planning recommendation for the enabled add-ons. ` +
      "This planning estimate is not a resize trigger. At 90% disk usage, aap-demo start adds 20% capacity after checking host space and gracefully stopping CRC; no destructive rebuild is required.";
  } else if (pendingConfig) {
    elements.capacityMessage.textContent =
      `Configured CRC disk (${capacity.configured_crc_disk_gib} GiB) does not match the existing VM. ` +
      "A supported disk-size increase takes effect on the next stopped-VM CRC start. Separately, aap-demo start checks for 90% disk usage and adds 20% capacity when needed; it never rebuilds the VM automatically.";
  } else {
    elements.capacityMessage.textContent =
      "Conservative planning estimates include safety headroom and are not exact product requirements. Host-only storage is separate from the CRC VM.";
  }
}

function topologyGroups(services) {
  const items = Array.isArray(services) ? services : [];
  return [
    {label: "Foundation", match: (service) => service.category === "Platform" || service.id === "grafana" || service.id === "gitea"},
    {label: "Automation", match: (service) => service.category === "Add-on" || service.category === "OpenShift route"},
    {label: "Managed targets", match: (service) => service.category.includes("Fleet node")},
    {label: "Evidence", match: () => false, synthetic: true},
  ].map((group) => ({
    ...group,
    items: group.synthetic
      ? [{id: "workflow-evidence", name: "Workflow and local event evidence", state: state.payload?.workflow?.status === "failed" ? "warning" : "healthy", category: "Evidence", node: "Dashboard"}]
      : items.filter(group.match).slice(0, 8),
  })).filter((group) => group.items.length);
}

function renderObservabilityWorkspace(inventory, services, grafanaServices) {
  const items = Array.isArray(services) ? services : [];
  const grafana = Array.isArray(grafanaServices) ? grafanaServices[0] : null;
  if (!items.some((service) => service.id === state.selectedService)) {
    state.selectedService = items[0]?.id || null;
  }
  const ready = items.filter((service) => service.state === "healthy").length;
  const attention = items.filter((service) => service.state === "warning" || service.state === "error").length;
  const readyPods = (inventory.pods || []).filter(
    (pod) => pod.phase === "Running" && pod.ready_containers === pod.total_containers,
  ).length;
  const workflow = state.payload?.workflow;
  const workflowStatus = workflow?.status || "No workflow";
  elements.observabilityWorkspaceSummary.textContent = `${ready}/${items.length} observed services healthy · ${attention} need attention · ${serviceWorkflowText()}`;
  elements.observabilityLiveStatus.textContent = `Last dashboard refresh ${new Date().toLocaleTimeString()}`;
  const workflowFilter = notificationFilterForWorkflow(workflowStatus);
  elements.observabilitySummaryGrid.innerHTML = [
    observabilityNotificationCard("Services healthy", `${ready}/${items.length}`, attention ? "warning" : "", attention ? "attention" : "all", "Open notifications for observed services"),
    observabilityNotificationCard("Needs attention", attention || "0", attention ? "critical" : "", "attention", "Open warning, error, failure, and security notifications"),
    observabilityNotificationCard("Pods ready", `${readyPods}/${(inventory.pods || []).length}`, readyPods === (inventory.pods || []).length ? "" : "warning", readyPods === (inventory.pods || []).length ? "all" : "attention", "Open notifications related to pod readiness"),
    observabilityNotificationCard("Workflow", workflowStatus, workflowStatus === "failed" ? "critical" : workflowStatus === "running" ? "warning" : "", workflowFilter, "Open notifications related to the current workflow"),
    observabilityNotificationCard("Grafana", grafana ? "Linked" : "Not installed", grafana ? "" : "warning", grafana ? "all" : "warning", "Open Grafana and observability notifications"),
  ].join("");
  elements.observabilitySummaryGrid.querySelectorAll("button[data-observability-notifications]").forEach((button) => {
    button.addEventListener("click", () => openNotifications(button.dataset.observabilityNotifications));
  });
  elements.observabilityGrafana.classList.toggle("hidden", !grafana);
  if (grafana) elements.observabilityGrafana.href = grafana.url;

  elements.observabilityTopology.innerHTML = topologyGroups(items).map((group, index) => `
    <section class="topology-stage" role="listitem">
      <div class="topology-stage-heading"><span>${escapeHtml(group.label)}</span>${index < 3 ? '<span class="topology-arrow" aria-hidden="true">→</span>' : ""}</div>
      <div class="topology-nodes">${group.items.map((service) => service.id === "workflow-evidence" ? `
        <button class="topology-node ${service.state === "healthy" ? "healthy" : "warning"}" type="button" data-observability-notifications="${escapeHtml(workflowFilter)}"><strong>${escapeHtml(service.name)}</strong><small>${escapeHtml(service.category)} · Open ${escapeHtml(notificationFilterLabel(workflowFilter).toLowerCase())}</small></button>` : `
        <button class="topology-node ${escapeHtml(service.state)} ${service.id === state.selectedService ? "active" : ""}" type="button" data-observability-service="${escapeHtml(service.id)}"><strong>${escapeHtml(service.name)}</strong><small>${escapeHtml(service.node)}</small></button>`).join("")}</div>
    </section>`).join("") || '<p class="empty-state">No service relationships are available from the latest local inventory.</p>';
  elements.observabilityTopology.querySelectorAll("button[data-observability-service]").forEach((button) => {
    button.addEventListener("click", () => selectService(button.dataset.observabilityService));
  });
  elements.observabilityTopology.querySelectorAll("button[data-observability-notifications]").forEach((button) => {
    button.addEventListener("click", () => openNotifications(button.dataset.observabilityNotifications));
  });

  elements.observabilityServicesList.innerHTML = items.length ? items.map((service) => `
    <article class="observability-service-card ${service.id === state.selectedService ? "active" : ""}">
      <button class="observability-service-open" type="button" data-observability-service="${escapeHtml(service.id)}" aria-label="Inspect ${escapeHtml(service.name)}">
        <span class="service-state-mark ${servicePillClass(service)}" aria-hidden="true"></span><span><strong>${escapeHtml(service.name)}</strong><small>${escapeHtml(service.category)} · ${escapeHtml(service.node)}</small></span>
      </button>
      <button class="pill ${servicePillClass(service)} observability-notification-link" type="button" data-observability-notifications="${escapeHtml(notificationFilterForService(service))}" aria-label="Open ${escapeHtml(notificationFilterLabel(notificationFilterForService(service)).toLowerCase())} for ${escapeHtml(service.name)}">${escapeHtml(service.state)}</button>
    </article>`).join("") : '<p class="empty-state">No observed services are available from the latest local inventory.</p>';
  elements.observabilityServicesList.querySelectorAll("button[data-observability-service]").forEach((button) => {
    button.addEventListener("click", () => selectService(button.dataset.observabilityService));
  });
  elements.observabilityServicesList.querySelectorAll("button[data-observability-notifications]").forEach((button) => {
    button.addEventListener("click", () => openNotifications(button.dataset.observabilityNotifications));
  });
  const selected = items.find((service) => service.id === state.selectedService);
  if (!selected) {
    elements.observabilityServiceDetail.innerHTML = '<p class="empty-state">Choose a service to inspect its operational context.</p>';
    return;
  }
  elements.observabilityServiceDetail.innerHTML = serviceDetailMarkup(selected, true);
  bindServiceDetail(elements.observabilityServiceDetail, selected);
}

function renderBlueprints(blueprints) {
  const items = Array.isArray(blueprints) ? blueprints : [];
  elements.blueprintPanel.classList.remove("hidden", "warning");
  elements.blueprintStatus.className = `pill ${items.length ? "enabled" : "disabled"}`;
  elements.blueprintStatus.textContent = items.length ? `${items.length} saved` : "None saved";
  if (!items.length) {
    elements.blueprintGrid.innerHTML = "";
    elements.blueprintMessage.textContent =
      "Build a reviewable, non-secret platform plan with the guided Platform plans menu. The dashboard never displays ownership or credential-reference values after saving.";
    return;
  }
  elements.blueprintGrid.innerHTML = items.map((blueprint) => `
    <article class="summary-card ${blueprint.approval_required ? "" : "warning"}">
      <h3>${escapeHtml(blueprint.name)}</h3>
      <p>${escapeHtml(`${blueprint.cluster_preset} · create --${blueprint.create_profile} · ${blueprint.optional_addons} optional add-ons`)}</p>
      <button class="button primary blueprint-deploy" type="button" data-blueprint-deploy="${escapeHtml(blueprint.id)}" aria-label="Select and deploy ${escapeHtml(blueprint.name)}">Select and deploy</button>
    </article>`,
  ).join("");
  elements.blueprintGrid.querySelectorAll("button[data-blueprint-deploy]").forEach((button) => {
    button.addEventListener("click", () => deployBlueprint(button.dataset.blueprintDeploy, items.find((item) => item.id === button.dataset.blueprintDeploy)));
  });
  elements.blueprintMessage.textContent =
    "Select a saved blueprint to validate it and deploy its local foundation and chosen add-ons. Deployment requires a separate confirmation and uses only already-configured Vault references.";
}

function securityComponentVersion(value, fallback = "Runtime version not reported") {
  const version = String(value || "").trim();
  return version ? `Version ${version.replace(/^v(?=\d)/, "")}` : fallback;
}

function securityComponentCoverage(payload, status) {
  const inventory = payload?.inventory || {};
  const addons = Array.isArray(payload?.addons) ? payload.addons.filter((addon) => addon.enabled) : [];
  const openDemoVersion = String(inventory.tool?.version || "").match(/\d+(?:\.\d+)+/)?.[0] || "";
  return [
    {
      name: "Ansible Automation Platform",
      version: securityComponentVersion(status.version),
      category: "Platform",
      state: ["clear", "review"].includes(status.state) ? status.state : "not_checked",
      detail: ["clear", "review"].includes(status.state)
        ? "Public AAP release summary checked" : "Public AAP release summary not checked",
    },
    {
      name: "OpenShift local cluster",
      version: securityComponentVersion(
        inventory.cluster?.vm?.openshift_version || inventory.cluster?.kubernetes_version,
      ),
      category: "Platform",
      state: inventory.cluster?.state === "running" ? "native_review" : "unavailable",
      detail: inventory.cluster?.state === "running"
        ? "Observed locally; use native OpenShift security and update guidance" : "Cluster is not running or cannot be observed",
      serviceId: "local-cluster",
    },
    ...addons.map((addon) => {
      const configured = ["running", "enabled"].includes(addon.state);
      const statusPending = addon.status_pending === true;
      return {
        name: addon.name,
        // Add-on contracts do not claim a runtime product version. Show the
        // local OpenDemo revision separately rather than inventing one.
        version: securityComponentVersion(
          addon.version,
          openDemoVersion ? `OpenDemo configuration ${openDemoVersion}` : "Runtime version not reported",
        ),
        category: "Configured product",
        state: statusPending ? "status_pending" : configured ? "native_review" : "attention",
        detail: statusPending
          ? "Configured locally; live runtime status is still being collected"
          : configured
            ? "Configured locally; product-specific advisories require native review"
            : `${stateLabel(addon.state)} locally; review operational and security evidence`,
        serviceId: `addon-${addon.id}`,
      };
    }),
  ];
}

function securityComponentTone(component) {
  if (component.state === "clear") return "running";
  if (component.state === "review" || component.state === "attention") return "degraded";
  return "disabled";
}

function securityComponentLabel(component) {
  return {
    clear: "No listed findings",
    review: "Review advisories",
    attention: "Needs attention",
    native_review: "Native review needed",
    status_pending: "Live status pending",
    unavailable: "Unavailable",
    not_checked: "Not checked",
  }[component.state] || "Not checked";
}

function renderSecurityComponents(components) {
  const items = state.securityReviewFilter === "native_review"
    ? components.filter((component) => component.state === "native_review")
    : components;
  const services = new Set((state.payload?.services || []).map((service) => service.id));
  const filterControl = state.securityReviewFilter === "native_review"
    ? '<button class="button secondary security-review-reset" type="button" data-security-reviews-all>Show all products</button>'
    : "";
  elements.securityStatusComponents.innerHTML = `
    ${filterControl}
    ${items.map((component) => `
      <article class="security-status-component">
        <div><strong>${escapeHtml(component.name)} <span class="security-component-version">${escapeHtml(component.version)}</span></strong><span>${escapeHtml(component.category)} · ${escapeHtml(component.detail)}</span></div>
        <div class="security-status-component-actions">
          <span class="pill ${securityComponentTone(component)}">${escapeHtml(securityComponentLabel(component))}</span>
          ${component.state === "native_review" && services.has(component.serviceId)
            ? `<button class="button secondary" type="button" data-security-service="${escapeHtml(component.serviceId)}">Review service</button>`
            : ""}
        </div>
      </article>`).join("")}`;
  elements.securityStatusComponents.querySelector("button[data-security-reviews-all]")?.addEventListener("click", () => {
    state.securityReviewFilter = "all";
    renderSecurityComponents(components);
  });
  elements.securityStatusComponents.querySelectorAll("button[data-security-service]").forEach((button) => {
    button.addEventListener("click", () => openSecurityServiceReview(button.dataset.securityService));
  });
}

function openNativeSecurityReviews(components) {
  if (!components.some((component) => component.state === "native_review")) return;
  state.securityReviewFilter = "native_review";
  renderSecurityComponents(components);
  elements.securityStatusComponents.scrollIntoView?.({behavior: "smooth", block: "start"});
  elements.securityStatusComponents.focus?.({preventScroll: true});
}

function openSecurityServiceReview(serviceId) {
  const services = state.payload?.services || [];
  if (!services.some((service) => service.id === serviceId)) return;
  selectService(serviceId);
  selectView("access");
  elements.serviceDetail.scrollIntoView?.({behavior: "smooth", block: "start"});
  elements.serviceDetail.focus?.({preventScroll: true});
}

function renderSecurityStatus(securityStatus, payload = state.payload) {
  const status = securityStatus && typeof securityStatus === "object"
    ? securityStatus : {state: "not_checked"};
  const stateName = String(status.state || "not_checked");
  const version = status.version || "Unknown";
  const hasSummary = ["review", "clear"].includes(stateName);
  const tone = stateName === "clear" ? "running" : stateName === "review" || stateName === "unavailable" ? "degraded" : "disabled";
  const label = stateName === "clear" ? "No listed findings"
    : stateName === "review" ? "Review updates"
      : stateName === "unavailable" ? "Unavailable" : "Not checked";
  elements.securityStatusPanel.classList.toggle("warning", stateName === "review" || stateName === "unavailable");
  elements.securityStatusBadge.className = `pill ${tone}`;
  elements.securityStatusBadge.textContent = label;
  const components = securityComponentCoverage(payload, status);
  const nativeReviewCount = components.filter((component) => component.state === "native_review").length;
  elements.securityStatusGrid.innerHTML = [
    summaryCard("Products in scope", components.length),
    summaryCard("Configured products", components.filter((component) => component.category === "Configured product").length),
    nativeReviewCount
      ? `<button class="summary-card summary-card-action warning" type="button" data-security-native-reviews aria-label="Review ${nativeReviewCount} products needing native review"><span>Native reviews needed</span><strong>${nativeReviewCount}</strong><small>Open review queue</small></button>`
      : summaryCard("Native reviews needed", 0),
    summaryCard("AAP advisories", status.advisories ?? "Not checked", Number(status.advisories) ? "warning" : ""),
    ...(hasSummary ? [
      summaryCard("AAP support phase", status.support_phase || "Unknown"),
      summaryCard("New open CVEs", status.new_open_cves ?? 0, Number(status.new_open_cves) ? "warning" : ""),
      summaryCard("Current-image findings", status.image_findings ?? 0, Number(status.image_findings) ? "critical" : ""),
    ] : []),
  ].join("");
  elements.securityStatusGrid.querySelector("button[data-security-native-reviews]")?.addEventListener("click", () => {
    openNativeSecurityReviews(components);
  });
  renderSecurityComponents(components);
  const updated = status.last_updated ? ` Source last updated ${status.last_updated}.` : "";
  const stale = status.stale ? " The saved result is over 15 minutes old; check again before relying on it." : "";
  elements.securityStatusMessage.textContent = `${status.scope || "AAP public status is unavailable."} ${components.length} installed or configured product${components.length === 1 ? " is" : "s are"} listed below from local inventory. A local configuration record does not establish product security posture.${updated}${stale}`;
  const details = typeof status.details_url === "string" ? status.details_url : "";
  const official = typeof status.official_guidance_url === "string" ? status.official_guidance_url : "";
  elements.securityStatusActions.innerHTML = [
    '<button id="security-status-refresh" class="button secondary" type="button">Check AAP release status</button>',
    details ? `<a class="button secondary" href="${escapeHtml(details)}" target="_blank" rel="noopener noreferrer">Open release details</a>` : "",
    official ? `<a class="button secondary" href="${escapeHtml(official)}" target="_blank" rel="noopener noreferrer">Red Hat security guidance</a>` : "",
  ].join("");
  elements.securityStatusRefresh = document.querySelector("#security-status-refresh");
  elements.securityStatusRefresh.disabled = state.securityStatusRefreshing;
  elements.securityStatusRefresh.textContent = state.securityStatusRefreshing ? "Checking AAP…" : "Check AAP release status";
  elements.securityStatusRefresh.addEventListener("click", refreshSecurityStatus);
}

async function refreshSecurityStatus() {
  if (state.securityStatusRefreshing) return;
  state.securityStatusRefreshing = true;
  renderSecurityStatus(state.securityStatus);
  try {
    state.securityStatus = await api("/api/security-status?refresh=1");
    if (state.securityStatus.state === "unavailable") {
      showAlert("The public security status could not be checked. No environment update was applied.");
    } else {
      clearAlert();
    }
  } catch (error) {
    showAlert(error.message);
  } finally {
    state.securityStatusRefreshing = false;
    renderSecurityStatus(state.securityStatus);
  }
}

function blueprintProfile(profiles) {
  return profiles.find((profile) => profile.id === state.blueprintDraft?.profile) || profiles[0];
}

function blueprintPreview(profile) {
  if (!profile || !state.blueprintDraft) {
    return "Choose a foundation to begin.";
  }
  return JSON.stringify({
    schema_version: 1,
    name: state.blueprintDraft.name || profile.name,
    description: state.blueprintDraft.description || profile.plan_description,
    provider: {kind: "local"},
    cluster: {preset: state.blueprintDraft.cluster_preset, ownership: "aap-demo"},
    intent: {create_profile: profile.create_profile, optional_addons: state.blueprintDraft.optional_addons},
    ownership: "[entered locally; redacted from dashboard]",
    credential_refs: "[derived reference names; redacted from dashboard]",
    governance: {change_approval_required: true, external_actions_allowed: false, evidence_retention: "redacted-local"},
  }, null, 2);
}

function renderBlueprintPreview(profile) {
  const preview = elements.blueprintBuilder.querySelector("#blueprint-preview");
  if (preview) {
    preview.textContent = blueprintPreview(profile);
  }
}

function newBlueprintDraft(profile) {
  return {
    profile: profile.id, name: profile.name, description: profile.plan_description,
    customer_id: "", operator: "", approval_contact: "", cost_center: "",
    cluster_preset: "openshift", optional_addons: [...profile.optional_addons],
  };
}

function blueprintCommand(profile, preset) {
  const profileFlag = profile?.create_profile;
  const presetFlag = preset === "openshift" ? "--sno" : "--microshift";
  return profileFlag ? `aap-demo create --${profileFlag} ${presetFlag}` : "";
}

function blueprintPortableDocument(draft) {
  return {
    schema_version: 1,
    kind: "aap-demo-dashboard-blueprint",
    profile: draft.profile,
    name: draft.name,
    description: draft.description,
    cluster_preset: draft.cluster_preset,
    optional_addons: [...draft.optional_addons],
    ownership: {
      customer_id: draft.customer_id,
      operator: draft.operator,
      approval_contact: draft.approval_contact,
      cost_center: draft.cost_center,
    },
  };
}

function blueprintFileName(name) {
  const stem = String(name || "aap-demo-blueprint")
    .toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "");
  return `${stem || "aap-demo-blueprint"}.json`;
}

function importedBlueprintText(value, label, maximum) {
  if (typeof value !== "string") throw new Error(`${label} must be plain text.`);
  const text = value.trim();
  if (!text || text.length > maximum || /[\u0000-\u001f]/.test(text)) {
    throw new Error(`${label} must be between 1 and ${maximum} printable characters.`);
  }
  return text;
}

function importedBlueprintDraft(text, profiles) {
  let document;
  try {
    document = JSON.parse(text);
  } catch {
    throw new Error("Choose a valid JSON blueprint file.");
  }
  if (!document || typeof document !== "object" || Array.isArray(document)) {
    throw new Error("Choose a JSON blueprint object.");
  }
  const legacyIntent = document.intent && typeof document.intent === "object" ? document.intent : {};
  const profileId = typeof document.profile === "string"
    ? document.profile
    : profiles.find((profile) => profile.create_profile === legacyIntent.create_profile)?.id;
  const profile = profiles.find((item) => item.id === profileId);
  if (!profile) throw new Error("The imported blueprint uses an unsupported foundation.");
  const cluster = document.cluster && typeof document.cluster === "object" ? document.cluster : {};
  const preset = document.cluster_preset ?? cluster.preset;
  if (!["openshift", "microshift"].includes(preset)) {
    throw new Error("Choose Single-node OpenShift or MicroShift in the imported blueprint.");
  }
  const addons = document.optional_addons ?? legacyIntent.optional_addons;
  if (!Array.isArray(addons) || addons.some((addon) => typeof addon !== "string" || !profile.optional_addons.includes(addon))) {
    throw new Error("The imported blueprint includes an unavailable optional capability.");
  }
  if (new Set(addons).size !== addons.length) throw new Error("The imported blueprint repeats an optional capability.");
  const ownership = document.ownership && typeof document.ownership === "object" ? document.ownership : document;
  const draft = {
    profile: profile.id,
    name: importedBlueprintText(document.name, "Plan name", 80),
    description: importedBlueprintText(document.description, "Description", 300),
    customer_id: importedBlueprintText(ownership.customer_id, "Customer ID", 160),
    operator: importedBlueprintText(ownership.operator, "Operator", 160),
    approval_contact: importedBlueprintText(ownership.approval_contact, "Approval contact", 160),
    cost_center: importedBlueprintText(ownership.cost_center, "Cost center", 160),
    cluster_preset: preset,
    optional_addons: [...addons],
  };
  if (!/^[A-Za-z0-9][A-Za-z0-9 ._-]{0,79}$/.test(draft.name)) {
    throw new Error("Plan name may use letters, numbers, spaces, dots, underscores, and hyphens.");
  }
  return draft;
}

function downloadBlueprint(draft) {
  const payload = JSON.stringify(blueprintPortableDocument(draft), null, 2) + "\n";
  const blob = new Blob([payload], {type: "application/json"});
  const url = URL.createObjectURL(blob);
  const link = document.createElement("a");
  link.href = url;
  link.download = blueprintFileName(draft.name);
  link.hidden = true;
  document.body.appendChild(link);
  link.click();
  link.remove();
  URL.revokeObjectURL(url);
}

function renderBlueprintBuilder(profiles) {
  const safeProfiles = Array.isArray(profiles) ? profiles : [];
  if (!safeProfiles.length) {
    elements.blueprintBuilder.innerHTML = "<p class=\"muted\">Platform plan profiles are unavailable until the dashboard receives its local catalog.</p>";
    return;
  }
  let profile = blueprintProfile(safeProfiles);
  if (!state.blueprintDraft || !profile || state.blueprintDraft.profile !== profile.id) {
    profile = safeProfiles[0];
    state.blueprintDraft = newBlueprintDraft(profile);
  }
  const draft = state.blueprintDraft;
  const field = (id, label, value, hint = "") => `
    <label class="blueprint-field" for="blueprint-${id}"><span>${escapeHtml(label)}</span>
      <input id="blueprint-${id}" data-blueprint-field="${id}" maxlength="${id === "description" ? "300" : id === "name" ? "80" : "160"}" value="${escapeHtml(value)}" required>
      ${hint ? `<small>${escapeHtml(hint)}</small>` : ""}
    </label>`;
  elements.blueprintBuilder.innerHTML = `
    <form id="blueprint-form" class="blueprint-form">
      <section><h3>1. Choose a foundation</h3><p class="muted">Select one starting point. Changing it resets only the optional capabilities to that foundation’s recommendations.</p>
        <fieldset class="blueprint-select-group"><legend>Foundation <span>(choose one)</span></legend><div class="blueprint-profile-grid">
          ${safeProfiles.map((item) => `<button class="blueprint-profile ${item.id === profile.id ? "active" : ""}" type="button" data-blueprint-profile="${escapeHtml(item.id)}" aria-pressed="${item.id === profile.id}"><span><strong>${escapeHtml(item.title)}</strong><small>${escapeHtml(item.description)}</small></span></button>`).join("")}
        </div></fieldset>
      </section>
      <section><h3>2. Name the plan</h3><div class="blueprint-fields">
        ${field("name", "Plan name", draft.name, "Saved only under ~/.aap-demo/environments/")}
        ${field("description", "What is this for?", draft.description)}
      </div></section>
      <section><h3>3. Choose the local cluster</h3><fieldset class="blueprint-select-group"><legend>Cluster type <span>(choose one)</span></legend><div class="blueprint-choice-row">
        <button class="blueprint-choice ${draft.cluster_preset === "openshift" ? "active" : ""}" type="button" data-blueprint-preset="openshift" aria-pressed="${draft.cluster_preset === "openshift"}">Single-node OpenShift</button>
        <button class="blueprint-choice ${draft.cluster_preset === "microshift" ? "active" : ""}" type="button" data-blueprint-preset="microshift" aria-pressed="${draft.cluster_preset === "microshift"}">MicroShift</button>
      </div></fieldset><p class="muted">CLI equivalent after review: <code>${escapeHtml(blueprintCommand(profile, draft.cluster_preset))}</code>. Saving this plan does not run that command.</p></section>
      <section><h3>4. Add optional capabilities</h3><p class="muted">Choose any that belong in this plan. Leave a box clear when it is not part of the review.</p>
        <fieldset class="blueprint-select-group"><legend>Optional capabilities <span>(choose any)</span></legend><div class="blueprint-options">
          ${profile.optional_addons.map((addon) => `<label class="blueprint-option"><input type="checkbox" data-blueprint-addon="${escapeHtml(addon)}" value="${escapeHtml(addon)}" ${draft.optional_addons.includes(addon) ? "checked" : ""}><span>${escapeHtml(addon.replace(/-/g, " "))}</span></label>`).join("")}
        </div></fieldset>
      </section>
      <section><h3>5. Assign accountability</h3><p class="muted">These labels are required for review. They are not credentials and will be redacted after saving.</p><div class="blueprint-fields">
        ${field("customer_id", "Customer ID", draft.customer_id)}
        ${field("operator", "Operator", draft.operator)}
        ${field("approval_contact", "Approval contact", draft.approval_contact)}
        ${field("cost_center", "Cost center", draft.cost_center)}
      </div></section>
      <section><h3>6. Review, export, or save</h3><p class="muted">The portable download contains the plan details shown in this form, but never credential references. Your browser normally saves it to Downloads; choose another location in your browser if needed. Saving creates a mode-600 local plan only; it does not validate credentials or deploy anything.</p><pre id="blueprint-preview" class="blueprint-preview"></pre><div class="blueprint-actions"><button class="button secondary" type="button" data-blueprint-export>Download blueprint</button><label class="button secondary blueprint-import-button">Import blueprint<input type="file" accept="application/json,.json" data-blueprint-import></label><button class="button secondary" type="button" data-blueprint-reset>Start over</button><button class="button primary" type="submit">Save local platform plan</button></div><p id="blueprint-import-status" class="muted" role="status">${escapeHtml(state.blueprintBuilderMessage || "Import loads a plan into this form for review; it never saves or deploys automatically.")}</p></section>
    </form>`;
  renderBlueprintPreview(profile);
  elements.blueprintBuilder.querySelectorAll("[data-blueprint-profile]").forEach((button) => button.addEventListener("click", () => {
    const next = safeProfiles.find((item) => item.id === button.dataset.blueprintProfile);
    if (!next) return;
    state.blueprintDraft = newBlueprintDraft(next);
    state.blueprintBuilderMessage = `Selected ${next.title}; optional capabilities were reset to its recommended choices.`;
    renderBlueprintBuilder(safeProfiles);
  }));
  elements.blueprintBuilder.querySelectorAll("[data-blueprint-field]").forEach((input) => input.addEventListener("input", () => {
    state.blueprintDraft[input.dataset.blueprintField] = input.value;
    renderBlueprintPreview(profile);
  }));
  elements.blueprintBuilder.querySelectorAll("[data-blueprint-preset]").forEach((button) => button.addEventListener("click", () => {
    state.blueprintDraft.cluster_preset = button.dataset.blueprintPreset;
    renderBlueprintPreview(profile);
  }));
  elements.blueprintBuilder.querySelectorAll("[data-blueprint-addon]").forEach((input) => input.addEventListener("change", () => {
    const addon = input.dataset.blueprintAddon;
    state.blueprintDraft.optional_addons = input.checked
      ? [...new Set([...state.blueprintDraft.optional_addons, addon])]
      : state.blueprintDraft.optional_addons.filter((item) => item !== addon);
    renderBlueprintPreview(profile);
  }));
  elements.blueprintBuilder.querySelector("button[data-blueprint-export]").addEventListener("click", () => downloadBlueprint(state.blueprintDraft));
  elements.blueprintBuilder.querySelector("button[data-blueprint-reset]").addEventListener("click", () => {
    state.blueprintDraft = newBlueprintDraft(profile);
    state.blueprintBuilderMessage = "Started a fresh plan with this foundation’s recommended choices.";
    renderBlueprintBuilder(safeProfiles);
  });
  elements.blueprintBuilder.querySelector("input[data-blueprint-import]").addEventListener("change", async (event) => {
    const file = event.target.files?.[0];
    if (!file) return;
    if (file.size > 128 * 1024) {
      showAlert("The blueprint file must be smaller than 128 KiB.");
      event.target.value = "";
      return;
    }
    try {
      state.blueprintDraft = importedBlueprintDraft(await file.text(), safeProfiles);
      state.blueprintBuilderMessage = `Imported '${state.blueprintDraft.name}' for review. It has not been saved or deployed.`;
      renderBlueprintBuilder(safeProfiles);
    } catch (error) {
      showAlert(error.message);
      event.target.value = "";
    }
  });
  elements.blueprintBuilder.querySelector("#blueprint-form").addEventListener("submit", async (event) => {
    event.preventDefault();
    try {
      const saved = await api("/api/environment-blueprints", {method: "POST", body: JSON.stringify(state.blueprintDraft)});
      showAlert(`Saved local plan '${saved.name}'. Review it with the named approver before running any separate lifecycle command.`);
      await refresh();
      selectView("overview");
    } catch (error) {
      showAlert(error.message);
    }
  });
}

function renderDeferredWork(workflow) {
  const deferred = Array.isArray(workflow?.deferred_work) ? workflow.deferred_work : [];
  elements.deferredWorkPanel.classList.toggle("hidden", !deferred.length);
  if (!deferred.length) {
    elements.deferredWorkList.innerHTML = "";
    return;
  }
  elements.deferredWorkList.innerHTML = deferred.map((work) => {
    const title = typeof work.title === "string" ? work.title : "Deferred work";
    const phase = typeof work.phase === "string" ? work.phase : "unknown";
    const remediation = typeof work.remediation === "string" ? work.remediation : "Review the local workflow journal before retrying.";
    const actionLabel = typeof work.action_label === "string" ? work.action_label : "Retry";
    const addon = typeof work.addon === "string" ? work.addon : "";
    const action = typeof work.action === "string" ? work.action : "";
    const confirmation = work.requires_confirmation === true
      ? '<p class="deferred-work-consent">This retry requires a separate confirmation before it starts.</p>'
      : "";
    return `<article class="deferred-work-item"><div><h3>${escapeHtml(title)}</h3><p><strong>Phase:</strong> ${escapeHtml(phase)}</p><p>${escapeHtml(remediation)}</p>${confirmation}</div><button class="button secondary" type="button" data-deferred-addon="${escapeHtml(addon)}" data-deferred-action="${escapeHtml(action)}">${escapeHtml(actionLabel)}</button></article>`;
  }).join("");
  elements.deferredWorkList.querySelectorAll("button[data-deferred-addon]").forEach((button) => {
    button.addEventListener("click", () => toggleAddon(button.dataset.deferredAddon, button.dataset.deferredAction));
  });
}

function renderWorkflow(workflow) {
  if (!workflow) {
    elements.workflowPanel.classList.remove("hidden", "warning");
    elements.workflowStatus.className = "pill disabled";
    elements.workflowStatus.textContent = "None";
    elements.workflowGrid.innerHTML = "";
    elements.workflowMessage.textContent =
      "No local aap-demo workflow journal has been recorded yet. Workflow progress appears here after a tracked create or recovery operation starts.";
    elements.workflowLogs.classList.add("hidden");
    renderDeferredWork(null);
    return;
  }
  const interrupted = workflow.stale === true;
  const recovered = workflow.status === "recovered";
  const tone = workflow.status === "failed" || interrupted ? "degraded" : workflow.status === "running" ? "running" : "enabled";
  const current = workflow.current_phase?.name || (recovered ? `Recovered: ${workflow.recovered_phase || "targeted phase"}` : workflow.status === "succeeded" ? "Complete" : "No active phase");
  const nextPhases = Array.isArray(workflow.next_phases) ? workflow.next_phases : [];
  const phaseLabel = (phase) => String(phase)
    .split("-")
    .map((word) => word ? `${word[0].toUpperCase()}${word.slice(1)}` : word)
    .join(" ");
  const milestones = nextPhases.filter((phase) => ["satellite", "satellite-demo", "lightwell"].includes(phase));
  const failedPhase = typeof workflow.failed_phase === "string" ? workflow.failed_phase : null;
  const failureRecordedAt = typeof workflow.finished === "string" ? workflow.finished : null;
  const deferredWork = Array.isArray(workflow.deferred_work) ? workflow.deferred_work : [];
  const recoveredDeferred = Array.isArray(workflow.recovered_deferred_phases)
    ? workflow.recovered_deferred_phases : [];
  elements.workflowPanel.classList.toggle("warning", workflow.status === "failed");
  elements.workflowStatus.className = `pill ${tone}`;
  elements.workflowStatus.textContent = interrupted ? "interrupted" : workflow.status === "failed" ? "failure recorded" : workflow.status;
  elements.workflowLogs.classList.toggle("hidden", workflow.status !== "failed" && !interrupted);
  elements.workflowGrid.innerHTML = [
    summaryCard("Workflow", workflow.workflow),
    summaryCard("Current phase", current, workflow.status === "failed" ? "critical" : ""),
    summaryCard("Completed phases", `${workflow.completed_phases}/${workflow.planned_total || workflow.total_phases}`),
    ...(workflow.status === "failed" && failedPhase ? [summaryCard("Failed phase", phaseLabel(failedPhase), "critical")] : []),
    ...(workflow.status === "failed" && failureRecordedAt ? [summaryCard("Failure recorded", failureRecordedAt, "critical")] : []),
    ...(deferredWork.length ? [summaryCard("Deferred work", `${deferredWork.length} targeted ${deferredWork.length === 1 ? "retry" : "retries"} available`, "warning")] : []),
    ...(recoveredDeferred.length ? [summaryCard("Recovered work", `${recoveredDeferred.length} targeted ${recoveredDeferred.length === 1 ? "retry" : "retries"} completed`)] : []),
    ...(nextPhases.length ? [summaryCard("Next planned phase", phaseLabel(nextPhases[0]))] : []),
    ...(milestones.length ? [summaryCard("Upcoming milestones", milestones.map(phaseLabel).join(" → "))] : []),
  ].join("");
  elements.workflowMessage.textContent = interrupted
    ? "The journal owner process is no longer running. No process was stopped or resumed; inspect the retained state, then explicitly rerun the approved profile."
    : workflow.status === "running"
    ? `This is a local progress observation. ${nextPhases.length ? `Planned remaining phases: ${nextPhases.map(phaseLabel).join(" → ")}. ` : ""}It does not start, cancel, or alter the workflow.`
    : workflow.status === "failed"
    ? `The latest recorded workflow failed${failedPhase ? ` in ${phaseLabel(failedPhase)}` : ""}${failureRecordedAt ? ` at ${failureRecordedAt}` : ""}. Open failure diagnostics for troubleshooting and report-ready evidence before explicitly retrying a targeted phase.`
    : recovered
    ? "A targeted retry repaired the failed phase. The original workflow remains an audit record; remaining planned phases were not started automatically."
    : deferredWork.length
    ? `The workflow completed with ${deferredWork.length} optional deferred ${deferredWork.length === 1 ? "phase" : "phases"}. Review the Deferred work panel before an explicit targeted retry.`
    : recoveredDeferred.length
    ? `A targeted retry completed ${recoveredDeferred.length} previously deferred ${recoveredDeferred.length === 1 ? "phase" : "phases"}. The original workflow remains an audit record.`
    : "The latest local workflow completed. This status does not independently prove every external integration is currently healthy.";
  renderDeferredWork(workflow);
}

function renderCategories(addons) {
  const categories = ["All", ...new Set(addons.map((addon) => addon.category))];
  elements.categoryFilter.innerHTML = categories
    .map(
      (category) =>
        `<button class="filter-button ${category === state.activeCategory ? "active" : ""}" ` +
        `type="button" data-category="${escapeHtml(category)}">${escapeHtml(category)}</button>`,
    )
    .join("");
  elements.categoryFilter.querySelectorAll("button").forEach((button) => {
    button.addEventListener("click", () => {
      state.activeCategory = button.dataset.category;
      renderCategories(addons);
      renderAddons(addons);
    });
  });
}

function selectView(view) {
  if (!dashboardViews.includes(view) || !state.visibleViews.has(view)) {
    return;
  }
  state.activeView = view;
  document.querySelectorAll("[data-view-panel]").forEach((panel) => {
    panel.hidden = panel.dataset.viewPanel !== view;
  });
  elements.viewMenu.querySelectorAll("button[data-view]").forEach((button) => {
    const active = button.dataset.view === view;
    button.classList.toggle("active", active);
    button.setAttribute("aria-pressed", String(active));
  });
  elements.viewMenuSelect.value = view;
  if (view === "mail") refreshLogs();
}

const workbooks = [
  {
    id: "getting-started", title: "2. Start here: verify the learning lab",
    synopsis: "Confirm the local platform is ready before using a demo. This separates installed configuration from live integration evidence.",
    diagram: "Learner → Dashboard → Demo readiness\nDashboard → redacted local status and integration evidence\nLearner → native AAP controls → approved inventory and template\nAAP → scoped target → job evidence and local notification",
    caveats: ["Readiness is local and non-destructive; it does not prove external credentials or a complete scenario.", "Never paste a password, token, pull secret, or private key into a workbook or job extra vars."],
    steps: ["Open Overview and confirm the cluster is running and the latest workflow has no failed phase.", "Open Demo readiness to see configured add-ons and missing dependencies.", "Use Check integrations from a demo or run aap-demo check-integrations for authenticated, read-only evidence.", "Open Services and Fleet; confirm the AAP route and required Fleet nodes are running.", "Only then open AAP and launch the selected template with the operator-approved inventory and credential."],
    lookFor: ["AAP Controller, Private Automation Hub, and Fleet-ping show PASS in integration evidence.", "The dashboard displays no secret values; credentials stay in the encrypted Vault."],
  },
  {
    id: "product-demos", title: "3. Product Demos and Automation Orchestrator catalog",
    synopsis: "Product Demos imports repeatable AAP templates and supporting records. The Automation Orchestrator catalog adds visual workflow demos that launch those reviewed AAP templates.",
    diagram: "Learner → AAP Controller template → APD project / inventory / execution environment\nAPD → Fleet or Linux target\nAPD ⇢ operator-supplied Windows, network, cloud, or OpenShift target\nAutomation Orchestrator ⇢ reviewed visual workflow → AAP template",
    caveats: ["Installation does not run domain templates or AO workflows for you.", "Cloud, Windows, OpenShift, Lightspeed, ServiceNow, Mattermost, and AWS examples can require external resources, approvals, or specialized infrastructure. Review template survey inputs and credential requirements first."],
    steps: ["Open Demos and select the Product Demos entry; confirm it is configured.", "Open AAP from Services and Fleet, then select Templates.", "For visual orchestration, open Automation Orchestrator and inspect the matching workflow before launch.", "Choose an APD or AAP Orchestrator Demos template appropriate for your lab.", "Read the template description, inventory, credential, execution environment, and survey before Launch.", "Launch one domain at a time and watch its Job output and AO event stream to learn the execution flow.", "Record changes and outcomes in your own lab notes before trying another domain."],
    lookFor: ["Successful AAP job status, expected APD organization/project records, and matching AO workflow nodes.", "A scheduled execution pod; capacity problems and missing external credentials should be reported before job launch."],
  },
  {
    id: "lightwell", title: "4. Lightwell CI/CD and approval flow",
    synopsis: "A safe simulation of a pull-request, CI, remediation, and approval workflow across Gitea, AAP, and Automation Orchestrator.",
    diagram: "Operator → owned Gitea repository → scoped CI runner → AAP template\nAAP → dedicated Fleet application host\nOpenFlake change simulation → Automation Orchestrator → human approval\nApproved → controlled promotion | Rejected → review or stop",
    caveats: ["This is a simulation, not a real Lightwell backport service.", "A dedicated Fleet application host, owned Gitea repository/runner, and OpenFlake configuration are required."],
    steps: ["Open Demos and select Lightwell CI/CD; use its read-only integration check first.", "Open Gitea and inspect the owned repository, branch, and CI pipeline configuration.", "In AAP, launch the simulation template deliberately; review the generated job output and PR link.", "Review the change in Gitea. Do not merge an unexpected or unreviewed PR.", "Open Automation Orchestrator to inspect the approval and promotion workflow.", "Approve only after validating scope, target host, and expected rollback path."],
    lookFor: ["Verified TLS endpoints and a repository-scoped, unprivileged runner.", "A human approval boundary before a production-like promotion."],
  },
  {
    id: "enterprise-delivery", title: "4a. Enterprise solution-delivery reference",
    synopsis: "Discuss a governed solution-bundle model in an owned disposable lab: assemble, approve, demonstrate, observe, and improve.",
    diagram: "Reference blueprint → named learning approval\nOwned Gitea + Private Automation Hub → AAP template / execution environment\nSatellite ↔ AAP → owned disposable lab target\nAutomation Orchestrator → approval and workflow evidence\nLab + AAP + Satellite → Grafana and Local Capture Mailbox → learning review",
    caveats: ["This is a non-production reference model, not a customer deployment, remote installer, or replacement for customer change management.", "Do not connect it to a production customer inventory, entitlement, network, identity system, credential, or scheduling system."],
    steps: ["Open Platform Plans and create or import a reviewable blueprint for one owned disposable solution bundle.", "Record the lab scope, owner, supported target, exercise window, rollback owner, and acceptance evidence; never add secrets to the blueprint.", "Keep the template, playbook, collection version, and execution environment in the owned Gitea and Private Automation Hub supply path.", "In Satellite and AAP, select only an authorized lab lifecycle environment, inventory, and least-privilege lab credential.", "Use the native AAP survey for non-secret options and Automation Orchestrator for a named learning approval before the changing lab job.", "Review redacted AAP results, Satellite state, Grafana evidence, and Local Capture Mailbox notifications before closing the exercise."],
    lookFor: ["A traceable link from blueprint to source version, AAP template, approval, job result, and learning evidence.", "No secrets in plans, surveys, logs, dashboard cards, or notifications; Vault-backed credentials remain local."],
  },
  {
    id: "community-practice-scenarios", title: "4b. Community of Practice scenarios",
    synopsis: "Choose a consulting, education, partner-service prototype, or outreach learning pattern without crossing into production deployment.",
    diagram: "Participant → Red Hat OpenDemo workbook → owned disposable learning lab\nConsulting: consultant-led sandbox demonstration\nEducation: separate student or team labs → peer learning\nPartner model: time-boxed lab exercise → reset or remove\nOutreach: guided practice → discuss authorized training and certification paths\nProduction customer environments ⇢ explicitly out of scope",
    caveats: ["Red Hat OpenDemo is an idea, prototype, and proof of concept. It must never deploy, operate, schedule, or remotely install a production environment.", "The project does not grant licenses, subscriptions, entitlements, vouchers, certifications, customer access, or a managed-service authorization."],
    steps: ["Choose the audience and use only an owned or explicitly approved disposable learning lab.", "For consulting, demonstrate a known scenario and leave redacted learning evidence; discuss production design separately.", "For education, give each student or team a separate lab and keep Vault files, tokens, and private keys private.", "For a partner-service prototype, manually time-box an instructor-led lab exercise, then stop, reset, or remove the lab at the end.", "For outreach, use the workbooks to explore Red Hat concepts and refer learners to current authorized Red Hat programs for any licensing, training, or certification opportunity."],
    lookFor: ["A named lab owner, disposable target, learning objective, and reset plan.", "No production inventory, remote installer, schedule, customer credential, or promise of licensing/certification access."],
  },
  {
    id: "event-driven", title: "5. Event-Driven Ansible and AI-assisted remediation",
    synopsis: "Learn the pattern: observe an event, enrich it, request approval, automate a bounded remediation, and report the result.",
    diagram: "Operator-supplied event source ⇢ EDA rulebook activation → rulebook match\nRulebook match → approved AAP job template → explicit non-production target\nLocal model / MCP ⇢ advisory only → reviewed source control\nAAP → event, job, approval, and result audit trail",
    caveats: ["The guarded EDA demo does not create Kafka, cloud resources, credentials, event sources, or rulebook activations.", "AI output is advisory. Keep approval gates and validate generated playbooks before execution."],
    steps: ["Select the guarded EDA demo in Demos and read its prerequisite notice.", "Prepare an approved external event source outside the dashboard.", "In AAP/EDA, inspect the rulebook, decision environment, and target inventory.", "Send a harmless test event and observe the activation event log.", "Review the proposed action and its playbook in source control before approval.", "Run remediation only against an explicitly approved non-production target, then verify and report the outcome."],
    lookFor: ["Events matched by a rulebook and an audit trail linking event, approval, job, and result.", "No automatic privileged or external action without an operator decision."],
  },
  {
    id: "satellite", title: "6. Satellite lifecycle and content demo",
    synopsis: "Use Satellite for managed-host content, inventory, reporting, and controlled remediation after its separate lab prerequisites are ready.",
    diagram: "Red Hat CDN ⇢ entitled content → Satellite\nSatellite → content, lifecycle data, and registered managed hosts\nAAP Controller ↔ credentialed inventory and templates ↔ Satellite\nAAP → approved job → selected managed host",
    caveats: ["Satellite is opt-in and disabled until its server, subscription content, credentials, and network are prepared.", "A configured demo does not prove current content sync, reporting, or remote execution."],
    steps: ["Enable the Satellite scenario only after the Satellite server is healthy and its credentials are in the encrypted Vault.", "Run the dashboard read-only check and inspect the Satellite Inventory source in AAP.", "Open Satellite and verify content/sync state before registering hosts.", "Open Hosts → Compliance → SCAP Content and confirm the default SCAP Security Guide content is present; do not assign a policy until its profile matches the target RHEL version.", "In AAP, review the Satellite inventory, credential, and project before launching a demo template.", "Use a disposable managed host for the first remediation run.", "Review job output and Satellite reporting before expanding scope."],
    lookFor: ["Successful inventory-source synchronization and managed host check-in.", "OpenSCAP proxy and default SCAP content are present, but no compliance policy is auto-assigned.", "Certificate validation stays enabled; no insecure TLS bypass."],
  },
  {
    id: "rhel-leapp", title: "7. RHEL Leapp: evidence and approval before upgrade",
    synopsis: "Offer governed RHEL upgrades as a small AAP service catalog: Ops and application teams can assess, request, and track a campaign, while AAP RBAC and AO keep host access, approvals, and reboots controlled.",
    diagram: "Requester → AAP assessment and evidence → protected Leapp report\nAAP → remediation review → Automation Orchestrator human approval\nApproved → one host / one consecutive upgrade hop → post-upgrade validation\nFailed evidence or application check → stop and review",
    caveats: ["Leapp supports one consecutive major-version hop; a request for the newest release requires separately approved hops with fresh reports.", "Never auto-answer the Leapp answerfile or bypass entitlement, content signatures, TLS, Satellite lifecycle policy, recovery review, or change approval.", "Snapshots and validation reduce recovery time and risk; they cannot guarantee zero application impact, and bare metal needs a tested recovery procedure."],
    steps: ["Open Patch Labs and select RHEL major upgrade (Leapp); create and validate the reference-only rhel-leapp plan, including recovery, application-validation, and compliance evidence references.", "Prepare the guarded asset pack with RHEL_LEAPP_UPGRADE_PREPARE=true aap-demo enable rhel-leapp-upgrade.", "Import the asset pack into an owned AAP project and attach only a reviewed RHEL inventory and Vault-backed least-privilege credential. Give requesters read-only assessment access; keep the rebooting template and credentials with platform operators.", "Run RHEL | Leapp Estate Report and RHEL | Leapp Assess to categorize readiness without copying full host reports into AO or an LLM.", "Run the separately approved RHEL | Leapp Pre-upgrade job with the exact target minor release. Review the Leapp report and answerfile, resolve every inhibitor, and rerun it.", "Use only a source-controlled remediation adapter for standard entitlement, monitoring, middleware, or agent changes. Never accept an arbitrary command or role through a survey, AO, or MCP prompt.", "In Automation Orchestrator, obtain a fresh human approval for this single host, exact target, recovery/rollback evidence, application plan, compliance baseline, and reboot.", "Run RHEL | Leapp Upgrade serially, then RHEL | Leapp Post-upgrade and RHEL | Leapp Compliance Validate. Stop for review on a failed application service or compliance finding before planning another hop."],
    lookFor: ["Redacted AAP artifacts show RHEL major, report/inhibitor state, expected-service result, and compliance outcome; full reports remain protected in AAP or on the host.", "An MCP/LLM identity can inspect and prepare campaigns only through a restricted AAP role. A named human approval boundary remains before the rebooting job."],
  },
  {
    id: "windows-operations", title: "8. Windows operations: evidence before change",
    synopsis: "Prepare clean-room Windows health, patching, and limited service-recovery playbooks without importing or launching them.",
    diagram: "Operator → owned AAP project → least-privilege WinRM or PSRP TLS credential\nRead-only health check → change request and maintenance window review\nApproved scoped change → allow-listed service recovery or patch action\nAAP → redacted job evidence → operator review",
    caveats: ["Use a disposable target first and trusted PSRP or WinRM TLS.", "Patching and service recovery require an explicit approval variable and maintenance-window identifier."],
    steps: ["Enable Windows Operations Lab and review its local asset pack.", "Import it into an owned private AAP project and attach a least-privilege Vault-backed credential.", "Run the read-only health check.", "Review the change request, then supply the approval and maintenance-window variables only for a scoped changing job."],
    lookFor: ["No TLS bypass or Basic WinRM transport in the assets.", "Only W3SVC and WinRM are allow-listed for service recovery."],
  },
  {
    id: "windows-winpe", title: "9. Windows recovery: plan before provider action",
    synopsis: "Prepare a provider-neutral WinPE recovery preflight, rollback checklist, and post-recovery health check.",
    diagram: "Operator → local recovery preflight → change ID, exact target, and rollback record\nPreflight ⇢ no provider connection, media upload, VM power, or boot-order change\nIndependently approved provider action → post-recovery health check → evidence",
    caveats: ["The supplied preflight intentionally cannot generate/upload media or change a virtual machine.", "Provider implementation needs a separately reviewed change, exact target, trusted transport, and rollback test."],
    steps: ["Enable Windows WinPE Recovery Lab and read the runbook.", "Record the change ID, target, provider, and rollback reference.", "Run the local preflight, which does not contact a provider.", "After an independently approved recovery, run the post-recovery health check and attach evidence to the change."],
    lookFor: ["No provider credentials in project variables or source control.", "No virtual-media, power, or boot-order action in the packaged assets."],
  },
  {
    id: "infrastructure", title: "10. Infrastructure template: deliberate external provisioning",
    synopsis: "The Infrastructure demo imports an upstream setup template, leaving cloud, broker, and managed-host decisions under operator control.",
    diagram: "Learner → imported AAP Infrastructure template\nAAP ⇢ explicit launch and scoped credential → cloud or virtualization provider\nProvider ⇢ approved network → managed hosts\nAAP → reviewed automation → tagged resources and cleanup decision",
    caveats: ["It never launches automatically.", "Cloud spend, network reachability, quotas, and credentials are external prerequisites."],
    steps: ["Select Infrastructure Demo in Demos and confirm its status.", "Open AAP Templates and locate the imported Infrastructure setup template.", "Read every survey field and credential attachment before Launch.", "Use a sandbox account, explicit tags, budget limits, and a scoped network.", "Launch once, observe the job output, and validate created resources through the provider console.", "Destroy or retain resources only through the approved lifecycle workflow."],
    lookFor: ["Clear ownership tags and an auditable resource inventory.", "No unbounded cloud credentials or unmanaged public exposure."],
  },
  {
    id: "pqc-readiness", title: "11. PQC readiness: inventory before cryptographic change",
    synopsis: "Use the PQC readiness asset pack to collect a compact, read-only cryptographic posture snapshot, then keep review and protocol-specific remediation under named human control.",
    diagram: "AAP → scoped canary or Satellite-managed inventory → read-only PQC discovery\nDiscovery → compact protected evidence → remediation review record\nAutomation Orchestrator → named human approval\nApproved protocol-specific implementation remains separately reviewed",
    caveats: ["A package version, policy name, or successful TLS connection does not prove PQC readiness, CNSA 2.0/FIPS compliance, or application interoperability.", "Do not allow an AI identity, AO workflow, or survey to choose arbitrary cryptographic settings, certificates, commands, or hosts."],
    steps: ["Enable PQC Readiness from Add-ons; this validates local assets only and does not contact a host.", "Import the playbooks into an owned AAP project and attach a reviewed RHEL 8/9/10 canary or Satellite-managed inventory with a least-privilege Vault-backed credential.", "Run PQC | Discovery and review its compact artifact; retain detailed certificate, SSH, firmware, and application evidence in protected systems of record.", "If periodic evidence is approved, schedule PQC | Monitor with the same scoped inventory. Treat a failed collection as unknown, not as a trigger for remediation.", "Use PQC | Remediation Review to record the change, exact protocol, canary compatibility, and rollback evidence. It deliberately makes no host change.", "Use Automation Orchestrator for a named human approval before a separately reviewed protocol-specific implementation. Lightspeed may explain the compact evidence but must remain advisory-only."],
    lookFor: ["A compact read-only artifact that distinguishes collected facts from a PQC/compliance decision.", "An explicit canary, rollback, and human-approval boundary before any cryptographic configuration change."],
  },
];

// Keep the learning guidance beside the dashboard rather than implying that an
// addon's configured state is proof that an external scenario can run. These
// cards turn the ordered instructions into an explicit prepare, verify, and
// stop loop without exposing secrets or starting work.
const workbookGuidance = {
  "getting-started": {
    goal: "Establish a trustworthy starting point before opening or launching a demo.",
    time: "About 10 minutes",
    scope: "Read-only checks; opening a native service is the first action outside this workbook.",
    ready: "The local cluster is running, and you can sign in to AAP with an operator-approved account.",
    checkpoints: ["The latest dashboard workflow has no failed phase.", "Demo readiness identifies the add-ons required for the scenario you chose.", "Integration evidence distinguishes passed, failed, disabled, and not-tested checks."],
    blocked: "If the cluster is stopped, start it and refresh the dashboard. If a required add-on is not configured or needs attention, resolve that readiness item before launching a template.",
    stop: "Stop here when evidence is incomplete; no job needs to be launched to investigate readiness.",
    next: {view: "demos", label: "Choose a demo"},
  },
  "product-demos": {
    goal: "Choose one bounded domain template and learn its inputs before a deliberate launch.",
    time: "About 20–30 minutes for one template",
    scope: "Template review is read-only; a job begins only from native AAP controls.",
    ready: "Product Demos is configured, AAP is reachable, and an operator has selected a disposable or approved target inventory.",
    checkpoints: ["The selected template has a known inventory, credential, execution environment, and survey input set.", "The job output identifies the selected target and reports a terminal status.", "You can explain which AO workflow node corresponds to the AAP template, when AO is in use."],
    blocked: "If a credential, execution environment, or external target is missing, do not substitute a broader credential. Return to Demo readiness and have the scenario owner prepare the missing dependency.",
    stop: "After the first domain, record its outcome and return to a known-good state before trying another domain.",
    next: {view: "readiness", label: "Check demo readiness"},
  },
  lightwell: {
    goal: "Follow one owned pull request through CI, review, and a human promotion decision.",
    time: "About 30 minutes after the lab is prepared",
    scope: "The simulation may create a demo pull request only after a deliberate AAP launch; it never authorizes a merge.",
    ready: "The owned Gitea repository and scoped runner are available, OpenFlake is configured, and a dedicated Fleet application host is healthy.",
    checkpoints: ["The PR belongs to the expected owned repository and branch.", "CI records its result without using a privileged runner.", "The AO workflow presents a named human approval boundary before promotion."],
    blocked: "If the repository, runner, or application host differs from the expected owned lab resource, stop. Use the read-only integration check and correct the prepared service rather than reviewing an unexpected PR.",
    stop: "Reject or leave an unreviewed PR open; do not merge it to continue the exercise.",
    next: {view: "demos", label: "Open demo controls"},
  },
  "enterprise-delivery": {
    goal: "Discuss and demonstrate one solution bundle in a repeatable, evidence-led disposable lab.",
    time: "Plan time varies; use an agreed learning window for the changing lab job",
    scope: "Blueprint and evidence review are local; a changing lab job and learning approval remain deliberate native AAP and AO actions.",
    ready: "The bundle has a lab owner, supported disposable target, authorized lab content, scoped inventory, least-privilege Vault-backed lab credential, and a reset owner.",
    checkpoints: ["The blueprint identifies a source version, lab boundary, learning approval, reset path, and acceptance evidence.", "The AAP template uses only the selected lab inventory and credential.", "Grafana, Satellite where applicable, and the Local Capture Mailbox contain redacted learning evidence."],
    blocked: "If ownership, reset, content authorization, or approval is unclear, stop. Do not broaden a credential, substitute a target, create customer resources, or connect to production to continue the exercise.",
    stop: "Stop after any failed acceptance check and triage with redacted evidence; create a new reviewed lab plan before retrying a changing action.",
    next: {view: "platform-plans", label: "Open Platform Plans"},
  },
  "community-practice-scenarios": {
    goal: "Select the right Community of Practice learning pattern while keeping every activity in a disposable lab.",
    time: "A short orientation, then a time-boxed exercise appropriate to the audience",
    scope: "Guidance only; the dashboard does not offer remote deployment, production scheduling, tenancy, licensing, or certification actions.",
    ready: "A named lab owner has approved a disposable environment, learning objective, exercise window, and reset or removal plan.",
    checkpoints: ["The selected scenario uses only owned or explicitly approved lab resources.", "Shared learning uses redacted evidence and never shares a Vault, token, private key, or production credential.", "The exercise ends with a reset, removal, or documented handoff to the proper authorized program."],
    blocked: "If the request needs production access, a customer remote install, scheduling, a commercial commitment, or a license/certification promise, stop and use the responsible customer, Red Hat, or partner process instead.",
    stop: "Stop at the boundary between hands-on learning and a real customer or production change. The prototype must not cross it.",
    next: {view: "platform-plans", label: "Open Platform Plans"},
  },
  "event-driven": {
    goal: "Trace one harmless, approved event to a defined non-production action and its audit trail.",
    time: "About 30 minutes after the event source is prepared",
    scope: "External event infrastructure and activation creation remain outside this dashboard.",
    ready: "An operator has prepared an approved event source, rulebook, decision environment, and explicitly non-production target.",
    checkpoints: ["A harmless test event appears in the activation log.", "The rulebook match, approval, AAP job, and result can be correlated in the audit trail.", "The proposed playbook has been reviewed in source control before approval."],
    blocked: "If no event arrives or the activation is unavailable, verify the external event source and rulebook prerequisites. Do not create credentials, brokers, or an activation solely to bypass this checkpoint.",
    stop: "Stop after the observation exercise if the target or approval boundary is unclear; do not run remediation.",
    next: {view: "demos", label: "Open guarded EDA demo"},
  },
  satellite: {
    goal: "Confirm Satellite lifecycle evidence in order before using an AAP inventory or remediation template.",
    time: "About 30–45 minutes, excluding content synchronization",
    scope: "Checks are read-only until a native AAP launch against a disposable host.",
    ready: "Satellite is healthy, its credentials remain in the encrypted Vault, entitled content is synchronized, and a test host can check in.",
    checkpoints: ["Content and synchronization state are current before registration.", "The managed test host checks in and the AAP inventory source synchronizes.", "The selected SCAP profile matches the target RHEL version before any policy assignment."],
    blocked: "If content sync, host check-in, or inventory synchronization fails, correct that stage first. Opening Satellite or seeing a configured record is not success evidence.",
    stop: "Keep compliance policy assignment and remediation out of scope until the disposable-host evidence is complete.",
    next: {view: "demos", label: "Open Satellite demo controls"},
  },
  "rhel-leapp": {
    goal: "Build evidence for one supported, approval-gated RHEL major-version hop.",
    time: "Plan time varies; schedule a maintenance window for any changing job",
    scope: "Assessment is evidence gathering; the rebooting upgrade is a separately approved native AAP job.",
    ready: "The host is entitled on a supported consecutive upgrade path, recovery and application-validation evidence exist, and the exact target minor release is approved.",
    checkpoints: ["The protected Leapp report has no unresolved inhibitor before upgrade.", "A named human approves this host, target, recovery plan, compliance baseline, and reboot.", "Post-upgrade validation records service and compliance outcomes without exposing full host reports."],
    blocked: "Resolve every pre-upgrade inhibitor and answerfile change, then rerun assessment. Do not use a survey, AO, or MCP prompt to introduce arbitrary remediation commands.",
    stop: "Stop for review on a failed service or compliance result; plan a later hop only after fresh evidence and approval.",
    next: {view: "patch-labs", label: "Review the Leapp patch lab"},
  },
  "windows-operations": {
    goal: "Collect Windows health evidence before requesting a scoped patch or service-recovery change.",
    time: "About 20 minutes for health evidence",
    scope: "The packaged health check is read-only; change jobs need explicit approval and maintenance-window values.",
    ready: "The lab assets are in an owned private AAP project with a least-privilege Vault-backed credential and trusted PSRP or WinRM TLS.",
    checkpoints: ["The health check completes against a disposable target.", "The change request names its target and maintenance window.", "Only allow-listed W3SVC or WinRM recovery is in scope."],
    blocked: "If TLS or credential scope is not trusted, stop and correct it. Do not fall back to Basic WinRM, an insecure TLS bypass, or project variables for secrets.",
    stop: "Do not supply change variables until the reviewer approves the target and maintenance window.",
    next: {view: "patch-labs", label: "Review Windows patch planning"},
  },
  "windows-winpe": {
    goal: "Prepare and document a provider-neutral recovery decision without changing a VM.",
    time: "About 15–20 minutes",
    scope: "The supplied preflight is local and cannot create media, upload it, or change a VM.",
    ready: "A change ID, exact target, provider, trusted transport, and tested rollback reference are recorded.",
    checkpoints: ["The local preflight completes without contacting the provider.", "Recovery evidence names the approved target and rollback path.", "The post-recovery health check is attached to the change after an independently approved action."],
    blocked: "If a provider action is needed, pause this workbook and obtain a separately reviewed provider implementation; never place provider credentials in source control or project variables.",
    stop: "End after preflight when authorization or rollback evidence is absent.",
    next: {view: "readiness", label: "Check lab readiness"},
  },
  infrastructure: {
    goal: "Review one infrastructure template and bound any later provider action to a sandbox and cleanup plan.",
    time: "About 20 minutes before any provider launch",
    scope: "This workbook and template import create no cloud, broker, network, or managed-host resources.",
    ready: "A sandbox account, explicit ownership tags, budget limit, scoped network, reviewed credential, and cleanup owner are available.",
    checkpoints: ["Every survey field and credential attachment has an identified owner and expected value.", "Created resources are visible in the provider console with the agreed tags.", "The resource inventory and cleanup decision are recorded after the single launch."],
    blocked: "If quotas, tags, network scope, budget, or cleanup ownership are unknown, do not launch. Resolve those provider prerequisites with the resource owner.",
    stop: "Destroy or retain resources only through the approved lifecycle workflow; do not treat successful job output as cleanup evidence.",
    next: {view: "demos", label: "Open Infrastructure demo controls"},
  },
  "pqc-readiness": {
    goal: "Build a trustworthy cryptographic inventory without changing the host, then stop for a named review before any protocol-specific remediation.",
    time: "About 20–30 minutes for a canary discovery run",
    scope: "The supplied discovery and monitor are read-only. The remediation-review template records approval evidence only and never changes cryptography.",
    ready: "A reviewed RHEL 8/9/10 canary or Satellite-managed inventory, least-privilege Vault-backed credential, and owners for the services and client population are identified.",
    checkpoints: ["The discovery artifact records compact facts without copying private keys, certificate contents, host keys, or full configuration.", "A failed collection is recorded as unknown and is corrected before any decision.", "A later change names the exact protocol, canary result, rollback reference, and a human approver."],
    blocked: "If the inventory, credential scope, service owner, or client compatibility is unclear, stop. Do not broaden access, lower TLS/SSH trust, or apply a crypto policy merely to produce a result.",
    stop: "End after evidence collection until a protocol-specific implementation and change approval are independently reviewed.",
    next: {view: "addons", label: "Open PQC Readiness add-on"},
  },
};

const glossaryTerms = [
  {term: "Ansible Automation Platform (AAP)", synopsis: "Red Hat's automation platform.", definition: "A product family for automation control, content, and event-driven automation.", role: "It is the central automation experience used by these scenarios."},
  {term: "Automation Controller", synopsis: "AAP's job-control service.", definition: "The service that stores inventories, projects, credentials, templates, and job history.", role: "It launches approved automation and records job output."},
  {term: "Private Automation Hub (PAH)", synopsis: "Managed Ansible content service.", definition: "AAP content services for collections, execution environments, and repositories.", role: "It supplies curated automation content after configured remotes have synchronized."},
  {term: "Event-Driven Ansible (EDA)", synopsis: "Event-to-automation capability.", definition: "AAP component that evaluates rulebooks and can start defined actions on approved event matches.", role: "It supports guarded event scenarios; it does not create an event source or activation by itself."},
  {term: "Execution / decision environment", synopsis: "Reproducible automation runtime.", definition: "A container image holding the Ansible or event-decision dependencies needed by a job or rulebook.", role: "It makes runtime dependencies explicit; it does not bypass review or approvals."},
  {term: "Automation Orchestrator (AO)", synopsis: "Approval-aware orchestration layer.", definition: "A separately deployed service that can coordinate tools, workflows, and approval steps.", role: "It provides the workflow boundary for Lightwell and AI-advisory demonstrations when enabled."},
  {term: "Model Context Protocol (MCP)", synopsis: "Tool-integration protocol for AI clients.", definition: "A protocol through which compatible clients discover constrained tools and resources.", role: "The AAP MCP service can expose selected AAP capabilities to an authenticated client."},
  {term: "Ollama", synopsis: "Local model runtime.", definition: "A service that serves supported language models through a local API.", role: "It can provide the local model endpoint used by AO and the Lightspeed demo configuration."},
  {term: "Ansible Lightspeed", synopsis: "AI assistance for automation work.", definition: "Red Hat's AI-assisted experience for Ansible-related tasks.", role: "The optional local deployment uses its configured model endpoint and must be qualified separately."},
  {term: "Gitea", synopsis: "Self-hosted Git service.", definition: "A Git repository and collaboration web application.", role: "It holds owned demo repositories and reviewed playbook or pull-request changes."},
  {term: "AAP Fleet", synopsis: "aap-demo's local managed-host pool.", definition: "The project name for local RHEL QEMU virtual machines, not a separate Red Hat product named Fleet.", role: "It supplies disposable demonstration targets registered in AAP."},
  {term: "Red Hat Satellite", synopsis: "Lifecycle and content management service.", definition: "A Red Hat product for managing registered systems, content, subscriptions, and selected lifecycle tasks.", role: "The optional lab can provide Satellite-backed inventory, content, and managed-host demonstrations."},
  {term: "Ansible Product Demos (APD)", synopsis: "Curated AAP learning content.", definition: "Demo projects, templates, and support records for distinct automation domains.", role: "It imports scenarios that the operator reviews and launches deliberately."},
  {term: "Lightwell CI/CD simulation", synopsis: "Safe CI/CD learning scenario.", definition: "Project-owned simulation content; it is not a Lightwell product or backport service.", role: "It demonstrates a reviewed pull request, CI, automation, and approval pattern."},
  {term: "OpenFlake", synopsis: "Change-request simulation endpoint.", definition: "An external service used by the Lightwell scenario to simulate a change API.", role: "It is verified separately and never implies production access."},
  {term: "ServiceNow", synopsis: "External service-management platform.", definition: "A third-party system for incidents, requests, approvals, and records.", role: "The optional recovery demo can prepare an approval-gated integration without contacting ServiceNow during preparation."},
  {term: "Credential Vault", synopsis: "Encrypted local secret store.", definition: "The project-managed Ansible Vault file at ~/.ansible/conf/env.yml.", role: "It stores secret values outside the repository; this dashboard never returns them."},
  {term: "Cloud or VMware profile", synopsis: "Non-secret deployment plan.", definition: "A mode-0600 JSON plan containing ownership, network, identity-reference, and node-plan information.", role: "It supports read-only provider preflight only and never creates provider resources."},
  {term: "Exit status and workflow outcome", synopsis: "A command result, not a universal product-health score.", definition: "0 means the command completed. aap-demo uses internal 75 for independently safe deferred work and 76 for a deferred Satellite version-upgrade path; those signals are normally recorded as a named warning, not exposed as a final CLI failure. DNF check-update uses 100 for updates available. Other nonzero statuses require the command output and workflow journal.", role: "Use Dashboard Notifications and the workflow journal to distinguish deferred work, such as Satellite Demo staging, from a fatal boundary. Read docs/glossary.md#exit-status-and-workflow-outcomes in the local checkout for the complete command-family reference."},
];

const demoMaps = [
  {title: "Shared learning foundation", synopsis: "AAP runs on the local OpenShift environment and can automate only explicitly prepared inventories and credentials.", diagram: "Learner browser → Local dashboard → AAP (Controller / Hub / EDA)\nAAP → Private Automation Hub\nAAP → approved SSH credential → Fleet RHEL nodes\nOpenShift Local / CRC → AAP\nEncrypted local Vault ⇢ secret material stays local", note: "The dashboard observes local status and opens native services. It never launches a job or reads a secret during refresh."},
  {title: "Ansible Product Demos", synopsis: "Imports repeatable learning content for Linux, Windows, network, cloud, and OpenShift domains; each domain is separately launched from AAP.", diagram: "Learner → AAP Controller template → APD project / inventories / execution environment\nAPD → Linux targets or Fleet\nAPD ⇢ operator-supplied Windows targets\nAPD ⇢ operator-supplied network devices\nAPD ⇢ approved cloud account or OpenShift API", note: "Importing content is not a launch. Review each inventory, credential, execution environment, and survey first."},
  {title: "Lightwell CI/CD simulation", synopsis: "A bounded simulation of a code change, CI, automation, and explicit promotion approval; it is not a production backport service.", diagram: "Operator → owned Gitea repository → repository-scoped CI runner → AAP template\nAAP → dedicated Fleet application host\nAAP → Automation Orchestrator ← OpenFlake change simulation\nAutomation Orchestrator → human approval → controlled promotion or revise / stop", note: "A pull request and promotion remain human-reviewed. No diagrammed path authorizes an unreviewed merge."},
  {title: "Satellite lifecycle and content demo", synopsis: "Satellite can provide content, managed-host lifecycle data, and an AAP inventory source after its independent subscription and health prerequisites are met.", diagram: "Red Hat CDN / entitled content ⇢ Red Hat Satellite → content and lifecycle data\nSatellite → registered managed hosts\nAAP Controller ↔ credentialed inventory and templates ↔ Satellite\nAAP → approved job → managed hosts", note: "Content synchronization, host check-in, and remote execution are separate checks. A configured record or open console does not prove them."},
  {title: "Guarded Event-Driven Ansible demo", synopsis: "Shows the pattern of matching an approved event to a defined automation action; external event infrastructure remains operator supplied.", diagram: "Operator-supplied event source ⇢ event → EDA rulebook activation → rulebook match\nRulebook match → approved AAP job template → explicit non-production target\nAAP → event and job audit trail", note: "The guarded import creates no broker, cloud resource, event source, credential, or activation."},
  {title: "ServiceNow-approved AI recovery demo", synopsis: "An optional, approval-gated proof of concept for a bounded HTTP-service outage. AI prepares advice, never approval.", diagram: "HTTP service on Fleet host → operator-provided log / event agent ⇢ EDA → Automation Orchestrator\nAO → MCP tools and local model → advisory and candidate remediation\nCandidate → reviewed Gitea playbook + external ServiceNow ticket\nCustomer approval → AAP executes approved playbook → service and ServiceNow update\nRejected or failed → revised candidate remediation", note: "Preparation does not contact ServiceNow or change a host. A development instance, signed environments, private project, and reviewed credentials are required for a live exercise."},
  {title: "Infrastructure demo", synopsis: "Imports an upstream setup template only; the operator supplies and approves cloud, broker, network, and managed-host inputs before a separate launch.", diagram: "Learner → imported AAP Infrastructure template\nAAP ⇢ explicit launch and scoped credential → customer cloud or virtualization provider\nAAP ⇢ operator-supplied → broker or event dependency\nProvider ⇢ approved network → managed hosts\nAAP → only after review → managed hosts", note: "This scenario never launches automatically. Use sandbox accounts, ownership tags, budgets, and a cleanup plan."},
];

workbooks.unshift(
  {id: "demo-maps", type: "maps", title: "1. Demo system maps", synopsis: "How the learning scenarios connect, where external boundaries are, and where an operator approval is required.", maps: demoMaps},
);
workbooks.push(
  {id: "glossary", type: "glossary", title: "Glossary: products and services", synopsis: "Plain-language terms used throughout the learning lab. Definitions describe possible components, not live installation state.", terms: glossaryTerms},
);

function renderGlossary(workbook) {
  return `<h3>${escapeHtml(workbook.title)}</h3><p>${escapeHtml(workbook.synopsis)}</p><div class="glossary-grid">${workbook.terms.map((item) => `<section class="glossary-entry"><h4>${escapeHtml(item.term)}</h4><dl><dt>Synopsis</dt><dd>${escapeHtml(item.synopsis)}</dd><dt>Definition</dt><dd>${escapeHtml(item.definition)}</dd><dt>What it does here</dt><dd>${escapeHtml(item.role)}</dd></dl></section>`).join("")}</div><p class="muted">Terms describe supported options; use Demo readiness and Check integrations for current evidence.</p>`;
}

function renderDemoMaps(workbook) {
  return `<h3>${escapeHtml(workbook.title)}</h3><p>${escapeHtml(workbook.synopsis)}</p><p class="muted">→ is an intended controlled connection. ⇢ marks an optional or external dependency. Human approval always means an operator decision.</p><div class="demo-map-grid">${workbook.maps.map((map) => `<section class="demo-map"><h4>${escapeHtml(map.title)}</h4><p>${escapeHtml(map.synopsis)}</p><pre class="connection-diagram" role="img" aria-label="${escapeHtml(`${map.title} connection diagram`)}">${escapeHtml(map.diagram)}</pre><p class="demo-map-note">${escapeHtml(map.note)}</p></section>`).join("")}</div><p class="muted">Maps are architectural learning aids. They do not certify that a service is installed, healthy, subscribed, or authorized.</p>`;
}

function renderLearningGuidance(guidance) {
  if (!guidance) return "";
  const destinations = [{view: "readiness", label: "Open demo readiness"}];
  if (guidance.next.view !== "readiness") destinations.push(guidance.next);
  return `<section class="workbook-goal"><h4>Goal</h4><p>${escapeHtml(guidance.goal)}</p></section>
    <section><h4>Before you start</h4><dl class="workbook-meta"><div><dt>Time</dt><dd>${escapeHtml(guidance.time)}</dd></div><div><dt>Scope</dt><dd>${escapeHtml(guidance.scope)}</dd></div><div><dt>Ready when</dt><dd>${escapeHtml(guidance.ready)}</dd></div></dl></section>
    <section><h4>Success checkpoints</h4><ul>${guidance.checkpoints.map((item) => `<li>${escapeHtml(item)}</li>`).join("")}</ul></section>
    <section class="workbook-recovery"><h4>If you are blocked</h4><p>${escapeHtml(guidance.blocked)}</p></section>
    <section class="workbook-stop"><h4>Safe stop point</h4><p>${escapeHtml(guidance.stop)}</p></section>
    <div class="workbook-actions" aria-label="Workbook next steps">${destinations.map((destination) => `<button class="button secondary" type="button" data-workbook-view="${escapeHtml(destination.view)}">${escapeHtml(destination.label)}</button>`).join("")}</div>`;
}

function renderWorkbooks() {
  if (!workbooks.some((workbook) => workbook.id === state.activeWorkbook)) state.activeWorkbook = workbooks[0].id;
  elements.workbookMenu.innerHTML = workbooks.map((workbook) =>
    `<option value="${escapeHtml(workbook.id)}" ${workbook.id === state.activeWorkbook ? "selected" : ""}>${escapeHtml(workbook.title)}</option>`,
  ).join("");
  elements.workbookMenu.value = state.activeWorkbook;
  elements.workbookMenu.onchange = () => {
    state.activeWorkbook = elements.workbookMenu.value;
    renderWorkbooks();
  };
  const workbook = workbooks.find((item) => item.id === state.activeWorkbook);
  if (workbook.type === "glossary") {
    elements.workbookContent.innerHTML = renderGlossary(workbook);
    return;
  }
  if (workbook.type === "maps") {
    elements.workbookContent.innerHTML = renderDemoMaps(workbook);
    return;
  }
  const diagram = workbook.diagram ? `<section class="workbook-diagram"><h4>Scenario architecture and flow</h4><pre class="connection-diagram" role="img" aria-label="${escapeHtml(`${workbook.title} architecture and flow diagram`)}">${escapeHtml(workbook.diagram)}</pre><p class="demo-map-note">→ is an intended controlled connection. ⇢ marks an optional or external dependency. Operator approval remains a separate decision.</p></section>` : "";
  elements.workbookContent.innerHTML = `<h3>${escapeHtml(workbook.title)}</h3>${renderLearningGuidance(workbookGuidance[workbook.id])}<section><h4>Synopsis</h4><p>${escapeHtml(workbook.synopsis)}</p></section>${diagram}<section><h4>Line-by-line how to</h4><ol>${workbook.steps.map((step) => `<li>${escapeHtml(step)}</li>`).join("")}</ol></section><section><h4>Caveats and notes</h4><ul>${workbook.caveats.map((note) => `<li>${escapeHtml(note)}</li>`).join("")}</ul></section><section><h4>What to look for</h4><ul>${workbook.lookFor.map((item) => `<li>${escapeHtml(item)}</li>`).join("")}</ul></section><p class="muted">Workbook guidance is informational. Use native AAP, AO, Gitea, Satellite, or cloud controls for any launch or approval.</p>`;
  elements.workbookContent.querySelectorAll("button[data-workbook-view]").forEach((button) => {
    button.addEventListener("click", () => selectView(button.dataset.workbookView));
  });
}

const patchLabs = [
  {id: "rhel-leapp", title: "RHEL major upgrade (Leapp)", authority: "Red Hat Satellite lifecycle content or RHSM/CDN, with an entitled host on a currently supported path.", transport: "AAP SSH with a least-privilege automation account; Satellite remote execution is optional.", satellite: "Use Satellite's Leapp plugin, content views, lifecycle environments, activation keys, and remote-execution trust. Do not use a custom RPM relay for supported RHEL content.", next: "aap-demo patch-lab plan rhel-leapp", caveat: "Leapp upgrades only one major release at a time. Review and resolve every pre-upgrade inhibitor, review answerfile changes, verify backup/rollback evidence, and approve each hop and reboot separately."},
  {id: "windows", title: "Windows Server", authority: "Microsoft Update by default; existing customer WSUS is optional.", transport: "AAP PSRP over TLS with a trusted CA.", satellite: "Satellite can catalog approved Windows installers and artifacts, but it is not a WSUS service.", next: "aap-demo patch-lab plan windows", caveat: "Do not create a new WSUS server automatically. It needs customer-owned licensing, policy, storage, classifications, upstream/TLS design, and an approval boundary."},
  {id: "oracle-linux", title: "Oracle Linux", authority: "Customer-approved Oracle Linux Yum source.", transport: "AAP SSH with a least-privilege automation account.", satellite: "Experimental: Satellite can relay customer-curated custom RPM content. Preserve GPG checking and the exact OS release.", next: "aap-demo patch-lab plan oracle-linux", caveat: "A custom RPM relay does not replace Oracle entitlement or repository terms."},
  {id: "ubuntu", title: "Ubuntu", authority: "Customer APT mirror or Canonical Landscape.", transport: "AAP SSH with a least-privilege automation account.", satellite: "Satellite may catalog related artifacts, but it is not the APT repository authority.", next: "aap-demo patch-lab plan ubuntu", caveat: "Keep APT archive signing, release/pocket selection, and reboot policy explicit."},
  {id: "suse", title: "SUSE Linux Enterprise", authority: "SCC/RMT or SUSE Manager.", transport: "AAP SSH with a least-privilege automation account.", satellite: "Experimental: Satellite can relay customer-curated custom RPM content when repository metadata and signing are supplied.", next: "aap-demo patch-lab plan suse", caveat: "Use zypper patch for patch-only work and do not bypass subscription or signing controls."},
];

function renderPatchLabs() {
  if (!patchLabs.some((lab) => lab.id === state.activePatchLab)) state.activePatchLab = patchLabs[0].id;
  elements.patchLabMenu.innerHTML = patchLabs.map((lab) =>
    `<option value="${escapeHtml(lab.id)}" ${lab.id === state.activePatchLab ? "selected" : ""}>${escapeHtml(lab.title)}</option>`,
  ).join("");
  elements.patchLabMenu.value = state.activePatchLab;
  elements.patchLabMenu.onchange = () => {
    state.activePatchLab = elements.patchLabMenu.value;
    renderPatchLabs();
  };
  const lab = patchLabs.find((item) => item.id === state.activePatchLab);
  elements.patchLabContent.innerHTML = `<h3>${escapeHtml(lab.title)} patch lab</h3><div class="patch-lab-grid"><section><h4>Content authority</h4><p>${escapeHtml(lab.authority)}</p></section><section><h4>Secure connection</h4><p>${escapeHtml(lab.transport)}</p></section><section><h4>Satellite relationship</h4><p>${escapeHtml(lab.satellite)}</p></section><section><h4>Plan it first</h4><p><code>${escapeHtml(lab.next)}</code></p><p class="muted">Create a private, reference-only plan: <code>aap-demo patch-lab profile init ${escapeHtml(lab.id)} ~/.aap-demo/patch-labs/${escapeHtml(lab.id)}.json</code></p></section></div><section class="patch-lab-caveat"><h4>Boundary</h4><p>${escapeHtml(lab.caveat)}</p><p>After review, explicitly set <code>satellite.enabled</code> in the profile and run <code>aap-demo patch-lab prepare ~/.aap-demo/patch-labs/${escapeHtml(lab.id)}.json --apply</code> to create only an owned Satellite content catalog.</p><p>Secrets belong in the encrypted Vault at <code>~/.ansible/conf/env.yml</code>, never in the dashboard, profile, survey, or Git repository.</p></section><p class="muted">Read <code>docs/platform-patch-labs.md</code> before any future prepare or execution step. Selection does not change the lab.</p>`;
}

function renderReadiness(payload) {
  const inventory = payload.inventory;
  const observation = payload.observation || {};
  const collectedAt = observation.collected_at ? ` at ${observation.collected_at}` : "";
  const freshness = observation.fresh ? " Freshly collected." : " Cached observations may be up to the displayed refresh interval old.";
  elements.readinessObservation.textContent = `Observed by ${observation.collector || "local status"}${collectedAt}. It does not run jobs, test external credentials, or prove an end-to-end scenario.${freshness}`;
  const enabled = new Set(inventory.addons || []);
  const rows = [{
    name: "Local cluster",
    state: inventory.cluster?.state === "running" ? "ready" : "blocked",
    detail: inventory.cluster?.state === "running" ? "Running; local status can inspect AAP resources." : "Start or create the local cluster before enabling scenarios.",
    next: inventory.cluster?.state === "running" ? "aap-demo status --json" : "aap-demo start",
  }, ...payload.addons.map((addon) => {
    const required = addon.active_dependencies || [];
    const missing = required.filter((dependency) => !enabled.has(dependency));
    let state = "configured";
    if (!addon.enabled) state = "not-configured";
    else if (missing.length) state = "blocked";
    else if (addon.state === "degraded") state = "needs-attention";
    return {
      name: addon.name,
      state,
      detail: !addon.enabled ? "Not configured." : missing.length ? `Missing dependencies: ${missing.join(", ")}.` : addon.state === "degraded" ? "Configured but needs attention." : "Configured; runtime qualification may still be required.",
      next: !addon.enabled ? `aap-demo enable ${addon.id}` : missing.length ? `aap-demo enable ${missing[0]}` : "aap-demo check-integrations",
    };
  })];
  elements.readinessList.innerHTML = rows.map((row) => `
    <div class="namespace-row"><div><div class="namespace-name">${escapeHtml(row.name)}</div>
      <div class="namespace-count">${escapeHtml(row.detail)} · Next: <code>${escapeHtml(row.next)}</code></div></div>
      <span class="pill ${row.state === "ready" ? "running" : row.state === "configured" ? "enabled" : row.state === "not-configured" ? "disabled" : "degraded"}">${escapeHtml(row.state === "ready" ? "Ready" : row.state === "configured" ? "Configured" : row.state === "not-configured" ? "Not configured" : row.state === "blocked" ? "Blocked" : "Needs attention")}</span></div>`).join("");
}

function logSeverityLabel(severity) {
  return {info: "Info", warning: "Warning", error: "Error", failure: "Failure"}[severity] || "Info";
}

function logSeverityClass(severity) {
  return ["info", "warning", "error", "failure"].includes(severity) ? severity : "info";
}

function sortLogRecords(records) {
  const severityRank = {failure: 0, error: 1, warning: 2, info: 3};
  return [...records].sort((left, right) => {
    if (state.logSort === "severity") {
      return (severityRank[logSeverityClass(left.severity)] - severityRank[logSeverityClass(right.severity)])
        || String(right.timestamp || "").localeCompare(String(left.timestamp || ""));
    }
    if (state.logSort === "source") {
      return String(left.source || "").localeCompare(String(right.source || ""))
        || String(right.timestamp || "").localeCompare(String(left.timestamp || ""));
    }
    const chronological = String(left.timestamp || "").localeCompare(String(right.timestamp || ""));
    return state.logSort === "oldest" ? chronological : -chronological;
  });
}

function visibleLogRecords(records) {
  return sortLogRecords(records.filter((record) =>
    (state.logSource === "all" || record.source === state.logSource) &&
    (state.logSeverity === "all" || record.severity === state.logSeverity),
  ));
}

function logExportFilename() {
  const timestamp = new Date().toISOString().replace(/[-:]/g, "").replace(/\.\d{3}Z$/, "Z");
  return `aap-demo-live-local-diagnostics-${timestamp}.txt`;
}

function exportVisibleLogs() {
  const records = Array.isArray(state.logs?.records) ? state.logs.records : [];
  const visible = visibleLogRecords(records);
  if (!visible.length) {
    showAlert("There are no visible log records to export.");
    return;
  }
  const filters = `Source: ${state.logSource}; severity: ${state.logSeverity}; sort: ${state.logSort}`;
  const lines = [
    "aap-demo live local diagnostics",
    `Exported: ${new Date().toISOString()}`,
    `Scope: ${state.logs?.scope || "Redacted local diagnostic evidence."}`,
    `Filters: ${filters}`,
    `Records: ${visible.length}`,
    "",
  ];
  visible.forEach((record) => {
    lines.push(
      `[${record.timestamp || "Observed now"}] ${logSeverityLabel(logSeverityClass(record.severity))} — ${record.source || "Local dashboard"}`,
      `Event: ${record.event_type || "system"} | Node: ${record.node || "Local dashboard host"}`,
      String(record.message || "No detail provided."),
    );
    if (record.guidance) lines.push(`Next step: ${record.guidance}`);
    if (record.report_guidance) lines.push(`Report-ready evidence: ${record.report_guidance}`);
    lines.push("");
  });
  const blob = new Blob([`${lines.join("\n")}\n`], {type: "text/plain;charset=utf-8"});
  const download = document.createElement("a");
  const downloadUrl = URL.createObjectURL(blob);
  download.href = downloadUrl;
  download.download = logExportFilename();
  download.hidden = true;
  document.body.append(download);
  download.click();
  download.remove();
  window.setTimeout(() => URL.revokeObjectURL(downloadUrl), 0);
  elements.logsLiveStatus.textContent = `Exported ${visible.length} visible redacted record${visible.length === 1 ? "" : "s"}.`;
}

function logTriage(record, severity) {
  if (!["error", "failure"].includes(severity)) return "";
  const guidance = record.guidance || "Review the source, timestamp, and message above. Run aap-demo status --json to collect current local state before retrying.";
  const reportGuidance = record.report_guidance || "For a GitHub issue, include the source, timestamp, severity, redacted message, aap-demo version, and relevant redacted status evidence. Never include passwords, tokens, pull secrets, private keys, or organization-specific URLs.";
  return `<section class="log-triage" aria-label="Troubleshooting and reporting guidance"><h3>Next step</h3><p>${escapeHtml(guidance)}</p><h3>Report-ready evidence</h3><p>${escapeHtml(reportGuidance)}</p></section>`;
}

function renderLogs(payload) {
  const records = Array.isArray(payload?.records) ? payload.records : [];
  const sources = [...new Set(records.map((record) => String(record.source || "Local dashboard")))].sort();
  if (state.logSource !== "all" && !sources.includes(state.logSource)) state.logSource = "all";
  elements.logsScope.textContent = payload?.scope || "No local diagnostic evidence is available.";
  elements.logsSourceFilter.innerHTML = `<option value="all">All sources</option>${sources.map((source) => `<option value="${escapeHtml(source)}">${escapeHtml(source)}</option>`).join("")}`;
  elements.logsSourceFilter.value = state.logSource;
  elements.logsSeverityFilter.value = state.logSeverity;
  elements.logsSort.value = state.logSort;
  const visible = visibleLogRecords(records);
  elements.logsExport.disabled = visible.length === 0;
  const totals = ["warning", "error", "failure"].map((severity) => ({
    severity,
    count: records.filter((record) => record.severity === severity).length,
  }));
  elements.logsSummary.innerHTML = `${visible.length} visible of ${records.length} records. ${totals.map(({severity, count}) => `<button class="log-count ${severity} ${state.logSeverity === severity ? "active" : ""}" type="button" data-log-severity="${severity}" aria-pressed="${state.logSeverity === severity}">${count} ${logSeverityLabel(severity).toLowerCase()}${count === 1 ? "" : "s"}</button>`).join(" ")}`;
  elements.logsList.innerHTML = visible.length ? visible.map((record) => {
    const severity = logSeverityClass(record.severity);
    const node = record.node || "Local dashboard host";
    const symbol = {info: "i", warning: "!", error: "×", failure: "×"}[severity];
    const eventType = String(record.event_type || "system").replace(/[^a-z-]/g, "") || "system";
    return `<article class="log-entry ${severity}"><header><span class="log-severity ${severity}"><span aria-hidden="true">${symbol}</span> ${escapeHtml(logSeverityLabel(severity))}</span><span class="log-source">${escapeHtml(record.source || "Local dashboard")}</span><span class="log-kind">${escapeHtml(eventType)}</span><span class="log-node">Node: ${escapeHtml(node)}</span><time>${escapeHtml(record.timestamp || "Observed now")}</time></header><pre>${escapeHtml(record.message || "No detail provided.")}</pre>${logTriage(record, severity)}</article>`;
  }).join("") : '<p class="empty-state">No log records match these filters.</p>';
  elements.logsSourceFilter.onchange = () => {
    state.logSource = elements.logsSourceFilter.value;
    renderLogs(state.logs);
  };
  elements.logsSeverityFilter.onchange = () => {
    state.logSeverity = elements.logsSeverityFilter.value;
    renderLogs(state.logs);
  };
  elements.logsSort.onchange = () => {
    state.logSort = elements.logsSort.value;
    renderLogs(state.logs);
  };
  elements.logsSummary.querySelectorAll("button[data-log-severity]").forEach((button) => {
    button.addEventListener("click", () => {
      state.logSeverity = state.logSeverity === button.dataset.logSeverity ? "all" : button.dataset.logSeverity;
      renderLogs(state.logs);
    });
  });
}

async function refreshLogs(fresh = false) {
  if (state.logsRefreshing) return;
  state.logsRefreshing = true;
  elements.logsRefresh.disabled = true;
  elements.logsLiveStatus.textContent = fresh ? "Refreshing current local evidence…" : "Live update in progress…";
  try {
    state.logs = await api(`/api/logs${fresh ? "?fresh=1" : ""}`);
    renderLogs(state.logs);
    elements.logsLiveStatus.textContent = `Live updates every 5 seconds · updated ${new Date().toLocaleTimeString()}`;
  } catch (error) {
    showAlert(error.message);
    elements.logsLiveStatus.textContent = "Live updates paused; use Refresh now to retry.";
  } finally {
    state.logsRefreshing = false;
    elements.logsRefresh.disabled = false;
  }
}

async function clearDashboardLog() {
  const confirmed = window.confirm(
    "Clear the local dashboard process log? Workflow journals, current operation output, and AAP, Satellite, and cluster logs are not changed.",
  );
  if (!confirmed) return;
  elements.logsClear.disabled = true;
  try {
    const result = await api("/api/logs/clear", {method: "POST", body: JSON.stringify({})});
    await refreshLogs(true);
    showAlert(`Cleared ${result.cleared_bytes || 0} byte(s) from the local dashboard log.`);
  } catch (error) {
    showAlert(error.message);
  } finally {
    elements.logsClear.disabled = false;
  }
}

function recommendedMailCommand(text) {
  const match = String(text || "").match(/^Recommended next command \(read-only\):\s*\r?\n([^\r\n]+)/m);
  const command = match?.[1]?.trim() || "";
  const allowed = new Set([
    "aap-demo preflight",
    "aap-demo diagnose",
    "aap-demo check-integrations",
    "aap-demo steward scan",
    "aap-demo steward report",
    "bash scripts/security-audit.sh",
    "AAP_DEMO_SSH_TRUST_MODE=verify aap-demo preflight",
  ]);
  return allowed.has(command) ? command : "";
}

async function copyRecommendedMailCommand(command) {
  try {
    if (!navigator.clipboard?.writeText) throw new Error("Clipboard access is unavailable");
    await navigator.clipboard.writeText(command);
    showAlert("Copied the read-only next command. Review its output before making any change.");
  } catch (error) {
    showAlert("Clipboard access is unavailable. Copy the command directly from the notification.");
  }
}

async function loadMailMessage(messageId) {
  state.selectedMail = messageId;
  try {
    const message = await api(`/api/mail/${encodeURIComponent(messageId)}`);
    state.mail.messages = state.mail.messages.map((item) => item.id === message.id ? {...item, ...message} : item);
    renderMail(state.mail);
  } catch (error) {
    showAlert(error.message);
  }
}

function renderMail(mail) {
  const messages = Array.isArray(mail?.messages) ? mail.messages : [];
  const visibleMessages = messages.filter((message) => {
    const category = message.category || "notification";
    return state.mailFilter === "all" || (state.mailFilter === "attention" ? category !== "notification" : category === state.mailFilter);
  });
  const counts = messages.reduce((result, message) => {
    const category = message.category || "notification";
    result[category] = (result[category] || 0) + 1;
    return result;
  }, {});
  elements.mailFilter.innerHTML = Object.entries(MAIL_FILTER_LABELS).map(([filter, label]) => {
    const count = filter === "all" ? messages.length : filter === "attention"
      ? messages.length - (counts.notification || 0) : (counts[filter] || 0);
    return `<button class="filter-button ${state.mailFilter === filter ? "active" : ""}" type="button" data-mail-filter="${filter}" aria-pressed="${state.mailFilter === filter}">${escapeHtml(label)} <span>${count}</span></button>`;
  }).join("");
  elements.mailFilter.querySelectorAll("button[data-mail-filter]").forEach((button) => {
    button.addEventListener("click", () => {
      state.mailFilter = button.dataset.mailFilter;
      state.selectedMail = null;
      renderMail(state.mail);
      if (state.selectedMail) void loadMailMessage(state.selectedMail);
    });
  });
  elements.mailFilterSummary.textContent = `${visibleMessages.length} of ${messages.length} local notification${messages.length === 1 ? "" : "s"} shown: ${notificationFilterLabel(state.mailFilter)}.`;
  if (!messages.length) {
    elements.mailList.innerHTML = '<p class="empty-state">No project notifications have been captured locally yet.</p>';
    elements.mailSubject.textContent = "No notification selected";
    elements.mailContent.textContent = "Run ‘aap-demo reports send’ to route a weekly report here; supported project notices also appear in this inbox.";
    elements.mailActions.innerHTML = "";
    return;
  }
  if (!visibleMessages.length) {
    elements.mailList.innerHTML = `<p class="empty-state">No ${escapeHtml(notificationFilterLabel(state.mailFilter).toLowerCase())} are captured locally.</p>`;
    elements.mailSubject.textContent = notificationFilterLabel(state.mailFilter);
    elements.mailContent.textContent = "Choose another filter to review all locally captured project notifications.";
    elements.mailActions.innerHTML = "";
    return;
  }
  if (!visibleMessages.some((message) => message.id === state.selectedMail)) {
    state.selectedMail = visibleMessages[0].id;
  }
  const selected = visibleMessages.find((message) => message.id === state.selectedMail);
  elements.mailList.innerHTML = visibleMessages.map((message) => `
    <button class="mail-item ${message.id === state.selectedMail ? "active" : ""}" type="button" data-mail-id="${escapeHtml(message.id)}">
      ${escapeHtml(message.subject)}<span>${escapeHtml(message.created)} · <b>${escapeHtml(message.category || "notification")}</b></span>
    </button>`).join("");
  elements.mailList.querySelectorAll("button[data-mail-id]").forEach((button) => {
    button.addEventListener("click", () => {
      void loadMailMessage(button.dataset.mailId);
    });
  });
  elements.mailSubject.textContent = selected?.subject || "Project notification";
  elements.mailContent.textContent = selected?.text || "Select a notification to load its plain-text content.";
  const command = recommendedMailCommand(selected?.text);
  elements.mailActions.innerHTML = command ? `
    <button class="secondary-button" type="button" data-copy-mail-command="${escapeHtml(command)}">Copy read-only next command</button>
    <code>${escapeHtml(command)}</code>` : "";
  elements.mailActions.querySelectorAll("button[data-copy-mail-command]").forEach((button) => {
    button.addEventListener("click", () => copyRecommendedMailCommand(button.dataset.copyMailCommand));
  });
}

function renderDemos(payload) {
  const demos = payload.addons.filter((addon) => addon.category === "Demo content");
  if (!demos.some((demo) => demo.id === state.activeDemo)) {
    state.activeDemo = demos[0]?.id;
  }
  elements.demoMenu.innerHTML = demos.map((demo) =>
    `<option value="${escapeHtml(demo.id)}" ${demo.id === state.activeDemo ? "selected" : ""}>${escapeHtml(demo.name)}</option>`,
  ).join("");
  elements.demoMenu.value = state.activeDemo || "";
  elements.demoMenu.onchange = () => {
    state.activeDemo = elements.demoMenu.value;
    renderDemos(state.payload);
  };
  const demo = demos.find((addon) => addon.id === state.activeDemo);
  if (!demo) {
    elements.demoContent.innerHTML = '<p class="empty-state">No demos are available in this checkout.</p>';
    return;
  }
  const busy = payload.operation?.status === "running";
  const routes = payload.inventory.routes;
  const links = [];
  const aap = routes.find((route) => route.namespace === "aap-operator" && route.name === "aap");
  const ao = routes.find((route) => route.namespace === "automation-orchestrator" &&
    route.name === "automation-orchestrator");
  const satellite = routes.find((route) => route.name === "satellite" && route.external);
  if (aap) {
    links.push({name: "Open AAP templates and jobs", url: aap.url});
  }
  if (demo.id === "lightwell") {
    if (ao) {
      links.push({name: "Open AO workflows and approvals", url: ao.url});
    }
    for (const service of payload.lightwell_services || []) {
      if (!links.some((link) => link.url === service.url)) {
        links.push(service);
      }
    }
  } else if (demo.id === "product-demo-satellite" && satellite) {
    links.push({name: "Open Satellite hosts and content", url: satellite.url});
    links.push({name: "Open hosted Red Hat Lightspeed", url: "https://console.redhat.com"});
  }
  const notice = demo.id === "lightwell"
    ? "Patch simulation, not a real Lightwell backport service. Requires prepared Gitea/runner/repository, OpenFlake, " +
      "and a dedicated application host. The Simulate Lightwell PR job opens a demo PR for manual review and merge. " +
      "Launch deliberately in AAP; approve production promotion only in AO. Configuration does not prove runtime health."
    : demo.id === "product-demo-satellite"
    ? "Satellite content, host registration, cloud reporting, and remote remediation are separate. " +
      "Opening a console or a configured demo does not prove current reporting or execute remediation. " +
      "Three general 2-vCPU, 4096-MiB, 15-GiB image-provisioned VMs are opt-in; local libvirt instances appear in Virt-Manager."
    : demo.id === "product-demo-infrastructure"
    ? "This imports the Infrastructure setup template only. It does not launch the template or create cloud, broker, or managed-host resources."
    : demo.id === "product-demo-eda"
    ? "This scenario requires explicit PRODUCT_DEMOS_ENABLE_EDA=true and external event-source prerequisites. It does not create Kafka, cloud resources, credentials, event sources, or rulebook activations."
    : "Select a domain and review inventory, credentials, and launch inputs in AAP. " +
      "Cloud and other external demos may need separately approved resources.";
  const managedPrepare = demo.id === "lightwell"
    ? `<button class="button secondary" type="button" data-lightwell-prepare ${busy || demo.supported === false ? "disabled" : ""}>Prepare managed local lab</button>`
    : "";
  elements.demoContent.innerHTML = `
    <div class="panel-heading">
      <h3>${escapeHtml(demo.name)}</h3>
      <span class="pill ${escapeHtml(demo.state)}">${escapeHtml(stateLabel(demo.state))}</span>
    </div>
    <p>${escapeHtml(demo.description)}</p>
    <div class="demo-actions">
      <button class="button ${demo.enabled ? "danger" : "primary"}" type="button"
        data-demo-action="${demo.enabled ? "disable" : "enable"}"
        ${busy || demo.supported === false ? "disabled" : ""}>
        ${demo.enabled ? "Remove demo configuration" : demo.id === "product-demo-eda" ? "Enable guarded EDA demo" : "Configure demo"}
      </button>
      <button class="button secondary" type="button" data-demo-check
        ${busy || !demo.enabled || demo.supported === false ? "disabled" : ""}>
        Check integrations (read-only)
      </button>
      ${managedPrepare}
      ${links.map((link) => `<a class="button secondary" href="${escapeHtml(link.url)}"
        target="_blank" rel="noopener noreferrer">${escapeHtml(link.name)}</a>`).join("")}
    </div>
    <p class="demo-notice">${escapeHtml(notice)}</p>
    <p class="muted">Open buttons navigate only. Run jobs and review approvals in the native application.</p>`;
  elements.demoContent.querySelector("[data-demo-action]").addEventListener("click", (event) => {
    toggleAddon(demo.id, event.currentTarget.dataset.demoAction);
  });
  elements.demoContent.querySelector("[data-demo-check]").addEventListener("click", () => {
    checkDemo(demo.id);
  });
  const prepareButton = elements.demoContent.querySelector("[data-lightwell-prepare]");
  if (prepareButton) {
    prepareButton.addEventListener("click", () => toggleAddon("lightwell", "prepare"));
  }
}

function stateLabel(addonState) {
  return {
    running: "Running",
    enabled: "Configured",
    degraded: "Needs attention",
    disabled: "Disabled",
  }[addonState] || "Unknown";
}

function evidenceLabel(category) {
  return {
    configured: "Configured only",
    reachable: "Reachable",
    authenticated: "Authenticated",
    "operation-verified": "Operation verified",
    simulated: "Simulated",
    deferred: "Deferred",
    failed: "Failed",
  }[category] || "Deferred";
}

function safetyLabel(safety) {
  return {
    stable: "Standard",
    guarded: "Guarded",
    experimental: "Experimental",
    preview: "Preview",
  }[safety?.maturity] || "Review required";
}

function safetyTone(safety) {
  return ["experimental", "preview"].includes(safety?.maturity) ? "warning" : "";
}

// These are dashboard navigation aids, not operational state. Keep the
// guidance local and explicit so a configured feature is never presented as
// proof that an external integration is healthy or approved.
const featureGuidance = {
  grafana: {
    title: "Observability guidance",
    use: "Use the retained Grafana VM to visualize approved local telemetry after its data source and retention owner are decided.",
    first: "Confirm the Grafana service is healthy here, then open its native console to configure an approved data source.",
    boundary: "Grafana starts without a data source. The dashboard never adds telemetry, credentials, or third-party delivery.",
    destination: {view: "access", service: "grafana", label: "Inspect Grafana service"},
  },
  gitea: {
    title: "Source-control guidance",
    use: "Use the retained Gitea VM for owned demo repositories, reviewed automation changes, and learning pull requests.",
    first: "Confirm the Gitea service is healthy here, then open its native console and inspect the expected owned repository.",
    boundary: "Repositories remain on host-backed local storage. This feature does not create a remote repository or vendor account.",
    destination: {view: "access", service: "gitea", label: "Inspect Gitea service"},
  },
  lightwell: {
    title: "Learning guidance",
    use: "Use Lightwell to learn a bounded pull-request, CI, remediation, and human-promotion pattern across owned local services.",
    first: "Follow the Lightwell workbook, then run its read-only integration check before deliberately launching the simulation.",
    boundary: "A pull request stays human-reviewed; no unreviewed merge or production deployment is authorized.",
    destination: {view: "howto", workbook: "lightwell", label: "Open Lightwell workbook"},
  },
  "pqc-readiness": {
    title: "PQC readiness guidance",
    use: "Use the asset pack to collect a compact cryptographic posture snapshot from a reviewed canary or Satellite-managed inventory.",
    first: "Follow the PQC readiness workbook and keep detailed host evidence in its protected system of record.",
    boundary: "Discovery and monitoring are read-only. Cryptographic changes require an exact protocol plan, canary evidence, rollback, and human approval.",
    destination: {view: "howto", workbook: "pqc-readiness", label: "Open PQC workbook"},
  },
  "servicenow-ai-remediation": {
    title: "ServiceNow demo guidance",
    use: "Use this optional demonstration to study an approval-gated, allow-listed response to a bounded Fleet HTTP-service outage.",
    first: "Review the ServiceNow-approved recovery map and verify AAP, EDA, AO, Fleet, and Gitea prerequisites before preparing local assets.",
    boundary: "Preparation is local-only. A ServiceNow approval, exact target, reviewed playbook, bounded retries, and verification are required before a host can change.",
    destination: {view: "howto", workbook: "demo-maps", label: "Open recovery map"},
  },
};

function featureGuidanceMarkup(featureId) {
  const guidance = featureGuidance[featureId];
  if (!guidance) return "";
  return `<section class="feature-guidance" aria-label="${escapeHtml(guidance.title)}">
    <h4>${escapeHtml(guidance.title)}</h4>
    <dl><div><dt>Use it for</dt><dd>${escapeHtml(guidance.use)}</dd></div><div><dt>First step</dt><dd>${escapeHtml(guidance.first)}</dd></div><div><dt>Boundary</dt><dd>${escapeHtml(guidance.boundary)}</dd></div></dl>
    <button class="button secondary" type="button" data-feature-guidance="${escapeHtml(featureId)}">${escapeHtml(guidance.destination.label)}</button>
  </section>`;
}

function bindFeatureGuidance(container) {
  container.querySelectorAll("button[data-feature-guidance]").forEach((button) => button.addEventListener("click", () => {
    const guidance = featureGuidance[button.dataset.featureGuidance];
    if (!guidance) return;
    if (guidance.destination.workbook) state.activeWorkbook = guidance.destination.workbook;
    if (guidance.destination.service) {
      state.selectedService = guidance.destination.service;
      renderServiceCatalog(state.payload?.services || []);
    }
    selectView(guidance.destination.view);
    if (guidance.destination.workbook) renderWorkbooks();
  }));
}

function renderAddons(addons) {
  const operationRunning = state.payload?.operation?.status === "running";
  const filtered = addons.filter(
    (addon) => state.activeCategory === "All" || addon.category === state.activeCategory,
  );
  elements.addonGrid.innerHTML = filtered
    .map((addon) => {
      const dependencies = addon.active_dependencies?.length
        ? `Dependencies: ${addon.active_dependencies.join(", ")}`
        : "No add-on dependencies";
      const availability = addon.availability ? ` · ${addon.availability}` : "";
      const estimate = addon.capacity_estimate || {};
      const capacityText = addon.enabled
        ? `VM allowance: ${estimate.vm_gib ?? 0} GiB`
        : `Projected recommendation: ${addon.projected_vm_disk_gib ?? "?"} GiB` +
          (estimate.host_gib ? ` · Host-only: ${estimate.host_gib} GiB` : "");
      const independentVm = ["gitea", "grafana"].includes(addon.id);
      const enableLabel = independentVm ? "Install / start VM" : "Enable";
      const disableLabel = independentVm ? "Stop VM (retain data)" : "Disable";
      const safety = addon.safety || {};
      const button = addon.status_pending
        ? '<button class="button secondary" type="button" disabled>Checking status…</button>'
        : addon.supported === false
        ? '<button class="button" type="button" disabled>Unavailable on Windows</button>'
        : addon.enabled
        ? `<button class="button danger" type="button" data-action="disable" data-addon="${addon.id}" ${operationRunning ? "disabled" : ""}>${disableLabel}</button>`
        : `<button class="button primary" type="button" data-action="enable" data-addon="${addon.id}" ${operationRunning ? "disabled" : ""}>${enableLabel}</button>`;
      return `
        <article class="addon-card">
          <div class="addon-heading">
            <h3>${escapeHtml(addon.name)}</h3>
            <span class="pill ${escapeHtml(addon.evidence_category || "deferred")}">${escapeHtml(addon.status_pending ? "Status pending" : evidenceLabel(addon.evidence_category))}</span>
          </div>
          <div class="addon-content">
            <p class="category">${escapeHtml(addon.category)}</p>
            <p class="description">${escapeHtml(addon.description)}</p>
            <p class="addon-meta"><strong>Evidence:</strong> ${escapeHtml(evidenceLabel(addon.evidence_category))}. ${addon.evidence_category === "configured" ? "Saved configuration is not end-to-end verification." : ""}</p>
            <p class="addon-safety ${escapeHtml(safetyTone(safety))}"><strong>${escapeHtml(safetyLabel(safety))}:</strong> ${escapeHtml(safety.notice || "Review the add-on contract before enabling.")}</p>
            <p class="addon-meta">${escapeHtml(dependencies + availability)}</p>
            <p class="addon-capacity">${escapeHtml(addon.id === "gitea"
              ? "Outside CRC: 2 CPUs, 2 GiB RAM, 40 GiB thin OS disk + host NFS"
              : addon.id === "grafana"
                ? "Outside CRC: 2 CPUs, 4 GiB RAM, 40 GiB thin OS disk + retained Grafana data"
                : capacityText)}</p>
            ${featureGuidanceMarkup(addon.id)}
          </div>
          <div class="addon-footer">
            <span class="muted">${escapeHtml(addon.short_name || addon.id)}</span>
            ${button}
          </div>
        </article>`;
    })
    .join("");
  elements.addonGrid.querySelectorAll("button[data-action]").forEach((button) => {
    button.addEventListener("click", () => toggleAddon(button.dataset.addon, button.dataset.action));
  });
  bindFeatureGuidance(elements.addonGrid);
}

async function renderAddonCatalog() {
  try {
    const payload = await api("/api/addons");
    if (state.payload || !Array.isArray(payload.addons)) return;
    renderCategories(payload.addons);
    renderAddons(payload.addons);
  } catch (_) {
    // The status refresh supplies the normal error message. Keep the initial
    // loading state when even the local, static catalog cannot be read.
  }
}

async function renderBootstrapDashboard() {
  try {
    const payload = await api("/api/bootstrap");
    if (state.payload || !payload?.observation?.fallback) return;
    render(payload);
    // Bootstrap data keeps the dashboard useful while the first full probe is
    // in progress. Do not raise an outage alert unless that probe actually
    // fails; status_pending labels already make the limited observation clear.
  } catch (_) {
    // refresh() reports a live-status failure. Keep static learning and catalog
    // content available even if the configuration-only fallback is unavailable.
  }
}

function renderCapabilities(capabilities) {
  const items = Array.isArray(capabilities) ? capabilities : [];
  elements.capabilitiesList.innerHTML = items.length ? items.map((capability) => `
    <article class="capability-card">
      <div class="addon-heading"><h3>${escapeHtml(capability.name)}</h3><span class="pill ${capability.dashboard_action ? "enabled" : "disabled"}">${capability.dashboard_action ? "Dashboard ready" : "Read-only"}</span></div>
      <div class="capability-content">
        <p class="category">${escapeHtml(capability.category)} · ${escapeHtml(capability.command_surface || "unavailable")}</p>
        <p class="description">${escapeHtml(capability.summary)}</p>
        <p class="addon-safety ${["preview", "experimental"].includes(capability.maturity) ? "warning" : ""}"><strong>${escapeHtml(capability.maturity)}:</strong> ${escapeHtml(capability.notice)}</p>
        ${featureGuidanceMarkup(capability.id)}
      </div>
      <div class="addon-footer"><span class="muted">${escapeHtml(capability.id)}</span>${capability.dashboard_action ? '<button class="button secondary" type="button" data-capability-view="addons">Open Add-ons</button>' : '<span class="muted">Dashboard controls require explicit review.</span>'}</div>
    </article>`).join("") : '<p class="empty-state">No valid project capability contracts were found.</p>';
  elements.capabilitiesList.querySelectorAll("button[data-capability-view]").forEach((button) => {
    button.addEventListener("click", () => selectView(button.dataset.capabilityView));
  });
  bindFeatureGuidance(elements.capabilitiesList);
}

function renderRoutes(routes, fleet = [], fleetV2 = [], externalServices = []) {
  const visibleRoutes = routes.filter(
    (route) => !(route.namespace === "openshift-authentication" && route.name === "oauth-openshift"),
  );
  if (!visibleRoutes.length && !fleet.length && !fleetV2.length && !externalServices.length) {
    elements.routesList.innerHTML = '<p class="empty-state">No application routes found.</p>';
    return;
  }
  elements.routesList.innerHTML = visibleRoutes
    .map(
      (route) => `
        <div class="route-row">
          <div class="route-main">
            <a href="${escapeHtml(route.url)}" target="_blank" rel="noreferrer">${escapeHtml(route.url)}</a>
            <span class="route-name">${escapeHtml(route.namespace)} / ${escapeHtml(route.name)}</span>
          </div>
          <span class="pill ${route.admitted ? "running" : "degraded"}">${route.admitted ? "Admitted" : "Pending"}</span>
        </div>`,
    )
    .join("") + externalServices.map((service) => {
      const action = service.name.startsWith("Local Grafana") ? "Open Grafana" : "Open Gitea";
      return `
      <div class="route-row">
        <div class="route-main">
          <a href="${escapeHtml(service.url)}" target="_blank" rel="noopener noreferrer">${action}</a>
          <span class="route-name">${escapeHtml(service.name)}</span>
        </div>
        <span class="pill">External VM</span>
      </div>`;
    }).join("") + fleet.map((node) => `
      <div class="route-row">
        <div class="route-main">
          <a href="/terminal?node=${encodeURIComponent(node.index)}" target="_blank" rel="noopener noreferrer">
            ${escapeHtml(node.hostname)} - SSH terminal
          </a>
          <span class="route-name">admin@${escapeHtml(node.ssh_host)}:${escapeHtml(node.ssh_port)}
            / guest IP ${escapeHtml(node.guest_ip || "not discovered")}</span>
          <span class="fleet-power" role="group" aria-label="Power controls for ${escapeHtml(node.hostname)}">
            <button class="power-btn" type="button" title="Start ${escapeHtml(node.hostname)}"
              data-node="${node.index}" data-power="start" aria-label="Start">▶</button>
            <button class="power-btn" type="button" title="Stop ${escapeHtml(node.hostname)}"
              data-node="${node.index}" data-power="stop" aria-label="Stop">⏹</button>
            <button class="power-btn" type="button" title="Restart ${escapeHtml(node.hostname)}"
              data-node="${node.index}" data-power="restart" aria-label="Restart">⟳</button>
          </span>
        </div>
        <span class="pill ${node.state === "running" ? "running" : "disabled"}">${escapeHtml(node.state)}</span>
      </div>`).join("") + fleetV2.map((node) => `
      <div class="route-row">
        <div class="route-main">
          <span class="fleet-v2-name">${escapeHtml(node.name)}</span>
          <span class="route-name">Kubernetes-native fleet · ${escapeHtml(node.namespace)}
            / pod IP ${escapeHtml(node.pod_ip || "pending")}</span>
        </div>
        <span class="pill ${node.ready ? "running" : "degraded"}">${escapeHtml(node.state)}</span>
      </div>`).join("");
  elements.routesList.querySelectorAll("button[data-power]").forEach((button) => {
    button.addEventListener("click", () => fleetPower(button.dataset.node, button.dataset.power, button));
  });
}

function renderNamespaces(namespaces) {
  if (!namespaces.length) {
    elements.namespaceList.innerHTML = '<p class="empty-state">No application namespaces found.</p>';
    return;
  }
  elements.namespaceList.innerHTML = namespaces
    .map(
      (namespace) => `
        <div class="namespace-row">
          <div>
            <div class="namespace-name">${escapeHtml(namespace.name)}</div>
            <div class="namespace-count">${namespace.running_pods}/${namespace.total_pods} running</div>
          </div>
          <span class="pill ${namespace.ready ? "running" : "degraded"}">${namespace.ready ? "Ready" : "Attention"}</span>
        </div>`,
    )
    .join("");
}

function integrationEvidenceSummary(output) {
  try {
    const evidence = JSON.parse(output);
    if (evidence?.schema_version !== 1 ||
      evidence?.observation?.collector !== "aap-demo check-integrations") {
      return null;
    }
    const summary = evidence.summary || {};
    const counts = [
      ["passed", summary.pass],
      ["failed", summary.fail],
      ["disabled", summary.disabled],
      ["not tested", summary.not_tested],
    ].filter(([, count]) => Number.isInteger(count));
    if (!counts.length) return null;
    return `Read-only integration evidence: ${counts.map(([label, count]) => `${count} ${label}`).join(", ")}.`;
  } catch (_) {
    return null;
  }
}

function renderOperation(operation) {
  elements.restartButton.disabled = state.restarting || operation?.status === "running";
  if (
    !operation ||
    operation.status === "idle" ||
    (operation.id === state.dismissedOperationId && operation.status !== "running")
  ) {
    elements.operationPanel.className = "operation-panel hidden";
    return;
  }
  elements.operationPanel.className = "operation-panel";
  if (operation.status === "succeeded") {
    elements.operationPanel.classList.add("complete");
  } else if (operation.status === "failed") {
    elements.operationPanel.classList.add("failed");
  }
  const evidenceSummary = integrationEvidenceSummary(operation.output);
  elements.operationMessage.textContent = evidenceSummary
    ? `${operation.message} ${evidenceSummary}`
    : operation.message;
  elements.operationStatus.textContent = operation.status;
  elements.operationStatus.className =
    `pill ${operation.status === "running" ? "running-operation" : operation.status === "succeeded" ? "running" : "degraded"}`;
  elements.operationDismiss.classList.toggle("hidden", operation.status === "running");
  if (operation.output) {
    elements.operationOutput.textContent = operation.output;
    elements.operationDetails.querySelector("summary").textContent = evidenceSummary
      ? "Read-only integration evidence (JSON)"
      : "Operation output";
    elements.operationDetails.classList.remove("hidden");
  } else {
    elements.operationOutput.textContent = "";
    elements.operationDetails.classList.add("hidden");
  }
  if (operation.status === "succeeded" && !state.dismissTimer) {
    state.dismissTimer = window.setTimeout(() => {
      state.dismissedOperationId = operation.id;
      state.dismissTimer = null;
      renderOperation(operation);
    }, 12000);
  }
}

function isEsdScenario(scenario) {
  return scenario?.id === "esd";
}

function rhisStateClass(state) {
  return state === "Observed" ? "running" : state === "Prepared" ? "warning" : "disabled";
}

function rhisSystemCard(title, state, detail, source = "") {
  return `<article class="rhis-system-card"><header><div><p class="eyebrow">RHIS component</p><h4>${escapeHtml(title)}</h4></div><span class="pill ${rhisStateClass(state)}">${escapeHtml(state)}</span></header><p>${escapeHtml(detail)}</p>${source ? `<p class="muted"><code>${escapeHtml(source)}</code></p>` : ""}</article>`;
}

function rhisNodeCard(title, state, detail, source = "") {
  return `<article class="rhis-node-card"><header><h4>${escapeHtml(title)}</h4><span class="pill ${rhisStateClass(state)}">${escapeHtml(state)}</span></header><p>${escapeHtml(detail)}</p>${source ? `<p class="muted"><code>${escapeHtml(source)}</code></p>` : ""}</article>`;
}

function rhisServiceEvidence(componentId, services) {
  const matchers = {
    "aap-controller": /aap|controller/i,
    "aap-hub": /hub|pulp/i,
    satellite: /satellite/i,
    identity: /idm|identity|ipa/i,
    fleet: /fleet|managed host/i,
    provisioner: /provisioner/i,
    "satellite-capsule": /capsule/i,
    "image-builder": /image.?builder/i,
    quadlet: /quadlet/i,
  };
  const matcher = matchers[componentId];
  return (services || []).find((service) => matcher?.test(`${service.id} ${service.name}`));
}

function rhisRelevantServices(services) {
  const rhisService = /local-cluster|aap|controller|hub|pulp|satellite|idm|identity|ipa|fleet|managed host|provisioner|capsule|image.?builder|quadlet/i;
  return (services || []).filter((service) => rhisService.test(`${service.id} ${service.name} ${service.category}`));
}

function rhisRelevantRoutes(routes) {
  const rhisRoute = /aap|controller|hub|pulp|satellite|idm|identity|ipa/i;
  return (routes || []).filter((route) => rhisRoute.test(`${route.namespace} ${route.name}`));
}

function renderRhisInfrastructure(catalog = {}) {
  const inventory = state.payload?.inventory || {};
  const services = state.payload?.services || [];
  const environments = state.payload?.rhis_environments || [];
  const sessionPlans = Object.entries(state.rhisCatalogPlans).map(([item_id, plan]) => ({
    item_id, environment: plan.environment_name || "Unsaved environment", release_id: plan.release_id || "",
  }));
  const plans = [...environments, ...sessionPlans.filter((plan) => !environments.some((saved) => saved.item_id === plan.item_id && saved.environment === plan.environment))];
  const readyPods = (inventory.pods || []).filter((pod) => pod.phase === "Running" && pod.ready_containers === pod.total_containers).length;
  const clusterRunning = inventory.cluster?.state === "running";
  const observedComponents = (catalog.items || []).filter((item) => rhisServiceEvidence(item.id, services)).length;
  const observedText = observedComponents ? `${observedComponents} local component source${observedComponents === 1 ? "" : "s"} observed` : "No RHIS deployment component is observed";
  elements.rhisMonitoringStatus.className = `pill ${observedComponents ? "running" : "disabled"}`;
  elements.rhisMonitoringStatus.textContent = observedComponents ? "Local evidence available" : "No deployment evidence";
  elements.rhisMonitoringMessage.textContent = `${observedText}. ${plans.length} prepared environment plan${plans.length === 1 ? "" : "s"}; prepared plans are not deployments.`;
  elements.rhisSystemGrid.innerHTML = (catalog.items || []).map((item) => {
    const service = rhisServiceEvidence(item.id, services);
    const plan = plans.find((candidate) => candidate.item_id === item.id);
    if (service) {
      const observed = service.state === "healthy" ? "Observed" : "Prepared";
      return rhisSystemCard(item.title, observed, service.detail || "Local service state is available from the latest inventory.", service.source || service.name);
    }
    if (plan) {
      return rhisSystemCard(item.title, "Prepared", `Environment plan ${plan.environment} is saved for ${plan.release_id || "a compatible RHIS release"}; it has not been deployed.`, item.script);
    }
    return rhisSystemCard(item.title, "Not deployed", "No local runtime or remote deployment evidence is available yet.", item.script);
  }).join("") || '<p class="empty-state">No RHIS component catalog is available from the local planning manifest.</p>';
  const fleet = [...(inventory.fleet || []), ...(inventory.fleet_v2 || [])];
  const nodeCards = [
    rhisNodeCard("RHIS control plane", clusterRunning ? "Observed" : "Not deployed", clusterRunning ? `${readyPods}/${(inventory.pods || []).length} observed local pods are ready.` : "The local control plane is not currently observed as running.", inventory.cluster?.name || "Local cluster"),
    ...fleet.map((node) => {
      const ready = node.ready === true || node.state === "running";
      return rhisNodeCard(node.name || "Managed node", ready ? "Observed" : "Prepared", ready ? "Observed through the local managed-host inventory." : "Listed locally but not currently ready.", node.namespace || node.pod_ip || "Managed host inventory");
    }),
  ];
  if (!fleet.length) {
    nodeCards.push(rhisNodeCard("RHIS deployment targets", "Not deployed", "No deployed RHIS nodes or remote targets are registered. Create an approved environment plan in Install when ready.", "No target adapter configured"));
  }
  elements.rhisNodeGrid.innerHTML = nodeCards.join("");
}

function renderEsdWorkspace(scenario, catalog = {}, approval = {}) {
  const isEsd = isEsdScenario(scenario);
  document.body.classList.toggle("esd-dashboard", isEsd);
  elements.esdOverviewPanel.hidden = !isEsd;
  if (!isEsd) {
    elements.brandProduct.textContent = "Red Hat OpenDemo";
    elements.dashboardTitle.textContent = "Red Hat Community of Practice Console";
    elements.dashboardContext.textContent = "Red Hat CoP Platform learning environment";
    return;
  }
  elements.brandProduct.textContent = "Red Hat OpenDemo · RHIS";
  elements.dashboardTitle.textContent = "RHIS — Red Hat Infrastructure Standard";
  elements.dashboardContext.textContent = "RHIS installation planning workspace";
  const inventory = state.payload?.inventory || {};
  const services = state.payload?.services || [];
  const readyPods = (inventory.pods || []).filter((pod) => pod.phase === "Running" && pod.ready_containers === pod.total_containers).length;
  const routes = (inventory.routes || []).filter((route) => route.admitted).length;
  const clusterRunning = inventory.cluster?.state === "running";
  elements.esdOverviewStatus.className = `pill ${clusterRunning ? "running" : "degraded"}`;
  elements.esdOverviewStatus.textContent = clusterRunning ? "Live local status" : "Status unavailable";
  elements.esdOverviewMessage.textContent = clusterRunning
    ? "Local RHIS control-plane evidence is refreshed automatically. Component and target cards distinguish observed state from prepared plans."
    : "The local RHIS control plane is not currently observed. The dashboard retains planning state and will refresh when local status becomes available.";
  const contract = approval.schema || {};
  const current = approval.current || state.scenarioApproval;
  const approved = current?.decision === "approved" && current?.scenario === "esd" && current?.boundary === "local";
  const imageApproval = contract.roadmap_id
    ? `<div class="rhis-button-group" role="group" aria-label="Approve local scenario scope"><span class="rhis-button-group-label">Approve local scenario scope</span><button class="button rhis-choice-button ${approved ? "is-selected" : ""}" type="button" data-esd-image-approval="approved" aria-pressed="${approved}">Approve</button><button class="button rhis-choice-button ${!approved && state.esdImageDecision === "disapproved" ? "is-selected" : ""}" type="button" data-esd-image-approval="disapproved" aria-pressed="${!approved && state.esdImageDecision === "disapproved"}">Disapprove</button></div>`
    : `<p class="muted">The local approval contract is unavailable; the catalog remains read-only and blocked.</p>`;
  const approvalMessage = approved
    ? `Local-only approval recorded until ${escapeHtml(current.expires_at)}. No browser action will run.`
    : "Approval required: choose approve before viewing the catalog. It cannot authorize a live target or browser action.";
  const nextLifecycle = (scenario.workspace?.lifecycle || []).find((step) => step.state !== "complete");
  elements.esdOverviewGrid.innerHTML = [
    summaryCard("Control-plane pods", `${readyPods}/${(inventory.pods || []).length}`, clusterRunning && readyPods === (inventory.pods || []).length ? "success" : "warning"),
    summaryCard("Admitted services", routes, routes ? "success" : "warning"),
    summaryCard("RHIS catalog", `${(catalog.items || []).length} components`, "success"),
    summaryCard("Prepared plans", (state.payload?.rhis_environments || []).length || "0", ""),
    summaryCard("Deployment lifecycle", nextLifecycle ? nextLifecycle.label : "Complete", nextLifecycle ? "warning" : "success"),
    `<article class="summary-card warning esd-next-control ${!approved ? "esd-approval-pending" : ""}"><span>Next control</span>${imageApproval}<p class="muted" data-esd-image-status>${approvalMessage}</p></article>`,
  ].join("");
  renderRhisInfrastructure(catalog);
  elements.esdOverviewGrid.querySelectorAll("[data-esd-image-approval]").forEach((button) => button.addEventListener("click", async () => {
    const decision = button.dataset.esdImageApproval;
    state.esdImageDecision = decision;
    if (decision !== "approved") {
      state.scenarioApproval = null;
      renderEsdWorkspace(scenario, catalog, approval);
      renderEsdCatalog(scenario, catalog, approval);
      return;
    }
    try {
      state.scenarioApproval = await api("/api/scenario-approvals", {
        method: "POST",
        body: JSON.stringify({roadmap_id: contract.roadmap_id, scenario: "esd", boundary: "local", decision: "approved"}),
      });
      approval.current = state.scenarioApproval;
      renderEsdWorkspace(scenario, catalog, approval);
      renderEsdCatalog(scenario, catalog, approval);
    } catch (error) {
      state.esdImageDecision = "";
      showAlert(error.message);
      renderEsdWorkspace(scenario, catalog, approval);
    }
  }));
}

function rhisPlanFieldMarkup(field, value, key) {
  const label = escapeHtml(field.label);
  const fieldId = escapeHtml(key);
  if (field.type === "select") {
    const options = (field.options || []).map((option) => {
      const optionValue = escapeHtml(option.value);
      return `<option value="${optionValue}" ${option.value === value ? "selected" : ""}>${escapeHtml(option.label)}</option>`;
    }).join("");
    return `<label>${label}<select data-rhis-plan-field="${fieldId}" aria-label="${label}">${options}</select></label>`;
  }
  if (field.type === "radio") {
    return `<fieldset class="rhis-choice-group"><legend>${label}</legend>${(field.options || []).map((option) => `<label><input data-rhis-plan-field="${fieldId}" type="radio" name="rhis-${fieldId}" value="${escapeHtml(option.value)}" ${option.value === value ? "checked" : ""}> ${escapeHtml(option.label)}</label>`).join("")}</fieldset>`;
  }
  if (field.type === "multiselect") {
    const selected = new Set(Array.isArray(value) ? value : []);
    return `<fieldset class="rhis-choice-group"><legend>${label}</legend>${(field.options || []).map((option) => `<label><input data-rhis-plan-field="${fieldId}" type="checkbox" value="${escapeHtml(option.value)}" ${selected.has(option.value) ? "checked" : ""}> ${escapeHtml(option.label)}</label>`).join("")}</fieldset>`;
  }
  if (field.type === "number") {
    return `<label>${label}<input data-rhis-plan-field="${fieldId}" type="number" inputmode="numeric" min="${escapeHtml(field.minimum)}" max="${escapeHtml(field.maximum)}" value="${escapeHtml(value)}" required></label>`;
  }
  const patterns = {
    hostname: "[A-Za-z0-9][A-Za-z0-9.-]{0,251}", domain: "[A-Za-z0-9.-]{3,253}",
    ipv4: "[0-9.]{7,15}", cidr: "[0-9./]{9,18}", "ipv4-list": "[0-9., ]{7,95}",
    reference: "aap_demo[.a-z0-9_]+", text: "[A-Za-z0-9][A-Za-z0-9-]{0,62}",
  };
  return `<label>${label}<input data-rhis-plan-field="${fieldId}" type="text" autocomplete="off" maxlength="253" pattern="${patterns[field.type] || patterns.text}" value="${escapeHtml(value)}" required></label>`;
}

function rhisPlanValue(field, key) {
  const controls = Array.from(elements.rhisPlanFields.querySelectorAll(`[data-rhis-plan-field="${key}"]`));
  if (field.type === "multiselect") return controls.filter((control) => control.checked).map((control) => control.value);
  return String(controls.find((control) => control.checked || control.type !== "radio")?.value || "").trim();
}

function rhisPlanDefaults(fields, saved = {}) {
  return Object.fromEntries(fields.map((field) => [field.id, saved[field.id] ?? field.default ?? ""]));
}

function rhisPlanComponentMarkup(item, topologyFields) {
  const saved = state.rhisCatalogPlans[item.id]?.values || {};
  const fields = [...topologyFields, ...(item.configuration || [])];
  return `<fieldset class="rhis-component-plan"><legend>${escapeHtml(item.title)}</legend><p class="muted">${escapeHtml(item.summary)}</p>${fields.map((field) => rhisPlanFieldMarkup(field, rhisPlanDefaults(fields, saved)[field.id], `${item.id}-${field.id}`)).join("")}</fieldset>`;
}

function rhisConnectionChoices(items) {
  const ids = new Set(items.map((item) => item.id));
  const candidates = [
    ["identity-to-satellite", "Identity management → Satellite", "identity", "satellite"],
    ["satellite-to-aap-controller", "Satellite → AAP controller", "satellite", "aap-controller"],
    ["satellite-to-aap-hub", "Satellite → Private automation hub", "satellite", "aap-hub"],
    ["satellite-to-fleet", "Satellite → managed host fleet", "satellite", "fleet"],
    ["aap-controller-to-hub", "AAP controller → Private automation hub", "aap-controller", "aap-hub"],
    ["aap-controller-to-fleet", "AAP controller → managed host fleet", "aap-controller", "fleet"],
  ];
  return candidates.filter(([, , source, target]) => ids.has(source) && ids.has(target));
}

function openRhisPlan(items) {
  if (!items?.length) return;
  state.rhisPlanComponents = items;
  elements.rhisPlanTitle.textContent = "Configure RHIS systems";
  elements.rhisPlanMessage.textContent = "Plan the selected RHIS systems together. Enter only non-secret topology, network, and account metadata; Vault references name credentials without exposing them. Saving creates a local plan only.";
  elements.rhisPlanStatus.textContent = "Plan only";
  elements.rhisPlanValidation.hidden = true;
  const catalog = state.payload?.rhis_catalog || {};
  const releases = (catalog.releases || []).filter((release) => items.every((item) => (item.release_ids || []).includes(release.id)));
  const releaseOptions = releases.map((release) => `<option value="${escapeHtml(release.id)}">${escapeHtml(release.label)} — ${escapeHtml(release.maturity)}</option>`).join("");
  const sharedFields = catalog.environment_fields || [];
  const topologyFields = catalog.component_topology_fields || [];
  const connections = rhisConnectionChoices(items);
  elements.rhisPlanFields.innerHTML = `<label>Environment name<input data-rhis-environment-name type="text" autocomplete="off" maxlength="63" pattern="[a-z][a-z0-9-]{0,62}" value="${escapeHtml(`${items[0].id}-environment`)}" required></label><label>RHIS release<select data-rhis-release aria-label="RHIS release">${releaseOptions}</select></label><fieldset class="rhis-choice-group"><legend>Requested action</legend><label><input data-rhis-plan-action type="radio" name="rhis-action" value="install" ${state.rhisRequestedAction === "install" ? "checked" : ""}> Install after future evidence review</label><label><input data-rhis-plan-action type="radio" name="rhis-action" value="configure" ${state.rhisRequestedAction === "configure" ? "checked" : ""}> Configure plan only</label></fieldset><fieldset class="rhis-component-plan"><legend>Shared environment</legend>${sharedFields.map((field) => rhisPlanFieldMarkup(field, field.default, `shared-${field.id}`)).join("")}</fieldset>${items.map((item) => rhisPlanComponentMarkup(item, topologyFields)).join("")}${connections.length ? `<fieldset class="rhis-choice-group"><legend>Connections to configure</legend><p class="muted">These are non-executing wiring intents for the later approved adapter.</p>${connections.map(([id, label]) => `<label><input data-rhis-connection type="checkbox" value="${escapeHtml(id)}" checked> ${escapeHtml(label)}</label>`).join("")}</fieldset>` : ""}`;
  if (typeof elements.rhisPlanDialog.showModal === "function") {
    elements.rhisPlanDialog.showModal();
  } else {
    elements.rhisPlanDialog.hidden = false;
  }
}

function validateRhisPlanValue(field, value) {
  if (!value || (Array.isArray(value) && !value.length)) return `${field.label} is required.`;
  if (["select", "radio"].includes(field.type) && !(field.options || []).some((option) => option.value === value)) {
    return `${field.label} must use a listed option.`;
  }
  if (field.type === "number") {
    const number = Number(value);
    if (!Number.isInteger(number) || number < field.minimum || number > field.maximum) {
      return `${field.label} must be a whole number from ${field.minimum} to ${field.maximum}.`;
    }
  }
  if (field.type === "hostname" && !/^[A-Za-z0-9][A-Za-z0-9.-]{0,251}$/.test(value)) {
    return `${field.label} must contain only hostname characters.`;
  }
  if (field.type === "text" && !/^[A-Za-z0-9][A-Za-z0-9-]{0,62}$/.test(value)) {
    return `${field.label} must contain only letters, numbers, and hyphens.`;
  }
  return "";
}

async function saveRhisPlan() {
  const items = state.rhisPlanComponents;
  if (!items?.length) return;
  const environmentName = String(elements.rhisPlanFields.querySelector("[data-rhis-environment-name]")?.value || "").trim();
  const releaseId = String(elements.rhisPlanFields.querySelector("[data-rhis-release]")?.value || "");
  const catalog = state.payload?.rhis_catalog || {};
  if (!/^[a-z][a-z0-9-]{0,62}$/.test(environmentName) || !(catalog.releases || []).some((release) => release.id === releaseId)) {
    elements.rhisPlanValidation.textContent = "Choose a compatible RHIS release and a lowercase environment name.";
    elements.rhisPlanValidation.hidden = false;
    return;
  }
  const sharedValues = {};
  for (const field of catalog.environment_fields || []) {
    const value = rhisPlanValue(field, `shared-${field.id}`);
    const message = validateRhisPlanValue(field, value);
    if (message) {
      elements.rhisPlanValidation.textContent = message;
      elements.rhisPlanValidation.hidden = false;
      return;
    }
    sharedValues[field.id] = value;
  }
  const componentValues = {};
  for (const item of items) {
    componentValues[item.id] = {};
    for (const field of [...(catalog.component_topology_fields || []), ...(item.configuration || [])]) {
      const value = rhisPlanValue(field, `${item.id}-${field.id}`);
      const message = validateRhisPlanValue(field, value);
      if (message) {
        elements.rhisPlanValidation.textContent = `${item.title}: ${message}`;
        elements.rhisPlanValidation.hidden = false;
        return;
      }
      componentValues[item.id][field.id] = value;
    }
  }
  const action = String(elements.rhisPlanFields.querySelector("[data-rhis-plan-action]:checked")?.value || "");
  const connections = Array.from(elements.rhisPlanFields.querySelectorAll("[data-rhis-connection]:checked")).map((control) => control.value);
  try {
    const saved = await api("/api/rhis-environments", {method: "POST", body: JSON.stringify({environment_name: environmentName, release_id: releaseId, requested_action: action, component_ids: items.map((item) => item.id), shared_values: sharedValues, component_values: componentValues, connections})});
    state.rhisRequestedAction = action;
    items.forEach((item) => { state.rhisCatalogPlans[item.id] = {values: componentValues[item.id], environment_name: environmentName, release_id: releaseId, saved: saved.id}; });
    elements.rhisPlanStatus.textContent = saved.reused ? "Existing environment reused" : "Environment file saved";
  } catch (error) {
    elements.rhisPlanValidation.textContent = error.message;
    elements.rhisPlanValidation.hidden = false;
    return;
  }
  if (typeof elements.rhisPlanDialog.close === "function") {
    elements.rhisPlanDialog.close();
  } else {
    elements.rhisPlanDialog.hidden = true;
  }
  if (state.payload?.scenario) {
    renderEsdCatalog(state.payload.scenario, state.payload.rhis_catalog, state.payload.scenario_approval || {});
  }
}

function renderEsdCatalog(scenario, catalog = {}, approval = {}) {
  if (!isEsdScenario(scenario)) return;
  const current = approval.current || state.scenarioApproval;
  const approved = current?.decision === "approved" && current?.scenario === "esd" && current?.boundary === "local";
  if (!approved) {
    elements.esdCatalogStatus.textContent = "Approval required";
    elements.esdCatalogMessage.textContent = "Approve the exact local RHIS scenario scope before viewing this non-executing catalog.";
    elements.esdCatalogGrid.innerHTML = `<article class="esd-catalog-empty"><h3>Catalog approval required</h3><p>This is a scoped, 24-hour local-only approval. It does not pull, run, install, or configure a container.</p></article>`;
    return;
  }
  elements.esdCatalogStatus.textContent = catalog.installed ? "Image ready" : "Planning catalog";
  elements.esdCatalogMessage.textContent = catalog.message || "RHIS release profiles are unavailable.";
  const items = catalog.items || [];
  const selected = new Set(state.rhisSelectedComponents.filter((id) => items.some((item) => item.id === id)));
  const selectedItems = items.filter((item) => selected.has(item.id));
  const missingDependencies = selectedItems.flatMap((item) => (item.dependencies || []).filter((dependency) => !selected.has(dependency)).map((dependency) => `${item.title} requires ${items.find((candidate) => candidate.id === dependency)?.title || dependency}`));
  const selectionMessage = !selectedItems.length
    ? "Select one or more systems. Related systems can be planned in one environment file."
    : missingDependencies.length
      ? `Select required systems before continuing: ${missingDependencies.join("; ")}.`
      : `${selectedItems.length} system${selectedItems.length === 1 ? "" : "s"} selected. The next step collects topology, nodes, network, DNS, account, Vault-reference, and connection planning values.`;
  const composer = `<section class="rhis-plan-composer" aria-labelledby="rhis-plan-composer-heading"><div><p class="eyebrow">One RHIS approval · multi-system plan</p><h3 id="rhis-plan-composer-heading">Choose systems to install or configure</h3><p class="muted">The scenario approval above covers this local planning session. It does not authorize a container pull, remote connection, credential lookup, or install.</p></div><div><button class="button primary" type="button" data-rhis-open-plan ${selectedItems.length && !missingDependencies.length ? "" : "disabled"}>Configure selected systems</button><p class="muted" data-rhis-selection-status>${escapeHtml(selectionMessage)}</p></div></section>`;
  elements.esdCatalogGrid.innerHTML = composer + items.map((item) => {
    const plan = state.rhisCatalogPlans[item.id];
    const itemId = escapeHtml(item.id);
    const configured = plan ? ` Prepared in ${plan.environment_name}.` : "";
    const releases = (catalog.releases || []).filter((release) => (item.release_ids || []).includes(release.id));
    const releaseSummary = releases.map((release) => `${release.label}: ${release.image_status}`).join(" · ");
    const dependencies = item.dependencies?.length ? `Requires: ${item.dependencies.map((dependency) => items.find((candidate) => candidate.id === dependency)?.title || dependency).join(", ")}.` : "No RHIS component dependency.";
    return `<article class="esd-catalog-item"><label class="rhis-component-selector"><input type="checkbox" data-rhis-component="${itemId}" ${selected.has(item.id) ? "checked" : ""}> <span>Include in this RHIS environment</span></label><p class="eyebrow">${escapeHtml(item.phase || "Planned phase")}</p><h3>${escapeHtml(item.title)}</h3><p>${escapeHtml(item.summary)}</p><p class="muted"><code>${escapeHtml(item.script)}</code><br>${escapeHtml(dependencies)}<br>${escapeHtml(releaseSummary)}${escapeHtml(configured)}</p></article>`;
  }).join("");
  elements.esdCatalogGrid.querySelectorAll("[data-rhis-component]").forEach((control) => control.addEventListener("change", () => {
    const componentId = control.dataset.rhisComponent;
    state.rhisSelectedComponents = control.checked
      ? [...new Set([...state.rhisSelectedComponents, componentId])]
      : state.rhisSelectedComponents.filter((id) => id !== componentId);
    renderEsdCatalog(scenario, catalog, approval);
  }));
  elements.esdCatalogGrid.querySelector("[data-rhis-open-plan]")?.addEventListener("click", () => openRhisPlan(selectedItems));
}

function renderScenario(scenario, catalog, approval) {
  renderEsdWorkspace(scenario, catalog, approval);
  renderEsdCatalog(scenario, catalog, approval);
  if (!scenario || isEsdScenario(scenario)) { elements.scenarioPanel.classList.add("hidden"); return; }
  elements.scenarioPanel.classList.remove("hidden");
  elements.scenarioHeading.textContent = scenario.name;
  elements.scenarioStatus.textContent = scenario.phase;
  elements.scenarioMessage.textContent = `${scenario.profile?.differentiator || "Local simulated design profile."} No RHIS connection, infrastructure, credentials, or Git changes were created.`;
  elements.scenarioCapabilities.innerHTML = (scenario.profile?.capabilities || []).map((capability) =>
    summaryCard("Planned capability", capability),
  ).join("") || '<p class="empty-state">No scenario capabilities are available.</p>';
  elements.scenarioLifecycle.innerHTML = (scenario.workspace?.lifecycle || []).map((step) =>
    summaryCard(step.label, step.state === "complete" ? "Complete" : "Blocked", step.state === "complete" ? "success" : "warning"),
  ).join("") || '<p class="empty-state">No lifecycle information is available.</p>';
  elements.scenarioReadiness.innerHTML = (scenario.workspace?.readiness || []).map((item) =>
    summaryCard(item.label, item.detail, item.state === "ready" ? "success" : "warning"),
  ).join("") || '<p class="empty-state">No readiness information is available.</p>';
}

function render(payload) {
  state.payload = payload;
  renderScenarioNavigation(payload.scenario);
  const rhisScenario = isEsdScenario(payload.scenario);
  const visibleServices = rhisScenario ? rhisRelevantServices(payload.services || []) : (payload.services || []);
  const visibleRoutes = rhisScenario ? rhisRelevantRoutes(payload.inventory.routes || []) : payload.inventory.routes;
  renderSummary(payload.inventory);
  renderEnterpriseStatus(payload);
  renderActivityTimeline(payload);
  renderRoleFocus();
  renderCapacity(payload.inventory);
  renderObservabilityWorkspace(payload.inventory, visibleServices, rhisScenario ? [] : (payload.grafana_services || []));
  renderBlueprints(payload.environment_blueprints);
  renderSecurityStatus(state.securityStatus);
  renderBlueprintBuilder(payload.environment_blueprint_profiles);
  renderWorkflow(payload.workflow);
  renderCategories(payload.addons);
  renderAddons(payload.addons);
  renderCapabilities(payload.capabilities);
  renderDemos(payload);
  renderWorkbooks();
  renderReadiness(payload);
  renderLogs(state.logs);
  renderRoutes(
    visibleRoutes, payload.inventory.fleet || [], payload.inventory.fleet_v2 || [],
    rhisScenario ? [] : [...(payload.gitea_services || []), ...(payload.grafana_services || [])],
  );
  renderServiceCatalog(visibleServices);
  renderNamespaces(payload.inventory.namespaces);
  renderMail(state.mail);
  renderOperation(payload.operation);
  renderAITriageAvailability(payload);
  renderScenario(payload.scenario, payload.rhis_catalog, payload.scenario_approval || {});
  const observation = payload.observation || {};
  const freshness = observation.fresh ? " (fresh probe)" : "";
  elements.lastUpdated.textContent = `Updated ${new Date().toLocaleTimeString()}${freshness}`;
}

async function refresh(fresh = false) {
  // Skip when a refresh is already in flight: aap-demo status --json can take
  // ~30s against a settling cluster, and overlapping fetches pile up server-side
  // and leave the UI showing an empty/stale payload (e.g. "Active routes: 0").
  if (state.restarting || state.refreshing) {
    return;
  }
  state.refreshing = true;
  elements.refreshButton.disabled = true;
  try {
    const payload = await api(fresh ? "/api/status?fresh=1" : "/api/status");
    state.mail = await api("/api/mail").catch(() => ({messages: []}));
    state.logs = await api("/api/logs").catch(() => ({records: [], scope: "Local log evidence is temporarily unavailable."}));
    state.securityStatus = await api("/api/security-status").catch(() => ({
      state: "unavailable",
      scope: "The saved public security status is temporarily unavailable.",
    }));
    clearAlert();
    render(payload);
  } catch (error) {
    if (state.payload?.observation?.fallback) {
      showAlert(`Live status is temporarily unavailable: ${error.message} Showing configured local state; workload health and routes will refresh automatically.`);
    } else {
      showAlert(error.message);
    }
  } finally {
    state.refreshing = false;
    elements.refreshButton.disabled = false;
  }
}

async function toggleAddon(addonId, action) {
  if (state.restarting) {
    return;
  }
  const localAiBootstrapEnable = addonId === "ollama" && action === "enable";
  if (state.payload?.observation?.fallback && !localAiBootstrapEnable) {
    showAlert("Live status is still recovering. Wait for it to refresh before changing an add-on.");
    return;
  }
  if (action === "disable") {
    const confirmed = window.confirm(
      addonId === "gitea"
        ? "Stop the Gitea VM? Repositories, NFS storage and credentials will be retained. CRC is not changed."
        : addonId === "grafana"
          ? "Stop the Grafana VM? Grafana data and credentials will be retained. CRC is not changed."
        : `Disable ${addonId}? Workloads will be removed, but retained data and credentials will be preserved where supported.`,
    );
    if (!confirmed) {
      return;
    }
  }
  if (addonId === "ollama" && action === "enable") {
    const confirmed = window.confirm(
      "Enable the owned local AI assistant for advisory triage? This may pull reviewed local-model artifacts into the local lab. " +
      "It does not use a hosted provider, accept an API key, send dashboard status automatically, run commands, or change a target.",
    );
    if (!confirmed) return;
  }
  const addon = state.payload?.addons.find((item) => item.id === addonId);
  const safety = addon?.safety || {};
  const safetyOptIn = action === "enable" && ["enable", "conditional"].includes(safety.confirmation);
  if (safetyOptIn) {
    const confirmed = window.confirm(
      `${safetyLabel(safety)} safety review for ${addon?.name || addonId}: ${safety.notice} ` +
      "Continue only with an approved lab scope, least-privilege access, and a tested recovery path.",
    );
    if (!confirmed) {
      return;
    }
  }
  const lightwellPrepareOptIn = addonId === "lightwell" && action === "prepare";
  if (lightwellPrepareOptIn) {
    const confirmed = window.confirm(
      "Prepare the managed local Lightwell lab? If no previously owned application host exists, this creates exactly one dedicated 4-GiB RHEL Fleet VM, then configures the owned Gitea/OpenFlake services and AAP records. " +
      "Generated credentials stay in the encrypted local Vault. It does not launch the application setup or CI/CD deployment jobs.",
    );
    if (!confirmed) {
      return;
    }
  }
  const edaDemoOptIn = addonId === "product-demo-eda" && action === "enable";
  if (edaDemoOptIn) {
    const confirmed = window.confirm(
      "Enable the guarded EDA demo after you have prepared its external event source? " +
      "This imports templates only; it will not create a broker, cloud resource, credential, event source, or rulebook activation.",
    );
    if (!confirmed) {
      return;
    }
  }
  const serviceNowDemoOptIn = addonId === "servicenow-ai-remediation" && action === "enable";
  if (serviceNowDemoOptIn) {
    const confirmed = window.confirm(
      "Prepare the guarded ServiceNow AI remediation package? This validates local prerequisites only. " +
      "It will not contact ServiceNow, invoke an LLM, push to Gitea, start EDA, launch a workflow, or change a host.",
    );
    if (!confirmed) {
      return;
    }
  }
  const windowsOperationsOptIn = addonId === "windows-operations-lab" && action === "enable";
  const rhelLeappOptIn = addonId === "rhel-leapp-upgrade" && action === "enable";
  if (rhelLeappOptIn) {
    const confirmed = window.confirm(
      "Prepare the RHEL Leapp asset pack? This validates local files only. " +
      "It will not contact a host, install Leapp, change content, run an upgrade, or reboot a system.",
    );
    if (!confirmed) {
      return;
    }
  }
  if (windowsOperationsOptIn) {
    const confirmed = window.confirm(
      "Prepare the Windows operations asset pack? This validates local files only. " +
      "It will not create an AAP project or credential, contact a Windows host, patch, reboot, or restart a service.",
    );
    if (!confirmed) {
      return;
    }
  }
  const winpeRecoveryOptIn = addonId === "windows-winpe-recovery" && action === "enable";
  if (winpeRecoveryOptIn) {
    const confirmed = window.confirm(
      "Prepare the WinPE recovery runbook? This validates local files only. " +
      "It will not generate or upload media, contact a provider, or change a VM or Windows host.",
    );
    if (!confirmed) {
      return;
    }
  }
  clearAlert();
  try {
    state.dismissedOperationId = null;
    if (state.dismissTimer) {
      clearTimeout(state.dismissTimer);
      state.dismissTimer = null;
    }
    const requestBody = lightwellPrepareOptIn
      ? {confirm_lightwell_prepare: true}
      : {
          confirm: action === "disable",
          confirm_safety: safetyOptIn,
          confirm_eda_prerequisites: edaDemoOptIn,
          confirm_servicenow_demo_prepare: serviceNowDemoOptIn,
          confirm_windows_operations_prepare: windowsOperationsOptIn,
          confirm_winpe_recovery_prepare: winpeRecoveryOptIn,
        };
    const operation = await api(`/api/addons/${encodeURIComponent(addonId)}/${action}`, {
      method: "POST",
      body: JSON.stringify(requestBody),
    });
    renderOperation(operation);
    startOperationPolling();
    await refresh();
  } catch (error) {
    showAlert(error.message);
  }
}

async function deployBlueprint(blueprintId, blueprint) {
  if (state.restarting || !blueprintId || !blueprint) return;
  const addonText = blueprint.optional_addons
    ? ` It will then enable ${blueprint.optional_addons} selected optional ${blueprint.optional_addons === 1 ? "add-on" : "add-ons"}.`
    : " No optional add-ons are selected.";
  const confirmed = window.confirm(
    `Deploy '${blueprint.name}'? This validates the saved local blueprint, then runs aap-demo create --${blueprint.create_profile} for ${blueprint.cluster_preset}.${addonText} ` +
    "This can create or change local lab resources. Confirm that the named approver reviewed the plan, capacity, prerequisites, and recovery path. Credentials remain in the encrypted Vault and are never entered here.",
  );
  if (!confirmed) return;
  clearAlert();
  try {
    state.dismissedOperationId = null;
    if (state.dismissTimer) {
      clearTimeout(state.dismissTimer);
      state.dismissTimer = null;
    }
    await api(`/api/environment-blueprints/${encodeURIComponent(blueprintId)}/deploy`, {
      method: "POST",
      body: JSON.stringify({confirm_deploy: true}),
    });
    await refresh();
    startOperationPolling();
  } catch (error) {
    showAlert(error.message);
  }
}

async function checkDemo(demoId) {
  if (state.restarting) {
    return;
  }
  clearAlert();
  try {
    state.dismissedOperationId = null;
    if (state.dismissTimer) {
      clearTimeout(state.dismissTimer);
      state.dismissTimer = null;
    }
    await api(`/api/demos/${encodeURIComponent(demoId)}/check`, {method: "POST", body: "{}"});
    await refresh();
    startOperationPolling();
  } catch (error) {
    showAlert(error.message);
  }
}

async function fleetPower(nodeIndex, action, button) {
  if (state.restarting) {
    return;
  }
  const label = {start: "Start", stop: "Stop", restart: "Restart"}[action] || action;
  if (action !== "start") {
    const confirmed = window.confirm(`${label} fleet node ${nodeIndex}?`);
    if (!confirmed) {
      return;
    }
  }
  clearAlert();
  const buttons = elements.routesList.querySelectorAll(`button[data-node="${nodeIndex}"]`);
  buttons.forEach((btn) => { btn.disabled = true; });
  try {
    await api(`/api/fleet/${encodeURIComponent(nodeIndex)}/power`, {
      method: "POST",
      body: JSON.stringify({action}),
    });
    await refresh();
  } catch (error) {
    showAlert(error.message);
    buttons.forEach((btn) => { btn.disabled = false; });
  }
}

async function restartDashboard() {
  if (state.restarting) {
    return;
  }
  state.restarting = true;
  elements.restartButton.disabled = true;
  elements.restartButton.textContent = "Restarting...";
  elements.refreshButton.disabled = true;
  showAlert("Restarting the dashboard only. CRC and AAP will keep running.");
  try {
    const previous = await api("/api/health");
    await api("/api/restart", {method: "POST", body: "{}"});
    const deadline = Date.now() + 30000;
    while (Date.now() < deadline) {
      await new Promise((resolve) => window.setTimeout(resolve, 500));
      try {
        const health = await api("/api/health", {signal: AbortSignal.timeout(2000)});
        if (health.instance !== previous.instance) {
          window.location.reload();
          return;
        }
      } catch {
        // The listener is briefly unavailable while the server replaces itself.
      }
    }
    throw new Error("Dashboard restart timed out. Check dashboard.log or run 'aap-demo dashboard --no-open'.");
  } catch (error) {
    showAlert(error.message);
    state.restarting = false;
    elements.restartButton.disabled = state.payload?.operation?.status === "running";
    elements.restartButton.textContent = "Restart dashboard";
    elements.refreshButton.disabled = false;
  }
}

function renderAITriageResponse(result) {
  const notice = result.input_redacted
    ? '<p class="ai-triage-redaction">Credential-like text was redacted before the model request.</p>'
    : "";
  elements.aiTriageResponse.innerHTML = `
    <div class="ai-triage-response-heading"><strong>${escapeHtml(result.provider)}</strong><span class="pill disabled">Advisory only · ${escapeHtml(result.model)}</span></div>
    ${notice}<pre>${escapeHtml(result.response)}</pre>
    <p class="muted">Review every recommendation before acting. The assistant did not run commands or verify this environment.</p>`;
  elements.aiTriageCopy.classList.remove("hidden");
}

function setAITriageBusy(busy, message = "") {
  state.aiTriageBusy = busy;
  elements.aiTriageClear.disabled = busy;
  elements.aiTriageProvider.disabled = busy;
  elements.aiTriageModel.disabled = busy;
  elements.aiTriageEndpoint.disabled = busy;
  elements.aiTriageConsent.disabled = busy;
  if (busy) {
    elements.aiTriageStatus.className = "pill degraded";
    elements.aiTriageStatus.textContent = "Generating advisory";
  } else {
    renderAITriageAvailability();
  }
  if (message) {
    elements.aiTriageResponse.innerHTML = `<p class="empty-state">${escapeHtml(message)}</p>`;
  }
}

function updateAITriageProvider() {
  const custom = elements.aiTriageProvider.value === "local-url";
  elements.aiTriageEndpointField.hidden = !custom;
  elements.aiTriageEndpoint.required = custom;
  renderAITriageAvailability();
}

async function submitAITriage(event) {
  event.preventDefault();
  if (state.aiTriageBusy) return;
  const prompt = elements.aiTriagePrompt.value.trim();
  if (!elements.aiTriageConsent.checked) {
    showAlert("Explicit opt-in is required before evidence is sent to a local model.");
    elements.aiTriageConsent.focus();
    return;
  }
  if (!prompt) {
    showAlert("Paste redacted evidence or a troubleshooting question before requesting triage.");
    elements.aiTriagePrompt.focus();
    return;
  }
  clearAlert();
  setAITriageBusy(true, "Sending only the pasted text to the selected local model…");
  try {
    const result = await api("/api/ai-triage", {
      method: "POST",
      body: JSON.stringify({
        consent: true,
        prompt,
        provider: elements.aiTriageProvider.value,
        model: elements.aiTriageModel.value.trim(),
        endpoint: elements.aiTriageEndpoint.value.trim(),
      }),
    });
    renderAITriageResponse(result);
  } catch (error) {
    elements.aiTriageResponse.innerHTML = `<p class="empty-state">No suggestion was generated: ${escapeHtml(error.message)}</p>`;
  } finally {
    setAITriageBusy(false);
  }
}

async function copyAITriageSuggestion() {
  const response = elements.aiTriageResponse.querySelector("pre")?.textContent || "";
  if (!response) return;
  try {
    if (!navigator.clipboard?.writeText) throw new Error("Clipboard access is unavailable");
    await navigator.clipboard.writeText(response);
    showAlert("Copied the advisory suggestion. Review it before running any command.");
  } catch (_) {
    showAlert("Clipboard access is unavailable. Copy the advisory directly from the console.");
  }
}

function clearAITriageConsole() {
  if (state.aiTriageBusy) return;
  elements.aiTriagePrompt.value = "";
  elements.aiTriageConsent.checked = false;
  elements.aiTriageResponse.innerHTML = '<p class="empty-state">No model request has been sent. Opt in, paste redacted evidence, and request advisory triage.</p>';
  elements.aiTriageCopy.classList.add("hidden");
  renderAITriageAvailability();
  elements.aiTriagePrompt.focus();
}

elements.viewMenu.querySelectorAll("button[data-view]").forEach((button) => {
  button.addEventListener("click", () => {
    const isAdvancedTool = elements.advancedTools?.contains?.(button);
    selectView(button.dataset.view);
    if (isAdvancedTool) collapseAdvancedTools({restoreFocus: true});
  });
});

elements.viewMenuSelect.addEventListener("change", () => selectView(elements.viewMenuSelect.value));

elements.advancedTools?.addEventListener("keydown", (event) => {
  if (event.key !== "Escape" || !elements.advancedTools.open) return;
  event.preventDefault();
  collapseAdvancedTools({restoreFocus: true});
});

elements.rhokpPanel?.querySelectorAll("button[data-rhokp-view]").forEach((button) => {
  button.addEventListener("click", () => selectView(button.dataset.rhokpView));
});

document.querySelectorAll("button[data-role]").forEach((button) => {
  button.addEventListener("click", () => {
    selectRole(button.dataset.role);
  });
});

elements.openBlueprintBuilder.addEventListener("click", () => selectView("platform-plans"));

function startOperationPolling() {
  if (state.polling) {
    clearInterval(state.polling);
  }
  state.polling = window.setInterval(async () => {
    try {
      const operation = await api("/api/operation");
      renderOperation(operation);
      if (operation.status !== "running") {
        clearInterval(state.polling);
        state.polling = null;
        await refresh();
      }
    } catch (error) {
      showAlert(error.message);
    }
  }, 2000);
}

async function initialize() {
  const requestedView = new URLSearchParams(window.location?.search || "").get("view");
  applyDashboardPreferences(readDashboardPreferences());
  selectView(requestedView || state.dashboardPreferences.homeView);
  // Workbooks and patch-lab guidance are local, static learning material. Render
  // them before any live-status request so a slow cluster probe cannot leave
  // the How To screen looking empty while the dashboard is loading.
  renderPatchLabs();
  renderWorkbooks();
  try {
    const session = await api("/api/session");
    state.sessionToken = session.token;
    await renderAddonCatalog();
    await renderBootstrapDashboard();
    const preferences = await api("/api/report-preferences");
    if (!preferences.configured) {
      const captureEnabled = window.confirm(
        "Set up the Local Capture Mailbox? It stores sanitized reports and project notifications only on this computer and never sends email externally.",
      );
      await api("/api/report-preferences", {
        method: "POST", body: JSON.stringify({capture_enabled: captureEnabled}),
      });
    }
    await refresh();
    if (state.payload?.operation?.status === "running") {
      startOperationPolling();
    }
    // RHIS uses a tighter read-only refresh cadence for infrastructure status.
    // Other workspaces retain the calmer 45-second cadence. refresh() skips
    // overlapping collection, so a settling cluster cannot accumulate probes.
    window.setInterval(() => {
      const now = Date.now();
      const rhisActive = isEsdScenario(state.payload?.scenario);
      if (!state.polling && (rhisActive || now - state.lastBackgroundRefreshAt >= 45000)) {
        state.lastBackgroundRefreshAt = now;
        refresh();
      }
    }, 15000);
    window.setInterval(() => {
      if (state.activeView === "mail") {
        refreshLogs();
      }
    }, 5000);
  } catch (error) {
    showAlert(error.message);
  }
}

elements.refreshButton.addEventListener("click", () => refresh(true));
elements.dashboardDensity.addEventListener("change", saveDashboardPreferences);
elements.dashboardHomeView.addEventListener("change", saveDashboardPreferences);
elements.dashboardNavigationLayout.addEventListener("change", saveDashboardPreferences);
elements.dashboardPreferencesReset.addEventListener("click", resetDashboardPreferences);
elements.restartButton.addEventListener("click", restartDashboard);
elements.logsRefresh.addEventListener("click", () => refreshLogs(true));
elements.logsExport.addEventListener("click", exportVisibleLogs);
elements.observabilityRefresh.addEventListener("click", () => refresh(true));
elements.logsClear.addEventListener("click", clearDashboardLog);
elements.workflowLogs.addEventListener("click", openNotificationLogs);
elements.aiTriageProvider.addEventListener("change", updateAITriageProvider);
elements.aiTriageEnable.addEventListener("click", () => toggleAddon("ollama", "enable"));
elements.aiTriageDisable.addEventListener("click", () => toggleAddon("ollama", "disable"));
elements.aiTriageForm.addEventListener("submit", submitAITriage);
elements.aiTriageClear.addEventListener("click", clearAITriageConsole);
elements.aiTriageCopy.addEventListener("click", copyAITriageSuggestion);
elements.rhisPlanSave.addEventListener("click", saveRhisPlan);
elements.operationDismiss.addEventListener("click", () => {
  const operation = state.payload?.operation;
  if (operation) {
    state.dismissedOperationId = operation.id;
    renderOperation(operation);
  }
});
document.addEventListener("visibilitychange", () => {
  if (document.visibilityState === "visible") {
    refresh();
  }
});
window.addEventListener("focus", refresh);
updateAITriageProvider();
initialize();
