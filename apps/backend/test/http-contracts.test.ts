import 'reflect-metadata';
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { preferredLanguage } from '../src/platform/http/accept-language.js';
import { dartClient } from '../scripts/openapi.js';
import type { openapi } from '../src/platform/openapi/openapi.js';

test('language negotiation honors weights, supported fallbacks, exclusions and equal-weight order', () => {
  const supported = ['en', 'hi', 'kn', 'ta', 'te'] as const;
  for (const [header, expected] of [
    ['mr-IN, hi-IN;q=0.9, en;q=0.8', 'hi'],
    ['en;q=0.2, ta-IN;q=1', 'ta'],
    ['te;q=0, hi;q=0.8', 'hi'],
    ['kn-IN;q=0.8, hi;q=0.8', 'kn'],
    ['hi;q=broken, en;q=0.5', 'en'],
    ['fr, *;q=0.1', 'en'],
  ] as const)
    assert.equal(preferredLanguage(header, supported, 'en'), expected);
});

test('Dart transport includes PATCH, PUT and DELETE operations with their request and response semantics', () => {
  const document: ReturnType<typeof openapi> = {
    openapi: '3.1.0',
    info: { title: 'Contract fixture', version: '1' },
    paths: {
      '/v1/users/{id}': {
        patch: {
          operationId: 'updateUser',
          security: [{ bearer: [] }],
          requestBody: { content: { 'application/json': { schema: { type: 'object' } } } },
          responses: { '200': { description: 'Updated' } },
        },
        put: {
          operationId: 'replaceUser',
          security: [{ bearer: [] }],
          requestBody: { content: { 'application/json': { schema: { type: 'object' } } } },
          responses: { '200': { description: 'Replaced' } },
        },
        delete: {
          operationId: 'deleteUser',
          security: [{ bearer: [] }],
          responses: { '204': { description: 'Deleted' } },
        },
      },
    },
  };
  const generated = dartClient(document);
  for (const [operation, method] of [
    ['updateUser', 'PATCH'],
    ['replaceUser', 'PUT'],
    ['deleteUser', 'DELETE'],
  ]) {
    assert(generated.includes(operation! + '(String id'));
    assert(generated.includes("method: '" + method + "'"));
  }
  assert(generated.includes('Future<void> deleteUser'));
  assert(generated.includes('Uri.encodeComponent(id)'));
  assert.equal((generated.match(/data: body/g) ?? []).length, 2);
});
