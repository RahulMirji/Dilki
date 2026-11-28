import {
  Inject,
  Injectable,
  OnModuleDestroy,
  OnModuleInit,
} from "@nestjs/common";
import { Pool } from "pg";
import { Environment } from "../../../platform/config/environment.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";

@Injectable()
export class AdminDatabase implements OnModuleInit, OnModuleDestroy {
  private readonly connection?: Pool;
  constructor(@Inject(Environment) env: Environment) {
    if (env.values.ADMIN_DATABASE_URL?.trim()) {
      this.connection = new Pool({
        connectionString: env.values.ADMIN_DATABASE_URL,
        max: 3,
        connectionTimeoutMillis: 2000,
        statement_timeout: 10000,
      });
    }
  }
  get pool(): Pool {
    if (!this.connection) throw new ApiError("ADMIN_UNAVAILABLE", 503);
    return this.connection;
  }
  async onModuleInit() {
    if (!this.connection) return;
    const {
      rows: [role],
    } = await this.pool.query(`SELECT current_user AS name,
      r.rolsuper OR r.rolbypassrls OR r.rolcreatedb OR r.rolcreaterole
      OR has_schema_privilege(current_user,'public','CREATE')
      OR has_table_privilege(current_user,'admins','INSERT,UPDATE,DELETE,TRUNCATE')
      OR has_table_privilege(current_user,'admin_auth_events','UPDATE,DELETE,TRUNCATE')
      OR has_table_privilege(current_user,'host_verification_events','UPDATE,DELETE,TRUNCATE')
      OR has_table_privilege(current_user,'host_verifications','DELETE,TRUNCATE')
      OR has_column_privilege(current_user,'users','status','UPDATE') AS unsafe
      FROM pg_roles r WHERE r.rolname=current_user`);
    if (!/^dilki_admin(?:_[a-z0-9_]+)?$/.test(role?.name ?? "") || role.unsafe)
      throw new Error(
        "ADMIN_DATABASE_URL must use a restricted dilki_admin login; run admin:grant.",
      );
    await this.pool.query("SELECT id FROM admin_sessions LIMIT 0");
  }
  async onModuleDestroy() {
    await this.connection?.end();
  }
}
