import type { NextConfig } from "next";

const basePath =
  process.env.ADMIN_BASE_PATH || "/paper-moon-6d81c47f9a234e0bb57a02c1398de645";
if (!/^\/[a-z0-9][a-z0-9-]{15,95}$/.test(basePath)) {
  throw new Error(
    "ADMIN_BASE_PATH must be one lowercase URL segment, 16–96 characters long.",
  );
}

const config: NextConfig = {
  basePath,
  output: "standalone",
  poweredByHeader: false,
  env: { NEXT_PUBLIC_ADMIN_BASE_PATH: basePath },
  async headers() {
    return [
      {
        source: "/:path*",
        headers: [
          { key: "X-Robots-Tag", value: "noindex, nofollow, noarchive" },
          { key: "X-Content-Type-Options", value: "nosniff" },
          { key: "X-Frame-Options", value: "DENY" },
          { key: "Referrer-Policy", value: "no-referrer" },
          {
            key: "Permissions-Policy",
            value: "camera=(), microphone=(), geolocation=()",
          },
        ],
      },
    ];
  },
};
export default config;
