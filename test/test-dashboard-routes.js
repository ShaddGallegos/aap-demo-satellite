"use strict";

const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

const dashboardMarkup = fs.readFileSync(path.join(__dirname, "../dashboard/static/index.html"), "utf8");
const dashboardStyles = fs.readFileSync(path.join(__dirname, "../dashboard/static/app.css"), "utf8");
assert.match(dashboardMarkup, /<p id="brand-product" class="brand-product">Red Hat OpenDemo<\/p>/);
assert.match(dashboardMarkup, /Red Hat CoP Platform learning environment/);
assert.match(dashboardMarkup, /data-role="operator"/);
assert.match(dashboardMarkup, /id="role-switcher-status"/);
assert.match(dashboardMarkup, /Operator focus: review services, diagnostics, and notifications/);
assert.match(dashboardMarkup, /id="services-list"/);
assert.match(dashboardMarkup, /data-view="capabilities"/);
assert.match(dashboardMarkup, /data-view="install"/);
assert.match(dashboardMarkup, /id="advanced-tools"/);
assert.match(dashboardMarkup, /<summary>More tools<\/summary>/);
assert.match(dashboardMarkup, /Access and services/);
assert.match(dashboardMarkup, /Roles and tenant scope/);
assert.match(dashboardMarkup, /This dashboard does not grant access/);
assert.match(dashboardMarkup, /cross-product-rbac/);
assert.match(dashboardMarkup, /<select id="demo-menu"/);
assert.match(dashboardMarkup, /<select id="workbook-menu"/);
assert.match(dashboardMarkup, /<select id="patch-lab-menu"/);
assert.match(dashboardMarkup, /data-view="rhokp"/);
assert.match(dashboardMarkup, /id="rhokp-view"/);
assert.match(dashboardMarkup, /Content bundle not installed/);
assert.match(dashboardMarkup, /This page never downloads, imports, or displays external Red Hat content on its own/);
assert.match(dashboardMarkup, /id="dashboard-preferences"/);
assert.match(dashboardMarkup, /id="dashboard-navigation-layout"/);
assert.match(dashboardMarkup, /Section selector/);
assert.match(dashboardMarkup, /id="view-menu-select"/);
assert.match(dashboardMarkup, /Plan and learn/);
assert.match(dashboardMarkup, /Operate and review/);
assert.match(dashboardMarkup, /Saved only in this browser/);
assert.match(dashboardMarkup, /id="esd-overview-panel"/);
assert.match(dashboardMarkup, /id="esd-catalog-grid"/);
assert.match(dashboardMarkup, /id="rhis-plan-dialog"/);
assert.match(dashboardMarkup, /Save environment file/);
assert.match(dashboardMarkup, /id="enterprise-status"/);
assert.match(dashboardMarkup, /id="activity-timeline"/);
assert.match(dashboardMarkup, /id="ai-triage-enable"/);
assert.match(dashboardMarkup, /id="ai-triage-disable"/);
assert.match(dashboardStyles, /\.esd-catalog-item/);
assert.match(dashboardStyles, /\.rhis-button-group/);
assert.match(dashboardStyles, /\.rhis-choice-button\[aria-pressed="true"\]/);
assert.match(dashboardStyles, /\.rhis-plan-dialog/);
assert.match(dashboardStyles, /\.enterprise-status/);
assert.match(dashboardStyles, /\.activity-timeline/);
assert.match(dashboardStyles, /\.ai-triage-lifecycle/);
assert.match(fs.readFileSync(path.join(__dirname, "../dashboard/static/app.js"), "utf8"), /localAiBootstrapEnable/);
assert.match(fs.readFileSync(path.join(__dirname, "../dashboard/static/app.js"), "utf8"), /renderOperation\(operation\);/);
assert.match(dashboardStyles, /esd-approval-pulse/);
assert.match(dashboardStyles, /prefers-reduced-motion: reduce/);
assert.match(dashboardMarkup, /design-tokens\.css/);
assert.match(dashboardMarkup, /class="skip-link" href="#main-content"/);
assert.match(dashboardMarkup, /<main id="main-content" tabindex="-1">/);
assert.match(dashboardStyles, /--red: #ee0000/);
assert.match(dashboardStyles, /font-family: "Red Hat Text"/);
assert.match(dashboardStyles, /button:focus-visible/);
assert.match(dashboardStyles, /\.skip-link:focus/);
assert.match(dashboardStyles, /\.topbar-actions > \.button,[\s\S]*min-block-size: 2\.75rem/);
assert.match(dashboardStyles, /\.addon-card,[\s\S]*\.capability-card \{[\s\S]*height: auto;/);
assert.match(dashboardStyles, /\.capability-content \{[\s\S]*overflow: visible;/);
assert.match(dashboardStyles, /Operational data frequently contains long route names/);
assert.match(dashboardStyles, /\.service-item > span:first-child/);
assert.match(dashboardStyles, /body\.esd-dashboard/);
assert.match(dashboardStyles, /\.advanced-tools-menu/);
assert.match(dashboardStyles, /\.advanced-tools summary:hover/);
assert.match(dashboardStyles, /\.view-menu \{[\s\S]*flex-wrap: wrap;[\s\S]*overflow: visible;/);
assert.match(dashboardStyles, /@media \(max-width: 680px\)[\s\S]*\.advanced-tools-menu \{[\s\S]*right: auto;[\s\S]*left: 0;/);
assert.match(dashboardStyles, /\.scenario-dashboard \.role-switcher/);
assert.match(dashboardStyles, /\.access-role-grid \{[\s\S]*grid-template-columns: repeat\(auto-fit, minmax\(14rem, 1fr\)\);/);
assert.match(dashboardStyles, /\.selection-control \{[\s\S]*width: min\(100%, 28rem\);/);
assert.match(dashboardStyles, /\.selection-control select \{[\s\S]*width: 100%;[\s\S]*min-width: 0;/);
assert.match(dashboardStyles, /#category-filter \{[\s\S]*overflow-x: auto;/);
assert.match(dashboardStyles, /\.dashboard-preferences-menu \{[\s\S]*z-index: 50;/);
assert.match(dashboardStyles, /\.advanced-tools-menu \{[\s\S]*z-index: 50;/);
assert.match(dashboardStyles, /\.dashboard-preferences-menu \{[\s\S]*max-block-size: min\(32rem, calc\(100vh - 2rem\)\);[\s\S]*overflow-y: auto;/);
assert.match(dashboardStyles, /\.advanced-tools-menu \{[\s\S]*max-block-size: min\(32rem, calc\(100vh - 2rem\)\);[\s\S]*overflow-y: auto;/);
assert.match(dashboardStyles, /body\.section-selector-navigation \.view-menu-group,[\s\S]*\.advanced-tools \{[\s\S]*display: none;/);
assert.match(dashboardStyles, /body\.compact-density \.panel/);
assert.match(dashboardStyles, /\.rhokp-grid \{[\s\S]*minmax\(min\(100%, 16rem\), 1fr\)/);
assert.match(dashboardStyles, /\.route-row a \{[\s\S]*overflow-wrap: anywhere;[\s\S]*white-space: normal;/);
assert.match(dashboardStyles, /\.view-menu \{[\s\S]*flex-wrap: wrap;[\s\S]*overflow-x: visible;/);
assert.match(dashboardStyles, /\.role-switcher \{[\s\S]*grid-template-columns: repeat\(3, minmax\(0, 1fr\)\);/);
assert.match(dashboardStyles, /\.service-item \.pill \{[\s\S]*white-space: nowrap;/);
assert.match(fs.readFileSync(path.join(__dirname, "../dashboard/static/app.js"), "utf8"), /function collapseAdvancedTools/);
assert.match(fs.readFileSync(path.join(__dirname, "../dashboard/static/app.js"), "utf8"), /event\.key !== "Escape"/);
console.log("PASS: dashboard applies local Red Hat/PatternFly-style tokens without external assets");

const elements = new Map();
function element() {
  return {
    innerHTML: "",
    addEventListener() {},
    querySelectorAll() { return []; },
    querySelector() { return element(); },
    classList: {toggle() {}, add() {}, remove() {}},
  };
}
const viewPanels = ["overview", "demos", "howto", "rhokp", "readiness", "logs", "addons", "access", "mail"].map((name) => ({
  dataset: {viewPanel: name}, hidden: name !== "overview",
}));
const document = {
  body: element(),
  querySelector(selector) {
    if (!elements.has(selector)) {
      elements.set(selector, element());
    }
    return elements.get(selector);
  },
  querySelectorAll(selector) {
    return selector === "[data-view-panel]" ? viewPanels : [];
  },
  addEventListener() {},
};
const context = vm.createContext({
  document,
  window: {addEventListener() {}},
  URLSearchParams,
  fetch: () => new Promise(() => {}),
});
vm.runInContext(fs.readFileSync(path.join(__dirname, "../dashboard/static/app.js"), "utf8"), context);

assert.deepEqual(
  JSON.parse(vm.runInContext("JSON.stringify(scenarioNavigationProfile({id: 'esd'}))", context)),
  {primary: ["overview", "install", "rhokp", "observability", "mail"], advanced: []},
);
assert.deepEqual(
  JSON.parse(vm.runInContext("JSON.stringify(scenarioNavigationProfile({id: 'poc'}))", context)),
  {
    primary: ["overview", "platform-plans", "howto", "rhokp", "readiness", "observability", "access", "mail"],
    advanced: ["demos", "patch-labs", "addons", "capabilities"],
  },
);
context.renderScenarioNavigation({id: "esd"});
assert.equal(elements.get("#advanced-tools").hidden, true);
assert.deepEqual(
  JSON.parse(vm.runInContext("JSON.stringify([...state.visibleViews])", context)),
  ["overview", "install", "rhokp", "observability", "mail"],
);
vm.runInContext(`state.payload = {
  scenario: {
    id: "poc",
    phase: "synthetic-fixture",
    workspace: {readiness: [{label: "Target adapter", state: "blocked", detail: "No target action is available."}]}
  },
  observation: {collected_at: "2026-12-21T18:30:00Z"}
};`, context);
context.renderRoleFocus();
assert.equal(elements.get("#role-focus-heading").textContent, "Operator workspace");
assert.match(elements.get("#role-focus-message").textContent, /Blocker: Target adapter/);
assert.match(elements.get("#role-focus-actions").innerHTML, /Review the plan/);
context.renderScenarioNavigation({id: "poc"});
context.selectRole("learner");
assert.equal(vm.runInContext("state.activeRole", context), "learner");
assert.equal(elements.get("#role-focus-heading").textContent, "Learning workspace");
assert.match(elements.get("#role-switcher-status").textContent, /Guidance, readiness, and demos/);
assert.equal(vm.runInContext("state.activeView", context), "howto");
context.renderScenarioNavigation(null);
console.log("PASS: scenario navigation exposes focused primary tasks and an advanced-tools disclosure");

context.window.localStorage = {getItem: () => JSON.stringify({density: "compact", homeView: "observability", navigationLayout: "selector"})};
assert.deepEqual(JSON.parse(vm.runInContext("JSON.stringify(readDashboardPreferences())", context)), {density: "compact", homeView: "observability", navigationLayout: "selector"});
context.applyDashboardPreferences({density: "compact", homeView: "overview", navigationLayout: "selector"});
assert.equal(elements.get("#dashboard-density").value, "compact");
assert.equal(elements.get("#dashboard-home-view").value, "overview");
assert.equal(elements.get("#dashboard-navigation-layout").value, "selector");

context.renderWorkbooks();
assert.match(elements.get("#workbook-menu").innerHTML, /<option value="demo-maps"/);
assert.equal(elements.get("#workbook-menu").value, "getting-started");
context.renderPatchLabs();
assert.match(elements.get("#patch-lab-menu").innerHTML, /<option value="rhel-leapp"/);
assert.equal(elements.get("#patch-lab-menu").value, "windows");

const esdCatalog = {
  installed: false,
  image: "",
  message: "Fixture catalog",
  releases: [{id: "aap-2-6", label: "RHIS inventory / AAP 2.6", image_status: "digest required"}],
  items: [{
    id: "aap-controller", title: "AAP controller", script: "build_aap_controller.sh", summary: "Fixture",
    phase: "4 — Automation", dependencies: ["identity"], release_ids: ["aap-2-6"],
    configuration: [{
      id: "topology", label: "Controller topology", type: "select", default: "single-node",
      options: [{value: "single-node", label: "Single node"}],
    }],
  }],
};
const esdApproval = {schema: {roadmap_id: "RM-AUTO-01"}, current: null};
vm.runInContext(`state.payload = {
  inventory: {
    cluster: {state: "running", name: "RHIS local control plane"},
    pods: [{phase: "Running", ready_containers: 1, total_containers: 1}],
    routes: [{admitted: true}], fleet: [], fleet_v2: []
  },
  services: [{id: "route-aap-controller", name: "AAP controller", state: "healthy", detail: "Observed route", source: "Route: aap", node: "OpenShift"}],
  rhis_environments: []
};`, context);
context.renderScenario({id: "esd"}, esdCatalog, esdApproval);
assert.match(elements.get("#esd-catalog-grid").innerHTML, /Catalog approval required/);
context.renderScenario({id: "esd"}, esdCatalog, {
  schema: {roadmap_id: "RM-AUTO-01"},
  current: {decision: "approved", scenario: "esd", boundary: "local", expires_at: "2026-12-19T00:00:00Z"},
});
assert.match(elements.get("#esd-catalog-grid").innerHTML, /AAP controller/);
assert.match(elements.get("#esd-catalog-grid").innerHTML, /One RHIS approval · multi-system plan/);
assert.match(elements.get("#esd-catalog-grid").innerHTML, /Configure selected systems/);
assert.match(elements.get("#esd-catalog-grid").innerHTML, /data-rhis-component="aap-controller"/);
assert.match(elements.get("#esd-catalog-grid").innerHTML, /RHIS inventory \/ AAP 2\.6/);
assert.doesNotMatch(elements.get("#esd-catalog-grid").innerHTML, /Approval decision for/);
const rhisCatalogRenderer = fs.readFileSync(path.join(__dirname, "../dashboard/static/app.js"), "utf8")
  .slice(
    fs.readFileSync(path.join(__dirname, "../dashboard/static/app.js"), "utf8").indexOf("function renderEsdCatalog"),
    fs.readFileSync(path.join(__dirname, "../dashboard/static/app.js"), "utf8").indexOf("function renderScenario"),
  );
assert.doesNotMatch(rhisCatalogRenderer, /type="radio"/);
assert.match(elements.get("#esd-overview-grid").innerHTML, /Deployment lifecycle/);
assert.match(elements.get("#esd-overview-grid").innerHTML, /Control-plane pods/);
assert.match(elements.get("#rhis-system-grid").innerHTML, /AAP controller/);
assert.match(elements.get("#rhis-system-grid").innerHTML, /Observed/);
assert.match(elements.get("#rhis-node-grid").innerHTML, /No deployed RHIS nodes or remote targets are registered/);
context.renderEnterpriseStatus({
  scenario: {name: "Fixture RHIS"},
  inventory: {cluster: {state: "running"}},
  operation: {status: "idle"},
});
assert.match(elements.get("#enterprise-status").innerHTML, /Fixture RHIS/);
assert.match(elements.get("#enterprise-status").innerHTML, /Local-only/);
context.renderActivityTimeline({
  scenario: {name: "Fixture RHIS", phase: "design"},
  observation: {collected_at: "2026-12-19T00:00:00Z"},
  operation: {status: "idle"},
});
assert.match(elements.get("#activity-timeline").innerHTML, /Scenario selected/);
vm.runInContext('state.payload = {addons: [{id: "ollama", enabled: false}], operation: {status: "idle"}};', context);
elements.get("#ai-triage-provider").value = "project";
context.renderAITriageAvailability();
assert.equal(elements.get("#ai-triage-enable").hidden, false);
assert.equal(elements.get("#ai-triage-disable").hidden, true);
assert.equal(elements.get("#ai-triage-submit").disabled, true);
assert.deepEqual(
  JSON.parse(vm.runInContext(`JSON.stringify(rhisRelevantServices([
    {id: "local-cluster", name: "Local OpenShift cluster", category: "Platform"},
    {id: "addon-lightwell", name: "Lightwell", category: "Add-on"},
    {id: "fleet-1", name: "Managed host", category: "Fleet node"}
  ]).map((service) => service.id))`, context)),
  ["local-cluster", "fleet-1"],
);
context.openRhisPlan([esdCatalog.items[0]]);
assert.match(elements.get("#rhis-plan-fields").innerHTML, /Controller topology/);
assert.match(fs.readFileSync(path.join(__dirname, "../dashboard/static/app.js"), "utf8"), /"\/api\/rhis-environments"/);
assert.match(vm.runInContext(`rhisPlanFieldMarkup({id: "target", label: "Target", type: "radio", default: "virtual", options: [{value: "virtual", label: "Virtual"}]}, "virtual")`, context), /type="radio"/);
assert.match(vm.runInContext(`rhisPlanFieldMarkup({id: "services", label: "Services", type: "multiselect", default: ["content"], options: [{value: "content", label: "Content"}]}, ["content"])`, context), /type="checkbox"/);
console.log("PASS: RHIS catalog requires a scoped local approval and remains non-executing");

context.renderScenario({
  id: "poc",
  name: "Prove acceptance criteria",
  phase: "design",
  profile: {differentiator: "Measures a disposable evaluation", capabilities: ["Acceptance tracker"]},
  workspace: {
    lifecycle: [{label: "Plan", state: "complete"}, {label: "Run", state: "blocked"}],
    readiness: [{label: "External action adapter", state: "blocked", detail: "No target action is available."}],
  },
}, {}, {});
assert.match(elements.get("#scenario-capabilities").innerHTML, /Acceptance tracker/);
assert.match(elements.get("#scenario-lifecycle").innerHTML, /Complete/);
assert.match(elements.get("#scenario-readiness").innerHTML, /External action adapter/);
console.log("PASS: non-ESD scenarios render distinct capabilities, lifecycle, and readiness");

const routes = [
  {namespace: "openshift-console", name: "console", url: "https://console-openshift-console.apps-crc.testing", admitted: true},
  {namespace: "openshift-authentication", name: "oauth-openshift", url: "https://oauth-openshift.apps-crc.testing", admitted: true},
  {namespace: "aap-operator", name: "aap", url: "https://aap.example.test", admitted: true},
  {namespace: "satellite-lab", name: "satellite", url: "https://satellite.demo.lab", admitted: true, external: true},
];
context.renderRoutes(routes);
const html = elements.get("#routes-list").innerHTML;
assert.match(html, /href="https:\/\/console-openshift-console\.apps-crc\.testing"/);
assert.match(html, /https:\/\/aap\.example\.test/);
assert.match(html, /href="https:\/\/satellite\.demo\.lab"/);
assert.doesNotMatch(html, /oauth-openshift/);
context.renderRoutes([routes[1]]);
assert.match(elements.get("#routes-list").innerHTML, /No application routes found/);
console.log("PASS: dashboard links to the console and excludes the OAuth endpoint");
context.renderRoutes([], [], [], [
  {name: "Gitea <local>", url: "https://192.168.122.55:3000"},
  {name: "Local Grafana · Fedora 45 VM", url: "https://192.168.122.56:3000"},
]);
assert.match(elements.get("#routes-list").innerHTML, /Open Gitea/);
assert.match(elements.get("#routes-list").innerHTML, /Open Grafana/);
assert.match(elements.get("#routes-list").innerHTML, /Gitea &lt;local&gt;/);
assert.doesNotMatch(elements.get("#routes-list").innerHTML, /Admitted|No application routes/);
context.renderAddons([{id: "gitea", name: "Local Gitea VM", category: "Infrastructure",
  enabled: false, state: "disabled", description: "NFS"}]);
assert.match(elements.get("#addon-grid").innerHTML, /Install \/ start VM/);
context.renderAddons([{id: "gitea", name: "Local Gitea VM", category: "Infrastructure",
  enabled: true, state: "enabled", description: "NFS"}]);
assert.match(elements.get("#addon-grid").innerHTML, /Stop VM \(retain data\)/);
assert.match(elements.get("#addon-grid").innerHTML, /Source-control guidance/);
context.renderAddons([{id: "grafana", name: "Local Grafana VM", category: "Observability",
  enabled: true, state: "enabled", description: "Telemetry"}]);
assert.match(elements.get("#addon-grid").innerHTML, /Stop VM \(retain data\)/);
assert.match(elements.get("#addon-grid").innerHTML, /Observability guidance/);
assert.match(elements.get("#addon-grid").innerHTML, /Grafana starts without a data source/);
context.renderAddons([{id: "servicenow-ai-remediation", name: "ServiceNow AI Remediation", category: "Demo content",
  enabled: false, state: "disabled", description: "Fixture"}]);
assert.match(elements.get("#addon-grid").innerHTML, /ServiceNow demo guidance/);
assert.match(elements.get("#addon-grid").innerHTML, /Preparation is local-only/);
vm.runInContext('state.payload = {workflow: {workflow: "full-demo", status: "running"}};', context);
context.renderObservabilityWorkspace({pods: [], routes: [], fleet: [], fleet_v2: []}, [{
  id: "grafana", name: "Local Grafana", category: "Platform", state: "healthy",
  detail: "Native observability console", source: "Add-on", node: "Fedora 45 VM",
}], [{name: "Local Grafana", url: "https://192.168.122.56:3000"}]);
assert.match(elements.get("#observability-summary-grid").innerHTML, /Grafana/);
assert.equal(elements.get("#observability-grafana").href, "https://192.168.122.56:3000");
context.renderServiceCatalog([{
  id: "route-aap-operator-aap", name: "AAP", category: "OpenShift route", state: "healthy",
  detail: "aap-operator / admitted", source: "Route: aap-operator/aap", node: "OpenShift cluster",
  url: "https://aap.example.test",
}]);
assert.match(elements.get("#services-list").innerHTML, /AAP/);
assert.match(elements.get("#service-detail").innerHTML, /Source node/);
assert.match(elements.get("#service-detail").innerHTML, /View related local events/);
context.selectRole("operator");
context.renderRoleFocus();
assert.equal(elements.get("#role-focus-heading").textContent, "Operator workspace");
context.renderCapabilities([{id: "ao-eap", name: "Ao Eap", category: "Additional capability", maturity: "preview", summary: "Fixture", notice: "Review first.", dashboard_action: false}]);
assert.match(elements.get("#capabilities-list").innerHTML, /Read-only/);
assert.match(elements.get("#capabilities-list").innerHTML, /Dashboard controls require explicit review/);
context.renderCapabilities([{id: "pqc-readiness", name: "PQC Readiness", category: "Security", maturity: "guarded", summary: "Fixture", notice: "Review first.", dashboard_action: true}, {id: "lightwell", name: "Lightwell", category: "Demo content", maturity: "guarded", summary: "Fixture", notice: "Review first.", dashboard_action: true}]);
assert.match(elements.get("#capabilities-list").innerHTML, /PQC readiness guidance/);
assert.match(elements.get("#capabilities-list").innerHTML, /Open PQC workbook/);
assert.match(elements.get("#capabilities-list").innerHTML, /Learning guidance/);
assert.match(elements.get("#capabilities-list").innerHTML, /Open Lightwell workbook/);
console.log("PASS: dashboard places bounded Grafana, PQC, Gitea, Lightwell, and ServiceNow guidance with its feature context");
const blueprintProfiles = [{
  id: "local-lightwell", title: "Local Lightwell learning lab", description: "Fixture",
  name: "local-lightwell-sno", plan_description: "Fixture plan", create_profile: "lightwell",
  optional_addons: ["openshift-delivery", "openshift-security"],
}];
const importedBlueprint = vm.runInContext(`importedBlueprintDraft(JSON.stringify({
  schema_version: 1, kind: "aap-demo-dashboard-blueprint", profile: "local-lightwell",
  name: "Imported plan", description: "A reviewed plan", cluster_preset: "openshift",
  optional_addons: ["openshift-delivery"],
  ownership: {customer_id: "customer-42", operator: "Demo Operator", approval_contact: "Approver", cost_center: "Training"},
  credential_refs: {token: "ignored"}
}), ${JSON.stringify(blueprintProfiles)})`, context);
assert.equal(importedBlueprint.name, "Imported plan");
assert.equal(JSON.stringify(importedBlueprint.optional_addons), JSON.stringify(["openshift-delivery"]));
const portableBlueprint = vm.runInContext(`blueprintPortableDocument(${JSON.stringify(importedBlueprint)})`, context);
assert.equal(portableBlueprint.kind, "aap-demo-dashboard-blueprint");
assert.equal(Object.hasOwn(portableBlueprint, "credential_refs"), false);
context.renderBlueprintBuilder(blueprintProfiles);
const blueprintBuilderHtml = elements.get("#blueprint-builder").innerHTML;
assert.match(blueprintBuilderHtml, /Foundation <span>\(choose one\)<\/span>/);
assert.match(blueprintBuilderHtml, /data-blueprint-profile="local-lightwell" aria-pressed="true"/);
assert.match(blueprintBuilderHtml, /data-blueprint-preset="openshift" aria-pressed="true"/);
assert.doesNotMatch(blueprintBuilderHtml, /type="radio"/);
assert.match(blueprintBuilderHtml, /type="checkbox"/);
assert.match(blueprintBuilderHtml, /Download blueprint/);
assert.match(blueprintBuilderHtml, /data-blueprint-import/);
assert.match(blueprintBuilderHtml, /aap-demo create --lightwell --sno/);
assert.throws(() => vm.runInContext(`importedBlueprintDraft(JSON.stringify({
  profile: "local-lightwell", name: "Bad plan", description: "Fixture", cluster_preset: "openshift",
  optional_addons: ["unreviewed-addon"], ownership: {customer_id: "customer", operator: "operator", approval_contact: "approver", cost_center: "training"}
}), ${JSON.stringify(blueprintProfiles)})`, context), /unavailable optional capability/);
console.log("PASS: blueprint import/export preserves only reviewed non-secret planning fields");
const demoPayload = {
  addons: [
    {id: "lightwell", name: "Lightwell CI/CD", category: "Demo content",
      description: "Fixture", state: "enabled", enabled: true},
    {id: "product-demo-satellite", name: "Satellite Demo", category: "Demo content",
      description: "Fixture", state: "enabled", enabled: true},
  ],
  inventory: {routes},
  lightwell_services: [{name: "Gitea CI <fixture>", url: "https://git.example.test"}],
  operation: {status: "idle"},
};
context.renderDemos(demoPayload);
let demoHtml = elements.get("#demo-content").innerHTML;
assert.match(demoHtml, /href="https:\/\/git.example.test"/);
assert.match(demoHtml, /Gitea CI &lt;fixture&gt;/);
assert.match(demoHtml, /does not prove runtime health/);
assert.match(demoHtml, /Check integrations \(read-only\)/);
assert.match(demoHtml, /Prepare managed local lab/);
assert.match(demoHtml, /opens a demo PR for manual review and merge/);
assert.doesNotMatch(demoHtml, /Admitted|data-launch/);
context.selectView("demos");
assert.deepEqual(viewPanels.map((panel) => panel.hidden), [true, false, true, true, true, true, true, true, true]);
context.selectView("howto");
assert.deepEqual(viewPanels.map((panel) => panel.hidden), [true, true, false, true, true, true, true, true, true]);
context.selectView("rhokp");
assert.deepEqual(viewPanels.map((panel) => panel.hidden), [true, true, true, false, true, true, true, true, true]);
context.renderWorkbooks();
const workbookHtml = elements.get("#workbook-content").innerHTML;
assert.match(elements.get("#workbook-menu").innerHTML, /1\. Demo system maps.*2\. Start here: verify the learning lab.*7\. RHEL Leapp.*8\. Windows operations.*9\. Windows recovery.*10\. Infrastructure template/s);
assert.match(workbookHtml, /Line-by-line how to/);
assert.match(workbookHtml, /Scenario architecture and flow/);
assert.match(workbookHtml, /Dashboard → redacted local status and integration evidence/);
assert.match(workbookHtml, /Caveats and notes/);
assert.match(workbookHtml, /encrypted Vault/);
assert.match(workbookHtml, /Goal/);
assert.match(workbookHtml, /Before you start/);
assert.match(workbookHtml, /Success checkpoints/);
assert.match(workbookHtml, /If you are blocked/);
assert.match(workbookHtml, /Safe stop point/);
assert.match(workbookHtml, /data-workbook-view="readiness"/);
console.log("PASS: dashboard provides safe How To workbooks with ordered guidance and caveats");
for (const workbookId of [
  "product-demos", "lightwell", "event-driven", "satellite", "rhel-leapp",
  "windows-operations", "windows-winpe", "infrastructure", "pqc-readiness",
]) {
  vm.runInContext(`state.activeWorkbook = ${JSON.stringify(workbookId)}; renderWorkbooks();`, context);
  assert.match(elements.get("#workbook-content").innerHTML, /Scenario architecture and flow/);
}
console.log("PASS: every demo scenario workbook includes its controlled architecture flow");
vm.runInContext('state.activeWorkbook = "rhel-leapp"; renderWorkbooks();', context);
const leappWorkbookHtml = elements.get("#workbook-content").innerHTML;
assert.match(leappWorkbookHtml, /protected Leapp report/);
assert.match(leappWorkbookHtml, /one host \/ one consecutive upgrade hop/);
assert.match(leappWorkbookHtml, /data-workbook-view="patch-labs"/);
vm.runInContext('state.activeWorkbook = "demo-maps"; renderWorkbooks();', context);
const mapHtml = elements.get("#workbook-content").innerHTML;
assert.match(mapHtml, /Lightwell CI\/CD simulation/);
assert.match(mapHtml, /ServiceNow-approved AI recovery demo/);
assert.match(mapHtml, /architectural learning aids/);
assert.match(mapHtml, /do not certify/);
vm.runInContext('state.activeWorkbook = "glossary"; renderWorkbooks();', context);
const glossaryHtml = elements.get("#workbook-content").innerHTML;
assert.match(glossaryHtml, /Automation Controller/);
assert.match(glossaryHtml, /What it does here/);
assert.match(glossaryHtml, /Credential Vault/);
assert.match(glossaryHtml, /Exit status and workflow outcome/);
assert.match(glossaryHtml, /DNF check-update/);
console.log("PASS: dashboard provides demo connection maps and a plain-language glossary");
vm.runInContext('state.activeWorkbook = "pqc-readiness"; renderWorkbooks();', context);
const pqcWorkbookHtml = elements.get("#workbook-content").innerHTML;
assert.match(pqcWorkbookHtml, /PQC readiness/);
assert.match(pqcWorkbookHtml, /remediation-review/);
assert.match(pqcWorkbookHtml, /never changes cryptography/);
assert.match(pqcWorkbookHtml, /read-only PQC discovery/);
console.log("PASS: dashboard provides a scoped PQC readiness workbook");
context.selectView("readiness");
assert.deepEqual(viewPanels.map((panel) => panel.hidden), [true, true, true, true, false, true, true, true, true]);
context.selectView("untrusted-command");
assert.deepEqual(viewPanels.map((panel) => panel.hidden), [true, true, true, true, false, true, true, true, true]);
context.renderLogs({
  scope: "Redacted local evidence only.",
  records: [
    {timestamp: "2026-12-04T00:00:00Z", source: "Cluster <fixture>", node: "worker-east-1", severity: "warning", message: "Pending workload"},
    {timestamp: "2026-12-04T00:00:01Z", source: "Operation", severity: "error", message: "Error while checking"},
    {timestamp: "2026-12-04T00:00:02Z", source: "Operation", severity: "failure", message: "Failed check"},
  ],
});
const logsHtml = elements.get("#logs-list").innerHTML;
assert.match(logsHtml, /log-entry warning/);
assert.match(logsHtml, /log-entry error/);
assert.match(logsHtml, /log-entry failure/);
assert.match(logsHtml, /Cluster &lt;fixture&gt;/);
assert.match(logsHtml, /Node: worker-east-1/);
assert.match(logsHtml, /Report-ready evidence/);
assert.match(logsHtml, /GitHub issue/);
assert.match(elements.get("#logs-summary").innerHTML, /data-log-severity="warning"[^>]*>1 warning/);
assert.match(elements.get("#logs-summary").innerHTML, /data-log-severity="error"[^>]*>1 error/);
assert.match(elements.get("#logs-summary").innerHTML, /data-log-severity="failure"[^>]*>1 failure/);
assert.match(elements.get("#logs-list").innerHTML, /aria-hidden="true">!<\/span> Warning/);
assert.match(elements.get("#logs-list").innerHTML, /aria-hidden="true">×<\/span> Error/);
vm.runInContext('state.logs = {records: [{timestamp: "2026-12-04T00:00:00Z", source: "Zulu", severity: "info", message: "One"}, {timestamp: "2026-12-04T00:00:02Z", source: "Alpha", severity: "failure", message: "Two"}]}; state.logSeverity = "all"; state.logSort = "severity"; renderLogs(state.logs);', context);
assert.match(elements.get("#logs-list").innerHTML, /Two[\s\S]*One/);
vm.runInContext('state.logSort = "source"; renderLogs(state.logs);', context);
assert.match(elements.get("#logs-list").innerHTML, /Alpha[\s\S]*Zulu/);
vm.runInContext('state.logs = {records: [{timestamp: "fixture", source: "Cluster", severity: "warning", message: "Pending"}, {timestamp: "fixture", source: "Operation", severity: "error", message: "Error"}]}; state.logSeverity = "warning"; renderLogs(state.logs);', context);
assert.match(elements.get("#logs-list").innerHTML, /Pending/);
assert.doesNotMatch(elements.get("#logs-list").innerHTML, /Error/);
context.selectView("mail");
assert.deepEqual(viewPanels.map((panel) => panel.hidden), [true, true, true, true, true, true, true, true, false]);
console.log("PASS: dashboard renders redacted local diagnostics with distinct warning, error, and failure states");
context.renderSecurityStatus({
  state: "review", version: "2.7", support_phase: "Full Support", last_updated: "2026-12-07T20:44:09Z",
  advisories: 3, new_open_cves: 2, image_findings: 0,
  scope: "Community release summary only; it is not an installed-image scan.",
  details_url: "https://github.com/lennysh/aap-security-status/blob/main/versions/2.7/README.md",
  official_guidance_url: "https://access.redhat.com/security/cve/",
});
assert.equal(elements.get("#security-status-badge").textContent, "Review updates");
assert.match(elements.get("#security-status-grid").innerHTML, /AAP advisories[\s\S]*3/);
assert.match(elements.get("#security-status-grid").innerHTML, /New open CVEs[\s\S]*2/);
assert.match(elements.get("#security-status-actions").innerHTML, /Open release details/);
assert.match(elements.get("#security-status-message").textContent, /not an installed-image scan/);
vm.runInContext(
  `state.payload = {
    inventory: {cluster: {state: "running", vm: {openshift_version: "4.19"}}},
    addons: [{id: "satellite", name: "Satellite", enabled: true, state: "running"}],
    services: [{id: "local-cluster", name: "Local cluster"}, {id: "addon-satellite", name: "Satellite"}]
  };
  renderSecurityStatus({state: "not_checked"});`,
  context,
);
assert.match(elements.get("#security-status-grid").innerHTML, /data-security-native-reviews/);
assert.match(elements.get("#security-status-components").innerHTML, /data-security-service="local-cluster"/);
assert.match(elements.get("#security-status-components").innerHTML, /data-security-service="addon-satellite"/);
vm.runInContext('openNativeSecurityReviews(securityComponentCoverage(state.payload, {state: "not_checked"}));', context);
assert.doesNotMatch(elements.get("#security-status-components").innerHTML, /Ansible Automation Platform/);
assert.match(elements.get("#security-status-components").innerHTML, /data-security-reviews-all/);
vm.runInContext('state.payload = null; state.securityReviewFilter = "all";', context);
context.renderSecurityStatus({state: "not_checked", version: "2.7", scope: "No public security summary has been requested."});
assert.equal(elements.get("#security-status-badge").textContent, "Not checked");
console.log("PASS: dashboard presents an explicit, non-invasive AAP security update review");
context.selectView("access");
assert.deepEqual(viewPanels.map((panel) => panel.hidden), [true, true, true, true, true, true, true, false, true]);
context.selectView("mail");
assert.deepEqual(viewPanels.map((panel) => panel.hidden), [true, true, true, true, true, true, true, true, false]);
context.renderWorkflow({workflow: "full-demo", status: "running", current_phase: {name: "setup-pah"}, completed_phases: 3, total_phases: 9, planned_total: 16, next_phases: ["product-demos", "satellite", "satellite-demo", "lightwell"]});
assert.match(elements.get("#workflow-grid").innerHTML, /setup-pah/);
assert.match(elements.get("#workflow-grid").innerHTML, /Satellite/);
assert.match(elements.get("#workflow-message").textContent, /Planned remaining phases/);
assert.equal(elements.get("#workflow-status").textContent, "running");
context.renderWorkflow(null);
assert.equal(elements.get("#workflow-status").textContent, "None");
context.renderWorkflow({workflow: "full-demo", status: "running", stale: true, current_phase: {name: "satellite"}, completed_phases: 8, total_phases: 9});
assert.equal(elements.get("#workflow-status").textContent, "interrupted");
assert.match(elements.get("#workflow-message").textContent, /No process was stopped or resumed/);
context.renderWorkflow({workflow: "full-demo", status: "recovered", recovered_phase: "satellite-demo", completed_phases: 13, total_phases: 18, next_phases: ["wiring", "lightwell"]});
assert.equal(elements.get("#workflow-status").textContent, "recovered");
assert.match(elements.get("#workflow-grid").innerHTML, /Recovered: satellite-demo/);
assert.match(elements.get("#workflow-message").textContent, /targeted retry repaired/);
context.renderWorkflow({workflow: "full-demo", status: "failed", failed_phase: "satellite-demo", finished: "2026-12-04T18:07:00Z", completed_phases: 3, total_phases: 9});
assert.equal(elements.get("#workflow-status").textContent, "failure recorded");
assert.match(elements.get("#workflow-message").textContent, /Open failure diagnostics/);
assert.match(elements.get("#workflow-grid").innerHTML, /Failed phase/);
assert.match(elements.get("#workflow-grid").innerHTML, /Satellite Demo/);
context.renderWorkflow({workflow: "full-demo", status: "succeeded", completed_phases: 12, total_phases: 15, deferred_work: [{phase: "satellite-demo", title: "Satellite Demo", addon: "product-demo-satellite", action: "enable", action_label: "Retry Satellite Demo", remediation: "Wait for AAP to be ready."}, {phase: "lightwell", title: "Lightwell", addon: "lightwell", action: "prepare", action_label: "Retry Lightwell preparation", remediation: "Review the retained terminal boundary.", requires_confirmation: true}]});
assert.match(elements.get("#deferred-work-list").innerHTML, /Retry Satellite Demo/);
assert.match(elements.get("#deferred-work-list").innerHTML, /separate confirmation/);
assert.match(elements.get("#workflow-message").textContent, /optional deferred phases/);
context.renderReadiness({
  inventory: {cluster: {state: "running"}, addons: ["configured", "missing-dependency", "degraded"]},
  observation: {collector: "fixture status", collected_at: "2026-11-28T00:00:00Z", fresh: true},
  addons: [
    {id: "configured", name: "Configured fixture", enabled: true, state: "enabled", active_dependencies: []},
    {id: "missing-dependency", name: "Blocked fixture", enabled: true, state: "enabled", active_dependencies: ["required-addon"]},
    {id: "degraded", name: "Degraded fixture", enabled: true, state: "degraded", active_dependencies: []},
    {id: "not-configured", name: "Not configured fixture", enabled: false, state: "disabled", active_dependencies: []},
  ],
});
const readinessHtml = elements.get("#readiness-list").innerHTML;
assert.match(elements.get("#readiness-observation").textContent, /fixture status at 2026-11-28T00:00:00Z\. .*Freshly collected\./);
assert.match(readinessHtml, /Ready/);
assert.match(readinessHtml, /Configured/);
assert.match(readinessHtml, /Blocked/);
assert.match(readinessHtml, /Needs attention/);
assert.match(readinessHtml, /Not configured/);
console.log("PASS: readiness distinguishes configured, blocked, and untested runtime state");
context.renderOperation({
  id: "integration-fixture", addon: "lightwell", action: "check", status: "failed",
  message: "lightwell check failed with exit code 1",
  output: JSON.stringify({
    schema_version: 1,
    observation: {collector: "aap-demo check-integrations"},
    summary: {pass: 2, fail: 1, disabled: 3, not_tested: 4},
  }),
});
assert.match(elements.get("#operation-message").textContent, /Read-only integration evidence: 2 passed, 1 failed, 3 disabled, 4 not tested\./);
console.log("PASS: dashboard summarizes structured read-only integration evidence");
demoPayload.addons[0].enabled = false;
context.renderDemos(demoPayload);
demoHtml = elements.get("#demo-content").innerHTML;
assert.match(demoHtml, /Configure demo/);
assert.match(demoHtml, /data-demo-check\s+disabled/);
demoPayload.addons = [demoPayload.addons[1]];
context.renderDemos(demoPayload);
assert.match(elements.get("#demo-content").innerHTML, /href="https:\/\/satellite\.demo\.lab"/);
assert.match(elements.get("#demo-content").innerHTML, /https:\/\/console\.redhat\.com/);
console.log("PASS: demo submenus, scoped buttons, escaping, and no implicit job launches");
context.renderMail({messages: [{id: "20261125T010203Z", subject: "AAP <report>", created: "fixture", text: "Recommended next command (read-only):\naap-demo preflight"}]});
assert.match(elements.get("#mail-list").innerHTML, /AAP &lt;report&gt;/);
assert.match(elements.get("#mail-actions").innerHTML, /Copy read-only next command/);
assert.match(elements.get("#mail-actions").innerHTML, /aap-demo preflight/);
assert.equal(vm.runInContext('recommendedMailCommand("Recommended next command (read-only):\\naap-demo steward scan")', context), "aap-demo steward scan");
assert.equal(vm.runInContext('recommendedMailCommand("Recommended next command (read-only):\\naap-demo trust-ca")', context), "");
context.renderMail({messages: []});
assert.match(elements.get("#mail-list").innerHTML, /No project notifications/);
assert.match(elements.get("#mail-content").textContent, /supported project notices/);
console.log("PASS: dashboard renders local project notifications as escaped text");

async function testSessionRecovery() {
  const calls = [];
  const responses = [
    {status: 403, ok: false, json: async () => ({error: "Invalid session token"})},
    {status: 200, ok: true, json: async () => ({token: "fresh-session-token"})},
    {status: 202, ok: true, json: async () => ({status: "accepted"})},
  ];
  context.fetch = async (path, options = {}) => {
    calls.push({path, options});
    return responses.shift();
  };
  const result = await vm.runInContext(`
    state.sessionToken = "stale-session-token";
    api("/api/addons/product-demo-infrastructure/enable", {
      method: "POST", body: "{}",
    });
  `, context);
  assert.deepEqual(result, {status: "accepted"});
  assert.deepEqual(calls.map((call) => call.path), [
    "/api/addons/product-demo-infrastructure/enable",
    "/api/session",
    "/api/addons/product-demo-infrastructure/enable",
  ]);
  assert.equal(calls[0].options.headers["X-AAP-Demo-Token"], "stale-session-token");
  assert.equal(calls[1].options.headers["X-AAP-Demo-Token"], undefined);
  assert.equal(calls[2].options.headers["X-AAP-Demo-Token"], "fresh-session-token");
}

testSessionRecovery().then(
  () => console.log("PASS: dashboard refreshes a stale session before retrying an action once"),
  (error) => { throw error; },
);
