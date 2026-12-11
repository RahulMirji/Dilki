import { readFile } from "node:fs/promises";
import {
  test,
  expect,
  type APIRequestContext,
  type Page,
} from "@playwright/test";
import {
  parseUnits,
  unitsText,
  pricingDraft,
  validatePricing,
  type Commerce,
  type Promotions,
} from "../../lib/commerce";

interface Fixture {
  api_url: string;
  control_url: string;
  control_key: string;
  admin: { email: string; password: string };
}
let fixture: Fixture;
const basePath =
  process.env.ADMIN_BASE_PATH ||
  "/admin-browser-7d1afc5d29bc413587f75bed690a6a5d";
const route = (path: string) => `${basePath}${path}`;
async function control(request: APIRequestContext, path: string, data = {}) {
  const response = await request.post(
    `${fixture.control_url}/__fixture/${path}`,
    {
      headers: { "x-fixture-key": fixture.control_key },
      data,
    },
  );
  expect(response.ok()).toBeTruthy();
}
async function login(page: Page, request: APIRequestContext) {
  await page.goto(route("/login"));
  await page.getByLabel("Admin email").fill(fixture.admin.email);
  await page
    .getByLabel("Password", { exact: true })
    .fill(fixture.admin.password);
  await page.getByRole("button", { name: "Continue", exact: true }).click();
  await expect(page).toHaveURL(new RegExp(`${basePath}/verify`));
  const response = await request.get(
    `${fixture.control_url}/__fixture/otp?email=${encodeURIComponent(fixture.admin.email)}`,
    { headers: { "x-fixture-key": fixture.control_key } },
  );
  await page.locator('input[name="code"]').fill((await response.json()).code);
  await page.getByRole("button", { name: "Verify and sign in" }).click();
  await expect(
    page.getByRole("heading", { name: "Overview", exact: true }),
  ).toBeVisible();
  await page.goto(route("/commerce"));
  await expect(
    page.getByRole("heading", {
      name: "Wallet payments",
      exact: true,
      level: 1,
    }),
  ).toBeVisible();
  await expect(
    page.getByRole("tablist", { name: "Wallet management" }),
  ).toBeVisible();
}
async function api<T>(page: Page, path: string): Promise<T> {
  // This token belongs only to the randomly named, disposable browser-test database.
  const token = (await page.context().cookies()).find(
    (cookie) =>
      cookie.name === "__Host-dilki_admin" || cookie.name === "dilki_admin",
  )?.value;
  expect(token).toBeTruthy();
  const response = await page.request.get(
    `${fixture.api_url}/admin/v1${path}`,
    { headers: { Authorization: `Bearer ${token}` } },
  );
  expect(response.ok()).toBeTruthy();
  return response.json();
}
async function openPack(page: Page, index = 4) {
  await page
    .getByRole("button", { name: /^Select .+ pack$/ })
    .nth(index)
    .click();
  const editor = page.getByRole("dialog", { name: /recharge pack/i });
  await expect(editor).toBeVisible();
  return editor;
}
async function renamePack(page: Page, name: string) {
  const editor = await openPack(page);
  await editor.getByLabel("Pack name", { exact: true }).fill(name);
  await editor
    .getByRole("button", { name: "Apply to draft", exact: true })
    .click();
  await expect(editor).not.toBeVisible();
}
test.beforeEach(async ({ request }) => {
  if (!process.env.ADMIN_BROWSER_FIXTURE_FILE)
    throw new Error(
      "Use tools/test-admin-browser.sh with its disposable database.",
    );
  fixture = JSON.parse(
    await readFile(process.env.ADMIN_BROWSER_FIXTURE_FILE, "utf8"),
  );
  await control(request, "reset");
});

test("rupee and legacy diamond conversions preserve exact canonical amounts", () => {
  expect(parseUnits("119.01", 100)).toBe(11901);
  expect(parseUnits("1.48", 100)).toBe(148);
  expect(parseUnits("1/3", 300)).toBe(100);
  expect(unitsText(100, 300)).toBe("1/3");
  for (const invalid of ["", "1.001", "1e3", "-2", "1/0", "9007199254740993"])
    expect(parseUnits(invalid, 100)).toBeNull();
});

test("pack cards preview drafts, retain changes across tabs and publish exact prices only after review", async ({
  page,
  request,
}) => {
  await login(page, request);
  await expect(
    page.getByRole("heading", { name: "Wallet payments", exact: true }),
  ).toHaveCount(1);
  const before = await api<Commerce>(page, "/commerce");
  expect(validatePricing(pricingDraft(before), before)).toBeNull();
  const packPanel = await page.locator(".commerce-pack-panel").boundingBox();
  const previewPanel = await page.locator(".commerce-preview").boundingBox();
  expect(
    Math.abs(packPanel!.height - previewPanel!.height),
  ).toBeLessThanOrEqual(1);
  const pack = before.bundles[0];
  await page
    .getByRole("button", { name: `Select ${pack.name} pack`, exact: true })
    .click();
  await expect(page.getByLabel("Diamonds", { exact: true })).toHaveValue(
    unitsText(pack.credited_subunits, before.pricing.subunits_per_diamond),
  );
  const newPrice = Number(pack.amount_paise) + 1;
  await page
    .getByRole("textbox", { name: "Customer pays (₹)", exact: true })
    .fill(unitsText(newPrice, 100));
  const packEditor = page.getByRole("dialog", { name: "Edit recharge pack" });
  await expect(
    packEditor.locator(".commerce-pack-draft-preview"),
  ).toContainText(`₹${unitsText(newPrice, 100)}`);
  await packEditor.getByRole("button", { name: "Cancel", exact: true }).click();
  await expect(
    page.getByRole("button", { name: "Review & publish", exact: true }),
  ).toBeDisabled();
  const reopened = await openPack(page, 0);
  await reopened
    .getByRole("textbox", { name: "Customer pays (₹)", exact: true })
    .fill("1.001");
  await reopened
    .getByRole("button", { name: "Apply to draft", exact: true })
    .click();
  await expect(reopened.getByRole("alert")).toContainText(
    "at most two decimal places",
  );
  await reopened
    .getByRole("textbox", { name: "Customer pays (₹)", exact: true })
    .fill(unitsText(newPrice, 100));
  await page.screenshot({
    path: test.info().outputPath("wallet-pack-editor.png"),
  });
  await reopened
    .getByRole("button", { name: "Apply to draft", exact: true })
    .click();
  await expect(page.locator(".commerce-pack-editor")).toHaveCount(0);
  await expect(page.locator(".wallet-phone-pack").first()).toContainText(
    `₹${unitsText(newPrice, 100)}`,
  );
  await page.getByRole("tab", { name: "Call & chat rates" }).click();
  const hostLabel = page
    .getByRole("textbox", { name: "Host earns (₹ / minute)", exact: true })
    .first();
  const hostAmount = Number(before.pricing.voice_host_paise_per_minute) + 1;
  await hostLabel.fill(unitsText(hostAmount, 100));
  await page.getByRole("tab", { name: "Recharge packs" }).click();
  const retained = await openPack(page, 0);
  await expect(
    retained.getByRole("textbox", { name: "Customer pays (₹)", exact: true }),
  ).toHaveValue(unitsText(newPrice, 100));
  await retained.getByRole("button", { name: "Close pack editor" }).click();
  await page
    .getByRole("button", { name: "Review & publish", exact: true })
    .click();
  const dialog = page.getByRole("dialog", { name: "Review pricing changes" });
  await expect(dialog).toBeVisible();
  expect((await api<Commerce>(page, "/commerce")).pricing.id).toBe(
    before.pricing.id,
  );
  await dialog.getByRole("button", { name: "Publish new pricing" }).click();
  expect((await api<Commerce>(page, "/commerce")).pricing.id).toBe(
    before.pricing.id,
  );
  await dialog
    .getByLabel("Reason for change")
    .fill("Browser test: exact rupee and paise publishing");
  await dialog.getByRole("button", { name: "Publish new pricing" }).click();
  await expect(page.getByRole("status")).toContainText(
    "New pricing was published.",
  );
  const after = await api<Commerce>(page, "/commerce");
  expect(after.pricing.id).not.toBe(before.pricing.id);
  expect(Number(after.bundles[0].amount_paise)).toBe(newPrice);
  expect(after.bundles[0].credited_subunits).toBe(pack.credited_subunits);
  expect(Number(after.pricing.voice_host_paise_per_minute)).toBe(hostAmount);
  expect(
    after.bundles
      .slice(1)
      .map(({ code, name, amount_paise, credited_subunits }) => ({
        code,
        name,
        amount_paise,
        credited_subunits,
      })),
  ).toEqual(
    before.bundles
      .slice(1)
      .map(({ code, name, amount_paise, credited_subunits }) => ({
        code,
        name,
        amount_paise,
        credited_subunits,
      })),
  );
  for (const field of [
    "video_subunits_per_minute",
    "voice_subunits_per_minute",
    "video_host_paise_per_minute",
    "message_subunits",
    "message_host_paise",
    "messages_per_block",
    "free_messages",
  ])
    expect(after.pricing[field]).toBe(before.pricing[field]);
  const longPrice = await openPack(page, 0);
  await longPrice
    .getByRole("textbox", { name: "Customer pays (₹)", exact: true })
    .fill("49999.99");
  await longPrice
    .getByRole("button", { name: "Apply to draft", exact: true })
    .click();
  const price = page.locator(".wallet-phone-price").first();
  await expect(price).toHaveText("₹49,999.99");
  expect(
    await price.evaluate((element) => {
      const label = element.querySelector("span")!;
      return label.scrollWidth <= element.clientWidth - 8;
    }),
  ).toBeTruthy();
  await page
    .getByRole("button", { name: "Discard changes", exact: true })
    .click();
  expect((await api<Commerce>(page, "/commerce")).pricing.id).toBe(
    after.pricing.id,
  );
});

test("permission revocation blocks an already-open pricing confirmation and retains the draft", async ({
  page,
  request,
}) => {
  await login(page, request);
  const before = await api<Commerce>(page, "/commerce");
  await renamePack(page, "A renamed pack");
  await page
    .getByRole("button", { name: "Review & publish", exact: true })
    .click();
  await control(request, "admin-capabilities", {
    capability: "pricing_write",
    value: false,
  });
  const dialog = page.getByRole("dialog", { name: "Review pricing changes" });
  await dialog
    .getByLabel("Reason for change")
    .fill("Must not publish after access revocation");
  await dialog.getByRole("button", { name: "Publish new pricing" }).click();
  await expect(dialog.getByRole("alert")).toContainText(
    "does not have permission",
  );
  expect((await api<Commerce>(page, "/commerce")).pricing.id).toBe(
    before.pricing.id,
  );
  await dialog.getByRole("button", { name: "Keep editing" }).click();
  const retained = await openPack(page);
  await expect(retained.getByLabel("Pack name", { exact: true })).toHaveValue(
    "A renamed pack",
  );
  await retained.getByRole("button", { name: "Close pack editor" }).click();
  await page.reload();
  const readOnly = await openPack(page);
  await expect(
    readOnly.getByLabel("Pack name", { exact: true }),
  ).toBeDisabled();
  await expect(
    readOnly.getByRole("button", { name: "Apply to draft" }),
  ).toHaveCount(0);
  await readOnly.getByRole("button", { name: "Done", exact: true }).click();
  await expect(
    page.getByRole("button", { name: "Review & publish", exact: true }),
  ).toBeDisabled();
  await page.getByRole("tab", { name: "Offers & spin" }).click();
  await expect(
    page
      .getByRole("region", { name: "Daily lucky spin settings" })
      .getByLabel("Minimum recharge (₹)", { exact: true }),
  ).toBeDisabled();
});

test("a newer pricing publication blocks a stale review without losing its draft", async ({
  page,
  request,
}) => {
  await login(page, request);
  await renamePack(page, "Draft awaiting review");
  const other = await page.context().newPage();
  await other.goto(route("/commerce"));
  await renamePack(other, "Newly published pack");
  await other
    .getByRole("button", { name: "Review & publish", exact: true })
    .click();
  const currentReview = other.getByRole("dialog", {
    name: "Review pricing changes",
  });
  await currentReview
    .getByLabel("Reason for change")
    .fill("Browser test: concurrent publication");
  await currentReview
    .getByRole("button", { name: "Publish new pricing" })
    .click();
  await expect(other.getByRole("status")).toContainText(
    "New pricing was published.",
  );
  const published = await api<Commerce>(other, "/commerce");
  await page
    .getByRole("button", { name: "Review & publish", exact: true })
    .click();
  const staleReview = page.getByRole("dialog", {
    name: "Review pricing changes",
  });
  await staleReview
    .getByLabel("Reason for change")
    .fill("This stale update must not replace current pricing");
  await staleReview
    .getByRole("button", { name: "Publish new pricing" })
    .click();
  await expect(staleReview.getByRole("alert")).toContainText(
    "changed after you opened",
  );
  expect((await api<Commerce>(page, "/commerce")).pricing.id).toBe(
    published.pricing.id,
  );
  await staleReview.getByRole("button", { name: "Keep editing" }).click();
  const retained = await openPack(page);
  await expect(retained.getByLabel("Pack name", { exact: true })).toHaveValue(
    "Draft awaiting review",
  );
  await retained.getByRole("button", { name: "Close pack editor" }).click();
  await other.close();
});

test("offer previews retain drafts and publish rupee terms and IST end times through reviewed actions", async ({
  page,
  request,
}) => {
  await login(page, request);
  const before = await api<Promotions>(page, "/commerce/promotions");
  const campaign = before.campaigns.find((entry) => entry.kind === "SPIN")!;
  await page.getByRole("tab", { name: "Offers & spin" }).click();
  await page.getByRole("button", { name: /Daily lucky spin/ }).click();
  await expect(
    page.getByRole("img", { name: /Equal chance discount wheel/ }),
  ).toBeVisible();
  const minimum = Number(campaign.min_paise) + 1;
  await page
    .getByRole("region", { name: "Daily lucky spin settings" })
    .getByLabel("Minimum recharge (₹)", { exact: true })
    .fill(unitsText(minimum, 100));
  await page
    .getByRole("region", { name: "Daily lucky spin settings" })
    .getByLabel("Campaign ends (India time)")
    .fill("2099-01-01T12:30");
  await page.getByRole("button", { name: /First recharge welcome/ }).click();
  await page.getByRole("button", { name: /Daily lucky spin/ }).click();
  await page.getByRole("tab", { name: "Recharge packs" }).click();
  await page.getByRole("tab", { name: "Offers & spin" }).click();
  await expect(
    page
      .getByRole("region", { name: "Daily lucky spin settings" })
      .getByLabel("Minimum recharge (₹)", { exact: true }),
  ).toHaveValue(unitsText(minimum, 100));
  await page.getByRole("button", { name: "Review offer", exact: true }).click();
  const review = page.getByRole("dialog", { name: "Review offer changes" });
  await expect(review).toBeVisible();
  await review
    .getByLabel("Reason for change")
    .fill("Browser test: reviewed offer rupee terms");
  await review
    .getByRole("button", { name: "Publish offer", exact: true })
    .click();
  await expect(page.getByRole("status")).toContainText(
    "Promotion changes were saved.",
  );
  const updated = (
    await api<Promotions>(page, "/commerce/promotions")
  ).campaigns.find((entry) => entry.kind === "SPIN")!;
  expect(Number(updated.min_paise)).toBe(minimum);
  expect(updated.ends_at).toBe("2099-01-01T07:00:00.000Z");
  expect(updated.segments).toEqual(campaign.segments);
  expect(updated.daily_budget_paise).toBe(campaign.daily_budget_paise);
  await page.getByRole("button", { name: /Daily lucky spin/ }).click();
  const toggle = updated.paused ? "Resume" : "Pause";
  await page
    .getByRole("button", { name: `${toggle} campaign`, exact: true })
    .click();
  const pause = page.getByRole("dialog", { name: `${toggle} this offer?` });
  await pause
    .getByLabel("Reason for change")
    .fill("Browser test: reviewed availability change");
  await pause
    .getByRole("button", { name: `${toggle} campaign`, exact: true })
    .click();
  await expect(pause).not.toBeVisible();
  expect(
    (await api<Promotions>(page, "/commerce/promotions")).campaigns.find(
      (entry) => entry.kind === "SPIN",
    )?.paused,
  ).toBe(!updated.paused);
});

test("wallet preview fits the desktop viewport and tabs stack on narrow screens", async ({
  page,
  request,
}) => {
  await page.setViewportSize({ width: 1440, height: 900 });
  await login(page, request);
  for (const text of [
    "Customer app preview",
    "Preview only",
    "Preview updates as you edit.",
    "Example balance. No customer wallet is being edited.",
  ]) {
    await expect(
      page
        .getByRole("complementary", { name: "Wallet emulator", exact: true })
        .getByText(text, { exact: true }),
    ).toHaveCount(0);
  }
  for (const viewport of [
    { width: 1920, height: 1080 },
    { width: 1440, height: 900 },
    { width: 1366, height: 768 },
    { width: 1024, height: 768 },
  ]) {
    await page.setViewportSize(viewport);
    await expect
      .poll(() =>
        page.evaluate(
          () => document.documentElement.scrollHeight <= innerHeight + 1,
        ),
      )
      .toBeTruthy();
    const packs = await page.locator(".commerce-pack-panel").boundingBox();
    const preview = await page.locator(".commerce-preview").boundingBox();
    expect(Math.abs(packs!.height - preview!.height)).toBeLessThanOrEqual(1);
    expect(packs!.height).toBeGreaterThan(viewport.height - 340);
    await expect
      .poll(
        async () => (await page.locator(".wallet-phone").boundingBox())!.height,
      )
      .toBeLessThanOrEqual(preview!.height - 24);
    await expect
      .poll(
        async () => (await page.locator(".wallet-phone").boundingBox())!.height,
      )
      .toBeGreaterThan(Math.min(640, preview!.height - 48) - 1);
    const phone = await page.locator(".wallet-phone").boundingBox();
    expect(phone!.y).toBeGreaterThanOrEqual(preview!.y + 12);
    expect(phone!.y + phone!.height).toBeLessThanOrEqual(
      preview!.y + preview!.height - 12,
    );
    expect(Math.abs(phone!.width / phone!.height - 300 / 640)).toBeLessThan(
      0.002,
    );
    await expect(page.locator(".wallet-phone-camera")).toBeVisible();
    await expect(
      page.getByRole("region", { name: "Wallet contents", exact: true }),
    ).toContainText("Add Diamonds");
    const prices = await page
      .locator(".wallet-phone-price")
      .evaluateAll((elements) =>
        elements.map((element) => {
          const pill = element.getBoundingClientRect();
          const label = element.querySelector("span")!.getBoundingClientRect();
          return (
            Math.abs((pill.left + pill.right - label.left - label.right) / 2) <
              0.75 &&
            Math.abs((pill.top + pill.bottom - label.top - label.bottom) / 2) <
              0.75
          );
        }),
      );
    expect(prices).toEqual(Array(12).fill(true));
    expect(
      await page
        .getByRole("region", { name: "Wallet contents", exact: true })
        .evaluate((element) => {
          const bottom = element.getBoundingClientRect().bottom;
          return Array.from(element.querySelectorAll(".wallet-phone-price"))
            .slice(0, 9)
            .every((price) => price.getBoundingClientRect().bottom <= bottom);
        }),
    ).toBeTruthy();
    expect(
      await page
        .locator(".commerce-pack-grid")
        .evaluate(
          (element) => element.scrollHeight <= element.clientHeight + 1,
        ),
    ).toBeTruthy();
    const publish = await page
      .getByRole("button", { name: "Review & publish", exact: true })
      .boundingBox();
    expect(publish!.y + publish!.height).toBeLessThanOrEqual(viewport.height);
    const footer = await page.locator(".commerce-action-bar").boundingBox();
    expect(
      Math.abs(footer!.y + footer!.height - (viewport.height - 28)),
    ).toBeLessThanOrEqual(1);
    if (viewport.width === 1440)
      await page.screenshot({
        path: test.info().outputPath("wallet-taller-panels.png"),
        fullPage: true,
      });
  }
  await page.screenshot({
    path: test.info().outputPath("wallet-packs-desktop.png"),
    fullPage: true,
  });
  await page.getByRole("button", { name: "Show all 12 packs" }).click();
  expect(
    await page.evaluate(
      () => document.documentElement.scrollHeight <= innerHeight + 1,
    ),
  ).toBeTruthy();
  await page.getByRole("button", { name: "Show fewer packs" }).click();
  await page.setViewportSize({ width: 390, height: 844 });
  for (const label of [
    "Recharge packs",
    "Call & chat rates",
    "Offers & spin",
    "Purchase history",
  ]) {
    await page.getByRole("tab", { name: label, exact: true }).click();
    await expect(page.getByRole("tabpanel")).toBeVisible();
    expect(
      await page.evaluate(
        () => document.documentElement.scrollWidth <= window.innerWidth,
      ),
    ).toBeTruthy();
  }
  await page.getByRole("tab", { name: "Recharge packs" }).click();
  await page.screenshot({
    path: test.info().outputPath("wallet-packs-narrow.png"),
    fullPage: true,
  });
});
