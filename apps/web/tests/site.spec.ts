import { expect, test, type Page } from "@playwright/test";

const routes = [
  ["/", "Talk to someone"],
  ["/terms", "Terms & Conditions"],
  ["/privacy", "Privacy Policy"],
  ["/support", "How can we help?"],
  ["/contact", "A question? Say hello."],
  ["/delete-account", "Delete your Dilki account."],
] as const;

async function noOverflow(page: Page) {
  expect(await page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth)).toBeLessThanOrEqual(1);
}

for (const [route, title] of routes) {
  test(`${route} loads directly and fits the viewport`, async ({ page }) => {
    const response = await page.goto(route);
    expect(response?.status()).toBe(200);
    await expect(page.getByRole("heading", { level: 1 })).toContainText(title);
    await expect(page.getByRole("navigation", { name: "Footer navigation" })).toBeAttached();
    await page.evaluate(() => document.fonts.ready);
    await noOverflow(page);
    if (route === "/terms" || route === "/privacy") {
      await expect(page.getByText("Draft · Pending legal review", { exact: true })).toBeVisible();
      await expect(page.locator('meta[name="robots"]')).toHaveAttribute("content", /noindex/);
      const firstLink = page.getByRole("navigation", { name: "On this page" }).getByRole("link").first();
      await firstLink.click();
      await expect(page).toHaveURL(/#/);
    }
  });
}

test("all download buttons open an accessible message and restore focus", async ({ page }) => {
  await page.goto("/");
  await expect(page.getByRole("dialog")).not.toBeVisible();
  const buttons = page.getByRole("button", { name: "Download app", exact: true });
  await expect(buttons).toHaveCount(3);
  for (const button of await buttons.all()) {
    await button.click();
    const dialog = page.getByRole("dialog", { name: "Coming soon" });
    await expect(dialog).toBeVisible();
    await expect(dialog.getByRole("heading", { name: "Coming soon", exact: true })).toBeVisible();
    await page.keyboard.press("Escape");
    await expect(dialog).not.toBeVisible();
    await expect(button).toBeFocused();
  }
  await buttons.first().click();
  await page.getByRole("button", { name: "Got it" }).click();
  await expect(page.getByRole("dialog")).not.toBeVisible();
  await buttons.first().click();
  await page.mouse.click(3, 3);
  await expect(page.getByRole("dialog")).not.toBeVisible();
});

test("homepage follows the requested hero changes and loads local imagery", async ({ page }, info) => {
  const errors: string[] = [];
  page.on("pageerror", error => errors.push(error.message));
  await page.goto("/");
  await page.evaluate(() => document.fonts.ready);
  await expect(page.getByText("REAL PEOPLE. REAL CONVERSATIONS.", { exact: true })).toHaveCount(0);
  await expect(page.getByRole("heading", { name: "Coming soon", exact: true })).not.toBeVisible();
  const shell = await page.locator(".phone-shell").boundingBox();
  expect(shell?.height).toBeLessThan(445);
  expect(await page.locator(".phone-screen").evaluate(element => element.scrollHeight - element.clientHeight)).toBeLessThanOrEqual(1);
  await expect(page.locator(".preview-host img")).toHaveCount(2);
  await page.waitForFunction(() => [...document.images].filter(image => image.getBoundingClientRect().top < window.innerHeight).every(image => image.complete && image.naturalWidth > 0));
  if (info.project.name === "desktop") {
    const copy = await page.locator(".hero-copy").boundingBox();
    const phone = await page.locator(".phone-scene").boundingBox();
    expect(Math.abs((copy!.y + copy!.height / 2) - (phone!.y + phone!.height / 2))).toBeLessThan(2);
  }
  await page.screenshot({ path: info.outputPath("homepage.png"), fullPage: true });
  expect(errors).toEqual([]);
});

test("support questions work with a keyboard", async ({ page }) => {
  await page.goto("/support");
  const question = page.locator("summary").filter({ hasText: "How do I delete my account?" });
  await question.focus();
  await page.keyboard.press("Enter");
  await expect(page.getByRole("link", { name: "account deletion guide" })).toBeVisible();
  await page.keyboard.press("Enter");
  await expect(page.getByRole("link", { name: "account deletion guide" })).not.toBeVisible();
});

test("contact and deletion help use the confirmed support address", async ({ page }) => {
  await page.goto("/contact");
  await expect(page.getByRole("link", { name: "Send an email" })).toHaveAttribute("href", /^mailto:support@dilki\.in\?/);
  await expect(page.getByRole("link", { name: "support@dilki.in", exact: true }).first()).toHaveAttribute("href", "mailto:support@dilki.in");
  await page.goto("/delete-account");
  await expect(page.getByRole("link", { name: "Request deletion help" })).toHaveAttribute("href", /subject=Account\+deletion\+request/);
});

test("mobile navigation closes after selecting a page", async ({ page }, info) => {
  test.skip(info.project.name !== "mobile");
  await page.goto("/");
  const toggle = page.getByRole("button", { name: "Open navigation" });
  await toggle.click();
  await expect(page.getByRole("navigation", { name: "Mobile navigation" })).toBeVisible();
  await page.getByRole("navigation", { name: "Mobile navigation" }).getByRole("link", { name: "Contact", exact: true }).click();
  await expect(page).toHaveURL(/\/contact\/?$/);
  await expect(page.getByRole("navigation", { name: "Mobile navigation" })).not.toBeVisible();
  await expect(toggle).toHaveAttribute("aria-expanded", "false");
});

test("all routes fit small phones and tablets", async ({ page }, info) => {
  test.skip(info.project.name !== "desktop");
  for (const width of [320, 768, 1024]) {
    await page.setViewportSize({ width, height: 900 });
    for (const [route] of routes) {
      await page.goto(route);
      await noOverflow(page);
    }
  }
});

test("unknown routes return 404 and offer a home link", async ({ page }) => {
  const response = await page.goto("/this-page-does-not-exist");
  expect(response?.status()).toBe(404);
  await expect(page.getByRole("link", { name: "Back to Dilki" })).toHaveAttribute("href", "/");
});

test("static hosting serves the social image and security headers", async ({ request }) => {
  const page = await request.get("/");
  expect(page.headers()["x-content-type-options"]).toBe("nosniff");
  expect(page.headers()["x-frame-options"]).toBe("DENY");
  const image = await request.get("/opengraph-image");
  expect(image.status()).toBe(200);
  expect(image.headers()["content-type"]).toContain("image/png");
  expect((await image.body()).subarray(1, 4).toString()).toBe("PNG");
});
