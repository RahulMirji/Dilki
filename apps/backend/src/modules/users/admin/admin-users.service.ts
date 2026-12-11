import { Inject, Injectable } from "@nestjs/common";
import { createHash } from "node:crypto";
import { isUUID } from "class-validator";
import { AdminDatabase, type AdminRequest } from "../../admin-access/index.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import type {
  AdminUserAction,
  AdminUserCommand,
  AdminUserPageQuery,
  AdminUsersQuery,
  AdminIssueWarning,
  AdminUserReceipt,
} from "./admin-users.dto.js";

type Principal = AdminRequest["admin"];
type RecordPage = {
  items: { id: string; created_at: string }[];
  server_time: string;
};
type Resource =
  | "list"
  | "lookup"
  | "detail"
  | "calls"
  | "sessions"
  | "warnings"
  | "events"
  | "operation"
  | "insights"
  | "purchases"
  | "financial";
type Cursor = { scope: string; time: string; id: string };

@Injectable()
export class AdminUsersService {
  constructor(@Inject(AdminDatabase) private readonly db: AdminDatabase) {}

  private failure(error: unknown): never {
    if (error instanceof ApiError) throw error;
    const candidate = error as { code?: string; message?: string };
    const code = candidate.message?.split("\n")[0];
    const statuses: Record<string, number> = {
      ADMIN_USERS_FORBIDDEN: 403,
      ADMIN_USER_NOT_FOUND: 404,
      ADMIN_OPERATION_NOT_FOUND: 404,
      ADMIN_USER_CONFLICT: 409,
      ADMIN_OPERATION_CONFLICT: 409,
      ADMIN_ACTION_UNAVAILABLE: 409,
      VALIDATION_FAILED: 422,
      CALL_NOT_FOUND: 404,
      CALL_NOT_ENDED: 409,
      STRIKE_NOT_FOUND: 404,
    };
    if (code && statuses[code]) throw new ApiError(code, statuses[code]);
    if (["22P02", "22007", "22008", "22003"].includes(candidate.code ?? ""))
      throw new ApiError("VALIDATION_FAILED", 422);
    if (["55P03", "40P01", "57014", "40001"].includes(candidate.code ?? ""))
      throw new ApiError("ADMIN_USER_BUSY", 503, null, 2);
    throw error;
  }
  private uuid(value: string) {
    if (!isUUID(value)) throw new ApiError("VALIDATION_FAILED", 422);
    return value.toLowerCase();
  }
  private async read<T>(
    principal: Principal,
    resource: Resource,
    query: object,
  ): Promise<T> {
    try {
      const { rows } = await this.db.pool.query<{ data: T }>(
        "SELECT admin_users_read($1::uuid,$2,$3,$4::jsonb) data",
        [
          principal.session_id,
          principal.token_hash,
          resource,
          JSON.stringify(query),
        ],
      );
      return rows[0].data;
    } catch (error) {
      return this.failure(error);
    }
  }
  private pagination(
    resource: Resource,
    filters: object,
    query: AdminUserPageQuery,
  ) {
    const scope = createHash("sha256")
      .update(JSON.stringify({ resource, ...filters }))
      .digest("hex");
    let after_time: string | undefined, after_id: string | undefined;
    if (query.cursor) {
      try {
        const value = JSON.parse(
          Buffer.from(query.cursor, "base64url").toString(),
        ) as Cursor;
        if (
          value.scope !== scope ||
          !isUUID(value.id) ||
          typeof value.time !== "string" ||
          !Number.isFinite(Date.parse(value.time))
        )
          throw new Error();
        after_time = value.time;
        after_id = value.id;
      } catch {
        throw new ApiError("VALIDATION_FAILED", 422);
      }
    }
    return { scope, after_time, after_id, limit: query.limit ?? 25 };
  }
  private async page(
    principal: Principal,
    resource: Resource,
    filters: object,
    query: AdminUserPageQuery,
  ) {
    const pagination = this.pagination(resource, filters, query);
    const data = await this.read<RecordPage>(principal, resource, {
      ...filters,
      ...pagination,
    });
    const hasNext = data.items.length > pagination.limit;
    const items = data.items.slice(0, pagination.limit);
    const last = items.at(-1);
    const next_cursor =
      hasNext && last
        ? Buffer.from(
            JSON.stringify({
              scope: pagination.scope,
              time: last.created_at,
              id: last.id,
            }),
          ).toString("base64url")
        : null;
    return { ...data, items, next_cursor };
  }
  list(principal: Principal, query: AdminUsersQuery) {
    const text = query.query?.trim() || undefined;
    if (text && /\+|^\d{10,13}$/.test(text))
      throw new ApiError("VALIDATION_FAILED", 422);
    if (
      query.from &&
      query.to &&
      Date.parse(query.from) >= Date.parse(query.to)
    )
      throw new ApiError("VALIDATION_FAILED", 422);
    return this.page(
      principal,
      "list",
      {
        query: text,
        role: query.role,
        status: query.status,
        payment: query.payment,
        from: query.from,
        to: query.to,
      },
      query,
    );
  }
  lookup(principal: Principal, phone: string) {
    return this.page(principal, "lookup", { phone }, { limit: 25 });
  }
  insights(principal: Principal) {
    return this.read(principal, "insights", {});
  }
  detail(principal: Principal, account: string) {
    return this.read(principal, "detail", { account_id: this.uuid(account) });
  }
  section(
    principal: Principal,
    account: string,
    resource: "calls" | "sessions" | "warnings" | "events" | "purchases",
    query: AdminUserPageQuery,
  ) {
    return this.page(
      principal,
      resource,
      { account_id: this.uuid(account) },
      query,
    );
  }
  financial(principal: Principal, account: string) {
    return this.read(principal, "financial", {
      account_id: this.uuid(account),
    });
  }
  operation(principal: Principal, account: string, id: string, byKey = false) {
    return this.read<AdminUserReceipt>(principal, "operation", {
      account_id: this.uuid(account),
      [byKey ? "request_key" : "operation_id"]: this.uuid(id),
    });
  }
  private async command(
    principal: Principal,
    account: string,
    body: object,
    warning = false,
  ): Promise<AdminUserReceipt> {
    try {
      // Both function names are fixed internal choices, never request-provided SQL.
      const fn = warning ? "admin_users_warning" : "admin_users_action";
      const { rows } = await this.db.pool.query<{ data: AdminUserReceipt }>(
        `SELECT ${fn}($1::uuid,$2,$3::uuid,$4::jsonb) data`,
        [
          principal.session_id,
          principal.token_hash,
          this.uuid(account),
          JSON.stringify(body),
        ],
      );
      return rows[0].data;
    } catch (error) {
      return this.failure(error);
    }
  }
  action(principal: Principal, account: string, body: AdminUserAction) {
    return this.command(principal, account, {
      ...body,
      private_note: body.private_note.trim(),
    });
  }
  issueWarning(principal: Principal, account: string, body: AdminIssueWarning) {
    return this.command(
      principal,
      account,
      {
        ...body,
        private_note: body.private_note.trim(),
        action: "ISSUE_WARNING",
      },
      true,
    );
  }
  reverseWarning(
    principal: Principal,
    account: string,
    warning: string,
    body: AdminUserCommand,
  ) {
    return this.command(
      principal,
      account,
      {
        ...body,
        private_note: body.private_note.trim(),
        action: "REVERSE_WARNING",
        warning_id: this.uuid(warning),
      },
      true,
    );
  }
}
