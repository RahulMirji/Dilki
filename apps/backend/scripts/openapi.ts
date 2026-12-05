import { mkdirSync, writeFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { createApp } from '../src/bootstrap.js';
import { backendRoot } from '../src/platform/config/environment.js';
import { httpMethods, openapi } from '../src/platform/openapi/openapi.js';

export function writeContract(document: ReturnType<typeof openapi>) {
  const directory = resolve(backendRoot, '../../packages/contracts');
  mkdirSync(directory, { recursive: true });
  writeFileSync(resolve(directory, 'openapi.yaml'), JSON.stringify(document, null, 2) + '\n');
  const output = resolve(directory, 'clients/dart/lib');
  mkdirSync(output, { recursive: true });
  writeFileSync(resolve(output, 'dilki_auth_client.dart'), dartClient(document));
}

export function dartClient(document: ReturnType<typeof openapi>) {
  const methods: string[] = [];
  for (const [path, item] of Object.entries(document.paths)) {
    // The mobile transport must never send mobile credentials to the separate admin API.
    if (path.startsWith('/admin/v1/') || path.startsWith('/v1/webhooks/')) continue;
    for (const method of httpMethods) {
      const operation = item?.[method];
      if (!operation?.operationId) continue;
      const request = Boolean(operation.requestBody);
      const empty = Object.keys(operation.responses).includes('204');
      const publicRoute = !operation.security?.length;
      const binary = Object.values(operation.responses).some(
        (response) =>
          response &&
          'content' in response &&
          Object.keys(response.content ?? {}).some((type) => type.startsWith('image/')),
      );
      const pathParameters = [...path.matchAll(/\{([A-Za-z_][A-Za-z0-9_]*)\}/g)].map(
        (match) => match[1],
      );
      const hasQuery = operation.parameters?.some(
        (parameter) => !('$ref' in parameter) && parameter.in === 'query',
      );
      const route = path
        .replace(/^\/v1/, '')
        .replace(/\{([^}]+)\}/g, (_, name: string) => '${Uri.encodeComponent(' + name + ')}');
      const args = [
        ...pathParameters.map((name) => `String ${name}`),
        ...(request ? ['Map<String, Object?> body'] : []),
      ];
      methods.push(`  Future<${empty ? 'void' : binary ? 'ResponseBody?' : 'Object?'}> ${operation.operationId}(${args.length ? args.join(', ') + ', ' : ''}{Map<String, String> headers = const {}${hasQuery ? ', Map<String, Object?> query = const {}' : ''}}) async {
    ${empty ? '' : 'final response = '}await _dio.request<${binary ? 'ResponseBody' : 'Object?'}>(
      '${route}',
      ${request ? 'data: body,' : ''}
${hasQuery ? '      queryParameters: query,\n' : ''}      options: Options(${binary ? 'responseType: ResponseType.stream, ' : ''}method: '${method.toUpperCase()}', headers: headers, extra: {'auth': ${publicRoute ? 'false' : "!headers.containsKey('Authorization')"}}),
    );
    ${empty ? '' : 'return response.data;'}
  }`);
    }
  }
  return `// Generated from packages/contracts/openapi.yaml. Regenerate with pnpm --filter @dilki/backend contract.
import 'package:dio/dio.dart';

class DilkiAuthClient {
  DilkiAuthClient(this._dio);
  final Dio _dio;

${methods.join('\n\n')}
}
`.replace(/[ \t]+\n/g, '\n');
}

if (process.argv[1]?.endsWith('/openapi.js')) {
  const app = await createApp(false);
  try {
    writeContract(openapi(app));
  } finally {
    await app.close();
  }
}
