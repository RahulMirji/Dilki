import { readFile } from "node:fs/promises";
import {
  test,
  expect,
  type APIRequestContext,
  type Page,
} from "@playwright/test";
import { inr } from "../../lib/operations";

interface Fixture {
  api_url: string;
  control_url: string;
  control_key: string;
  admin: { email: string; password: string };
  readOnlyAdmin: { email: string; password: string };
  ids: {
    user: string;
    host: string;
    kycAccount: string;
    kycDocument: string;
    withdrawal: string;
    completedWithdrawal: string;
    banned: string;
    suspended: string;
    deleting: string;
    verification: string;
    endedCall: string;
  };
  users: { id: string; public_id: string; nickname: string; status: string }[];
}
const basePath =
  process.env.ADMIN_BASE_PATH ||
  "/admin-browser-7d1afc5d29bc413587f75bed690a6a5d";
const route = (path: string) => `${basePath}${path}`;
let fixture: Fixture;
async function readFixture(): Promise<Fixture> {
  if (!process.env.ADMIN_BROWSER_FIXTURE_FILE)
    throw new Error(
      "Run tools/test-admin-browser.sh with its disposable backend fixture.",
    );
  return JSON.parse(
    await readFile(process.env.ADMIN_BROWSER_FIXTURE_FILE, "utf8"),
  ) as Fixture;
}
async function control(
  request: APIRequestContext,
  path: string,
  payload?: object,
) {
  const response = await request.post(
    `${fixture.control_url}/__fixture/${path}`,
    { headers: { "x-fixture-key": fixture.control_key }, data: payload ?? {} },
  );
  expect(response.ok(), `Fixture ${path}`).toBeTruthy();
  return response;
}
async function login(page: Page, request: APIRequestContext, reader = false) {
  const account = reader ? fixture.readOnlyAdmin : fixture.admin;
  await page.goto(route("/login"));
  await page.getByLabel("Admin email").fill(account.email);
  await page.getByLabel("Password", { exact: true }).fill(account.password);
  await page.getByRole("button", { name: "Continue", exact: true }).click();
  await expect(page).toHaveURL(new RegExp(`${basePath}/verify`));
  const response = await request.get(
    `${fixture.control_url}/__fixture/otp?email=${encodeURIComponent(account.email)}`,
    { headers: { "x-fixture-key": fixture.control_key } },
  );
  const { code } = (await response.json()) as { code: string };
  expect(code).toMatch(/^\d{6}$/);
  await page.locator('input[name="code"]').fill(code);
  await page.getByRole("button", { name: "Verify and sign in" }).click();
  await expect(
    page.getByRole("heading", { name: "Overview", exact: true }),
  ).toBeVisible();
}
test.beforeEach(async ({ request }) => {
  fixture = await readFixture();
  await control(request, "reset");
  fixture = await readFixture();
});

test("exact paise formatting does not round large monetary strings", () => {
  expect(inr("9007199254740993123")).toBe("₹90,07,19,92,54,74,09,931.23");
  expect(inr("10000")).toBe("₹100.00");
  expect(inr("-1")).toBe("−₹0.01");
});

test("registration cohorts drill into paid users and their exact payment history", async ({
  page,
  request,
}) => {
  await control(request, "user-insights");
  await login(page, request);
  const panel = page.getByRole("region", {
    name: "Registration and payment insights",
  });
  const period = panel.getByRole("combobox", { name: "Registration period" });
  await expect(period).toHaveValue("LAST_7_DAYS");
  const chart = panel.getByRole("group", {
    name: /Daily registrations and payments/,
  });
  await expect(chart.locator('rect[data-series="registered"]')).toHaveCount(7);
  await expect(chart.locator('rect[data-series="paid"]')).toHaveCount(7);
  await expect(chart.locator('rect[data-series="unpaid"]')).toHaveCount(7);
  await expect(
    chart.locator('rect[data-series="registered"]').first(),
  ).toHaveAttribute("fill", "#6065ef");
  await expect(
    chart.locator('rect[data-series="paid"]').first(),
  ).toHaveAttribute("fill", "#22a681");
  await expect(
    chart.locator('rect[data-series="unpaid"]').first(),
  ).toHaveAttribute("fill", "#f1ad43");
  await expect(panel).toContainText("₹250.00");
  const panelBounds = await panel.boundingBox(),
    filterBounds = await period.boundingBox();
  expect(filterBounds!.x).toBeGreaterThan(
    panelBounds!.x + panelBounds!.width / 2,
  );
  await panel.screenshot({
    path: test.info().outputPath("user-insights-desktop.png"),
  });
  await period.selectOption("LAST_3_DAYS");
  await expect(chart.locator('rect[data-series="registered"]')).toHaveCount(3);
  await period.selectOption("TODAY");
  await expect(chart.locator('rect[data-series="registered"]')).toHaveCount(1);
  await expect(panel).toContainText("₹100.01");
  await panel.getByRole("link", { name: "Today paid: 1", exact: true }).click();
  await expect(page).toHaveURL(/payment=PAID/);
  await expect(
    page.getByRole("combobox", { name: "Payment status", exact: true }),
  ).toHaveValue("PAID");
  const directory = page.getByRole("table", { name: "User directory" });
  await expect(directory.locator("tbody tr")).toHaveCount(1);
  await expect(directory).toContainText("Browser User");
  await directory.getByRole("link", { name: "Open account" }).click();
  await expect(page.getByText("Total calls", { exact: true })).toBeVisible();
  await expect(page.getByText("Last seen", { exact: true })).toBeVisible();
  await page
    .getByRole("navigation", { name: "Account details" })
    .getByRole("link", { name: "Payments", exact: true })
    .click();
  const history = page.getByRole("table", { name: "User recharge payments" });
  await expect(history.locator("tbody tr")).toHaveCount(3);
  await expect(history.getByText("Succeeded", { exact: true })).toHaveCount(2);
  await expect(history.getByText("Failed", { exact: true })).toHaveCount(1);
  await page
    .getByRole("navigation", { name: "Account details" })
    .getByRole("link", { name: "Financial", exact: true })
    .click();
  await expect(page.getByText("₹100.01", { exact: true })).toBeVisible();
  await page.getByRole("link", { name: "Back to Users", exact: true }).click();
  await expect(page).toHaveURL(/payment=PAID/);
  await expect(
    page.getByRole("combobox", { name: "Payment status", exact: true }),
  ).toHaveValue("PAID");
  await page
    .getByRole("combobox", { name: "Registration period" })
    .selectOption("YESTERDAY");
  await page
    .getByRole("link", { name: "Yesterday not paid: 1", exact: true })
    .click();
  await expect(
    page.getByRole("table", { name: "User directory" }),
  ).toContainText("Browser Host");
  await expect(
    page.getByRole("combobox", { name: "Payment status", exact: true }),
  ).toHaveValue("UNPAID");
  await page.setViewportSize({ width: 390, height: 844 });
  await expect(page.locator("aside.sidebar")).not.toBeInViewport();
  await page.screenshot({
    path: test.info().outputPath("user-insights-narrow.png"),
    fullPage: true,
  });
  await expect
    .poll(() =>
      page.evaluate(
        () => document.documentElement.scrollWidth <= innerWidth + 1,
      ),
    )
    .toBe(true);
});

test("registration insights hide financial data from readers and clear it after finance revocation", async ({
  page,
  request,
}) => {
  await control(request, "user-insights");
  await login(page, request, true);
  const panel = page.getByRole("region", {
    name: "Registration and payment insights",
  });
  await expect(
    panel.getByRole("link", { name: "Last 7 days registered: 6", exact: true }),
  ).toBeVisible();
  await expect(panel.locator('rect[data-series="registered"]')).toHaveCount(7);
  await expect(panel.locator('rect[data-series="paid"]')).toHaveCount(0);
  await expect(panel.getByRole("link", { name: / paid:/ })).toHaveCount(0);
  await expect(panel).not.toContainText("₹250.00");
  expect(
    (
      await page.request.get(
        route(`/api/workspace/users/${fixture.ids.user}/purchases`),
      )
    ).status(),
  ).toBe(403);
  expect(
    (
      await page.request.get(route("/api/workspace/users?payment=PAID"))
    ).status(),
  ).toBe(403);
  await page.context().clearCookies();
  await login(page, request);
  await expect(panel).toContainText("₹250.00");
  await control(request, "admin-capabilities", {
    capability: "finance_read",
    value: false,
  });
  await page
    .getByRole("button", { name: "Refresh insights", exact: true })
    .click();
  await expect(panel).not.toContainText("₹250.00");
  await expect(panel.locator('rect[data-series="paid"]')).toHaveCount(0);
  await expect(
    page.getByText("Payment figures require finance access."),
  ).toBeVisible();
});

test("template overview keeps real chart data, collapsible navigation and scoped workspace search", async ({
  page,
  request,
}) => {
  await login(page, request);
  await expect(
    page.getByRole("heading", { name: "Review activity", exact: true }),
  ).toBeVisible();
  await page.getByText("View chart data", { exact: true }).click();
  const data = page.getByRole("table", {
    name: "Daily host verification counts",
  });
  await expect(data.locator("tbody tr")).toHaveCount(14);
  await page.getByRole("button", { name: "Last 7 days", exact: true }).click();
  await expect(data.locator("tbody tr")).toHaveCount(7);
  const navigation = page.getByRole("button", {
    name: "Toggle navigation",
    exact: true,
  });
  await expect(page.getByText("Administration", { exact: true })).toHaveCount(
    0,
  );
  await expect(
    page
      .locator("aside.sidebar")
      .getByRole("button", { name: "Toggle navigation", exact: true }),
  ).toBeVisible();
  await expect(
    page
      .locator("header.topbar")
      .getByRole("button", { name: "Toggle navigation", exact: true }),
  ).not.toBeVisible();
  await expect(
    page.getByRole("link", { name: "Dilki admin overview" }),
  ).toContainText("Dilki");
  await expect(page.locator(".sidebar-brand-row img")).toHaveCount(1);
  const sidebarHeader = await page.locator(".sidebar-brand-row").boundingBox();
  const topbar = await page.locator("header.topbar").boundingBox();
  expect(
    Math.abs(
      sidebarHeader!.y + sidebarHeader!.height - topbar!.y - topbar!.height,
    ),
  ).toBeLessThanOrEqual(1);
  const expandedPosition = await navigation.boundingBox();
  await navigation.click();
  await expect(navigation).toHaveAttribute("aria-expanded", "false");
  const collapsedPosition = await navigation.boundingBox();
  expect(expandedPosition).not.toBeNull();
  expect(collapsedPosition).not.toBeNull();
  expect(
    Math.abs(collapsedPosition!.y - expandedPosition!.y),
  ).toBeLessThanOrEqual(1);
  await navigation.click();
  await expect(navigation).toHaveAttribute("aria-expanded", "true");
  await page
    .getByRole("button", { name: "Search workspace", exact: true })
    .click();
  await page.getByLabel("Section name", { exact: true }).fill("users");
  await page
    .getByRole("navigation", { name: "Workspace search results" })
    .getByRole("link", { name: "Users", exact: true })
    .click();
  await expect(page).toHaveURL(new RegExp(`${basePath}/users$`));
  await expect(
    page.getByRole("dialog", { name: "Find a workspace section" }),
  ).not.toBeVisible();
});

test("narrow template navigation opens as a keyboard-accessible drawer without page overflow", async ({
  page,
  request,
}) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await login(page, request);
  const trigger = page.getByRole("button", {
    name: "Toggle navigation",
    exact: true,
  });
  await expect(trigger).toHaveAttribute("aria-expanded", "false");
  await expect(
    page.getByRole("navigation", { name: "Main navigation" }),
  ).not.toBeVisible();
  await trigger.click();
  await expect(
    page.getByRole("navigation", { name: "Main navigation" }),
  ).toBeVisible();
  await page.keyboard.press("Escape");
  await expect(trigger).toBeFocused();
  await expect(trigger).toHaveAttribute("aria-expanded", "false");
  const width = await page.evaluate(() => ({
    document: document.documentElement.scrollWidth,
    viewport: innerWidth,
  }));
  expect(width.document).toBeLessThanOrEqual(width.viewport);
  await trigger.click();
  await page
    .getByRole("navigation", { name: "Main navigation" })
    .getByRole("link", { name: "Users", exact: true })
    .click();
  await expect(
    page.getByRole("heading", { name: "Users", exact: true }),
  ).toBeVisible();
  await expect(trigger).toHaveAttribute("aria-expanded", "false");
});

test("capability navigation and direct financial routes deny a read-only user operator", async ({
  page,
  request,
}) => {
  await login(page, request, true);
  await expect(
    page.getByRole("link", { name: "Users", exact: true }),
  ).toBeVisible();
  await expect(
    page.getByRole("link", { name: "Financial KYC", exact: true }),
  ).toHaveCount(0);
  await page.goto(route("/financial-kyc"));
  await expect(
    page.getByRole("heading", { name: "Access required" }),
  ).toBeVisible();
  const denied = await page.request.get(
    route(
      `/api/financial-kyc/${fixture.ids.kycAccount}/documents/${fixture.ids.kycDocument}?revision=1`,
    ),
  );
  expect(denied.status()).toBe(403);
  await page.goto(route(`/users/${fixture.ids.user}`));
  await expect(
    page.getByRole("button", { name: "Suspend", exact: true }),
  ).toHaveCount(0);
  const target = fixture.users.find((user) => user.id === fixture.ids.user)!;
  const publicLookup = await page.request.get(
    route(`/api/workspace/users?query=${target.public_id}`),
  );
  expect(publicLookup.status()).toBe(200);
  expect(
    ((await publicLookup.json()) as { items: { id: string }[] }).items[0].id,
  ).toBe(target.id);
});

test("private KYC documents gate approval and a confirmed review is recorded", async ({
  page,
  request,
}) => {
  await login(page, request);
  await page.goto(route(`/financial-kyc/${fixture.ids.kycAccount}`));
  const approve = page.getByRole("button", { name: "Approve financial KYC" });
  await expect(approve).toBeDisabled();
  await page
    .getByRole("img", { name: "Private KYC document 1", exact: true })
    .scrollIntoViewIfNeeded();
  await expect(
    page.getByRole("checkbox", { name: "I reviewed this document" }),
  ).toBeEnabled();
  const response = await page.request.get(
    route(
      `/api/financial-kyc/${fixture.ids.kycAccount}/documents/${fixture.ids.kycDocument}?revision=1`,
    ),
  );
  expect(response.status()).toBe(200);
  expect(response.headers()["cache-control"]).toContain("no-store");
  expect(response.headers()["content-type"]).toContain("image/webp");
  expect(response.headers()["x-content-type-options"]).toBe("nosniff");
  await page
    .getByRole("checkbox", { name: "I reviewed this document" })
    .check();
  await approve.click();
  await page
    .getByLabel("Private audit note", { exact: true })
    .fill("Synthetic browser approval after reviewing the current document.");
  await page.getByRole("button", { name: "Confirm decision" }).click();
  await expect(
    page.getByText("The review decision was recorded."),
  ).toBeVisible();
  await expect(
    page.getByText("This record is read-only.", { exact: false }),
  ).toBeVisible();
});

test("a changed KYC revision cannot receive the loaded approval", async ({
  page,
  request,
}) => {
  await login(page, request);
  await page.goto(route(`/financial-kyc/${fixture.ids.kycAccount}`));
  await page
    .getByRole("checkbox", { name: "I reviewed this document" })
    .check();
  await page.getByRole("button", { name: "Approve financial KYC" }).click();
  await page
    .getByLabel("Private audit note", { exact: true })
    .fill("Synthetic concurrent-review check.");
  await control(request, "kyc-revision");
  await page.getByRole("button", { name: "Confirm decision" }).click();
  await expect(
    page.getByRole("button", { name: "Refresh record and history" }),
  ).toBeVisible();
  await expect(page.getByText("The review decision was recorded.")).toHaveCount(
    0,
  );
});

test("withdrawal breakdown preserves funds and durable reconciliation stays separate from payout success", async ({
  page,
  request,
}) => {
  await login(page, request);
  await page.goto(route(`/withdrawals/${fixture.ids.withdrawal}`));
  await expect(
    page.getByRole("heading", { name: "Payout breakdown" }),
  ).toBeVisible();
  await expect(
    page.getByText("Host deductions remain disabled", { exact: false }),
  ).toBeVisible();
  await expect(
    page.getByRole("button", {
      name: /Mark paid|Refund|Approve withdrawal|Replace payout/,
    }),
  ).toHaveCount(0);
  await page
    .getByRole("button", { name: "Run reconciliation", exact: true })
    .click();
  await page
    .getByLabel("Private audit reason")
    .fill("Synthetic browser reconciliation request.");
  await page.getByRole("button", { name: "Confirm reconciliation" }).click();
  await expect(
    page.getByText("Reconciliation is queued or running."),
  ).toBeVisible();
  await page.reload();
  await expect(
    page.getByText("Reconciliation is queued or running."),
  ).toBeVisible();
  await control(request, "reconcile-run");
  await page.getByRole("button", { name: "Check recorded request" }).click();
  await expect(
    page.getByText("This is the operation state, not the payout result.", {
      exact: false,
    }),
  ).toBeVisible();
  await expect(
    page.getByText("Withdrawal successful", { exact: true }),
  ).toHaveCount(0);
});

test("private phone lookup keeps numbers out of URLs and account suspension revokes the actual mobile session", async ({
  page,
  request,
}) => {
  await login(page, request);
  await page.goto(route("/users"));
  await page.getByLabel("Phone number", { exact: true }).fill("+916700000000");
  await page.getByRole("button", { name: "Find exact phone" }).click();
  await expect(page.locator(".console-lookup-result")).toContainText(
    "Browser User",
  );
  expect(page.url()).not.toContain("6700000000");
  await page.goto(route(`/users/${fixture.ids.user}`));
  await page.getByRole("button", { name: "Suspend", exact: true }).click();
  await page.getByLabel("Public restriction reason").selectOption("FRAUD");
  await page
    .getByLabel("Suspension ends (IST)")
    .fill(
      new Date(Date.now() + 2 * 86_400_000 + 330 * 60_000)
        .toISOString()
        .slice(0, 16),
    );
  await page
    .getByLabel("Private audit note", { exact: true })
    .fill("Synthetic suspension acceptance check.");
  await page.getByRole("button", { name: "Confirm action" }).click();
  await expect(
    page.getByText("Suspend recorded.", { exact: true }),
  ).toBeVisible();
  const state = await request.get(
    `${fixture.control_url}/__fixture/state?account=${fixture.ids.user}`,
    { headers: { "x-fixture-key": fixture.control_key } },
  );
  const current = (await state.json()) as {
    status: string;
    mobile_auth_status: number;
  };
  expect(current.status).toBe("SUSPENDED");
  expect(current.mobile_auth_status).not.toBe(200);
});

test("a lost reconciliation response recovers the same accepted operation after reload without persisting its private note", async ({
  page,
  request,
}) => {
  await login(page, request);
  await page.goto(route(`/withdrawals/${fixture.ids.withdrawal}`));
  let dropped = false;
  await page.route(
    `**${basePath}/withdrawals/${fixture.ids.withdrawal}`,
    async (intercept) => {
      if (
        !dropped &&
        intercept.request().method() === "POST" &&
        intercept.request().headers()["next-action"]
      ) {
        await intercept.fetch();
        dropped = true;
        await intercept.abort("failed");
      } else await intercept.continue();
    },
  );
  const note = "Synthetic private audit note must not enter browser storage.";
  await page
    .getByRole("button", { name: "Run reconciliation", exact: true })
    .click();
  await page.getByLabel("Private audit reason").fill(note);
  await page.getByRole("button", { name: "Confirm reconciliation" }).click();
  await expect.poll(() => dropped).toBeTruthy();
  const stored = await page.evaluate(() =>
    Object.entries(sessionStorage).filter(([key]) =>
      key.startsWith("dilki-admin-operation:"),
    ),
  );
  expect(stored).toHaveLength(1);
  expect(JSON.stringify(stored)).not.toContain(note);
  const originalKey = (JSON.parse(stored[0][1]) as { key: string }).key;
  await page.reload();
  await expect(
    page.getByText("Reconciliation is queued or running."),
  ).toBeVisible();
  const response = await page.request.get(
    route(
      `/api/workspace/payouts/withdrawals/${fixture.ids.withdrawal}/reconcile-requests/by-key/${originalKey}`,
    ),
  );
  expect(response.ok()).toBeTruthy();
  expect(((await response.json()) as { request_key: string }).request_key).toBe(
    originalKey,
  );
});

test("admin-origin deletion requires typed confirmation and supports authorized cancellation", async ({
  page,
  request,
}) => {
  await login(page, request);
  const target = fixture.users.find((user) => user.id === fixture.ids.user)!;
  await page.goto(route(`/users/${target.id}`));
  await page
    .getByRole("button", { name: "Schedule deletion", exact: true })
    .click();
  await page
    .getByLabel(`Type ${target.public_id} to confirm`)
    .fill(target.public_id);
  await page
    .getByLabel("Private audit note", { exact: true })
    .fill("Synthetic admin-origin deletion acceptance.");
  await page.getByRole("button", { name: "Confirm action" }).click();
  await expect(
    page.getByRole("heading", { name: "Scheduled account deletion" }),
  ).toBeVisible();
  await page
    .getByRole("button", { name: "Cancel deletion", exact: true })
    .click();
  await page
    .getByLabel("Private audit note", { exact: true })
    .fill("Synthetic privileged cancellation acceptance.");
  await page.getByRole("button", { name: "Confirm action" }).click();
  await expect(
    page.getByRole("heading", { name: "Previous deletion cancelled" }),
  ).toBeVisible();
  const state = await request.get(
    `${fixture.control_url}/__fixture/state?account=${target.id}`,
    { headers: { "x-fixture-key": fixture.control_key } },
  );
  expect(((await state.json()) as { status: string }).status).toBe("ACTIVE");
});

test("capability revocation denies already-open financial reads", async ({
  page,
  request,
}) => {
  await login(page, request);
  await page.goto(route(`/withdrawals/${fixture.ids.completedWithdrawal}`));
  await control(request, "admin-capabilities", {
    capability: "payout_review",
    value: false,
  });
  await page
    .getByRole("button", { name: "Refresh records", exact: true })
    .click();
  await expect(
    page.getByRole("heading", { name: "Access changed" }),
  ).toBeVisible();
  const denied = await page.request.get(
    route(
      `/api/workspace/payouts/withdrawals/${fixture.ids.completedWithdrawal}`,
    ),
  );
  expect(denied.status()).toBe(403);
});

test("KYC correction exposes the public code without leaking the private note to mobile", async ({
  page,
  request,
}) => {
  await login(page, request);
  await page.goto(route(`/financial-kyc/${fixture.ids.kycAccount}`));
  await page
    .getByRole("button", { name: "Reject / Request correction", exact: true })
    .click();
  await page
    .getByLabel("Public correction reason")
    .selectOption("DOCUMENT_UNCLEAR");
  const note = "Private synthetic image-review evidence; never mobile copy.";
  await page.getByLabel("Private audit note", { exact: true }).fill(note);
  await page.getByRole("button", { name: "Confirm decision" }).click();
  await expect(
    page.getByText("The review decision was recorded."),
  ).toBeVisible();
  const response = await request.get(
    `${fixture.control_url}/__fixture/state?account=${fixture.ids.kycAccount}`,
    { headers: { "x-fixture-key": fixture.control_key } },
  );
  const state = (await response.json()) as {
    kyc: { status: string; reason: string };
  };
  expect(state.kyc.status).toBe("REJECTED");
  expect(state.kyc.reason).toBe("DOCUMENT_UNCLEAR");
  expect(JSON.stringify(state)).not.toContain(note);
});

test("a lost account-action response never repeats the mutation after reload", async ({
  page,
  request,
}) => {
  await login(page, request);
  await page.goto(route(`/users/${fixture.ids.user}`));
  let dropped = false;
  await page.route(
    `**${basePath}/users/${fixture.ids.user}`,
    async (intercept) => {
      if (
        !dropped &&
        intercept.request().method() === "POST" &&
        intercept.request().headers()["next-action"]
      ) {
        await intercept.fetch();
        dropped = true;
        await intercept.abort("failed");
      } else await intercept.continue();
    },
  );
  await page.getByRole("button", { name: "Force logout", exact: true }).click();
  const note = "Private synthetic logout note is never stored in the browser.";
  await page.getByLabel("Private audit note", { exact: true }).fill(note);
  await page.getByRole("button", { name: "Confirm action" }).click();
  await expect.poll(() => dropped).toBeTruthy();
  const stored = await page.evaluate(() =>
    Object.entries(sessionStorage).filter(([key]) =>
      key.startsWith("dilki-admin-operation:"),
    ),
  );
  expect(JSON.stringify(stored)).not.toContain(note);
  await page.reload();
  await expect(
    page.getByRole("heading", { name: "Account operations", exact: true }),
  ).toBeVisible();
  const response = await request.get(
    `${fixture.control_url}/__fixture/state?account=${fixture.ids.user}`,
    { headers: { "x-fixture-key": fixture.control_key } },
  );
  const state = (await response.json()) as {
    status: string;
    operation_count: number;
    mobile_auth_status: number;
  };
  expect(state.status).toBe("ACTIVE");
  expect(state.operation_count).toBe(1);
  expect(state.mobile_auth_status).not.toBe(200);
});

test("manual warning can be issued and reversed without an automatic account penalty", async ({
  page,
  request,
}) => {
  await login(page, request);
  await page.goto(route(`/users/${fixture.ids.user}?tab=warnings`));
  await page
    .getByRole("button", { name: "Issue warning", exact: true })
    .click();
  await page.getByLabel("Ended call UUID").fill(fixture.ids.endedCall);
  await page
    .getByRole("combobox", { name: "Violation", exact: true })
    .selectOption("HARASSMENT");
  await page
    .getByLabel("Warning expires (IST)")
    .fill(
      new Date(Date.now() + 86_400_000 + 330 * 60_000)
        .toISOString()
        .slice(0, 16),
    );
  await page
    .getByLabel("Private audit note", { exact: true })
    .fill("Synthetic warning with ended-call evidence.");
  await page.getByRole("button", { name: "Confirm action" }).click();
  const reverse = page.getByRole("button", {
    name: "Reverse warning",
    exact: true,
  });
  await expect(reverse).toBeEnabled();
  await reverse.click();
  await page
    .getByLabel("Private audit note", { exact: true })
    .fill("Synthetic review reverses the warning.");
  await page.getByRole("button", { name: "Confirm action" }).click();
  await expect(reverse).toBeDisabled();
  const response = await request.get(
    `${fixture.control_url}/__fixture/state?account=${fixture.ids.user}`,
    { headers: { "x-fixture-key": fixture.control_key } },
  );
  expect(((await response.json()) as { status: string }).status).toBe("ACTIVE");
});
