import { mkdirSync, writeFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { createApp } from '../src/bootstrap.js';
import { backendRoot } from '../src/platform/config/environment.js';
import { openapi } from '../src/platform/openapi/openapi.js';

export function writeContract(document: ReturnType<typeof openapi>) {
  const directory = resolve(backendRoot, '../../packages/contracts');
  mkdirSync(directory, { recursive: true });
  writeFileSync(resolve(directory, 'openapi.yaml'), JSON.stringify(document, null, 2) + '\n');
  const methods: string[] = [];
  for (const [path, item] of Object.entries(document.paths)) {
    for (const method of ['get', 'post'] as const) {
      const operation = item?.[method];
      if (!operation?.operationId) continue;
      const request = Boolean(operation.requestBody);
      const empty = Object.keys(operation.responses).includes('204');
      const publicRoute = !operation.security?.length;
      methods.push(`  Future<${empty ? 'void' : 'Object?'}> ${operation.operationId}(${request ? 'Map<String, Object?> body, ' : ''}{Map<String, String> headers = const {}}) async {
    ${empty ? '' : 'final response = '}await _dio.request<Object?>(
      '${path.replace(/^\/v1/, '')}',
      ${request ? 'data: body,' : ''}
      options: Options(method: '${method.toUpperCase()}', headers: headers, extra: {'auth': ${publicRoute ? 'false' : "!headers.containsKey('Authorization')"}}),
    );
    ${empty ? '' : 'return response.data;'}
  }`);
    }
  }
  const output = resolve(directory, 'clients/dart/lib');
  mkdirSync(output, { recursive: true });
  writeFileSync(
    resolve(output, 'dilki_auth_client.dart'),
    `// Generated from packages/contracts/openapi.yaml. Regenerate with pnpm --filter @dilki/backend contract.
import 'package:dio/dio.dart';

class DilkiAuthClient {
  DilkiAuthClient(this._dio);
  final Dio _dio;

${methods.join('\n\n')}
}
`.replace(/[ \t]+\n/g, '\n'),
  );
}

if (process.argv[1]?.endsWith('/openapi.js')) {
  const app = await createApp(false);
  try {
    writeContract(openapi(app));
  } finally {
    await app.close();
  }
}
