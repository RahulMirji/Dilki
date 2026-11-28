import { hash, verify, Algorithm } from "@node-rs/argon2";

const options = {
  algorithm: Algorithm.Argon2id,
  memoryCost: 19456,
  timeCost: 2,
  parallelism: 1,
};
export function hashAdminPassword(password: string) {
  return hash(password, options);
}
export function verifyAdminPassword(encoded: string, password: string) {
  return verify(encoded, password, options);
}
