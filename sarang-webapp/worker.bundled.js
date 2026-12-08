var __defProp = Object.defineProperty;
var __export = (target, all) => {
  for (var name in all)
    __defProp(target, name, { get: all[name], enumerable: true });
};

// node_modules/jose/dist/webapi/lib/buffer_utils.js
var encoder = new TextEncoder();
var decoder = new TextDecoder();
var strictDecoder = new TextDecoder("utf-8", { fatal: true });
var UINT32_RANGE = 2 ** 32;
function concat(...buffers) {
  const size = buffers.reduce((acc, { length }) => acc + length, 0), buf = new Uint8Array(size);
  let i = 0;
  for (const buffer of buffers)
    buf.set(buffer, i), i += buffer.length;
  return buf;
}
var NON_ASCII = /[^\x00-\x7f]/;
function encode(string) {
  if (typeof string == "string" && string.length >= 128) {
    if (NON_ASCII.test(string))
      throw new TypeError("non-ASCII string encountered in encode()");
    return encoder.encode(string);
  }
  const bytes = new Uint8Array(string.length);
  for (let i = 0; i < string.length; i++) {
    const code = string.charCodeAt(i);
    if (code > 127)
      throw new TypeError("non-ASCII string encountered in encode()");
    bytes[i] = code;
  }
  return bytes;
}
function decodeBase64(encoded, url = false) {
  if (Uint8Array.fromBase64)
    return Uint8Array.fromBase64(encoded, { alphabet: url ? "base64url" : "base64" });
  if (url) {
    if (encoded.includes("+") || encoded.includes("/"))
      throw new TypeError("Invalid base64url");
    encoded = encoded.replace(/-/g, "+").replace(/_/g, "/");
  }
  const binary = atob(encoded), bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++)
    bytes[i] = binary.charCodeAt(i);
  return bytes;
}

// node_modules/jose/dist/webapi/util/errors.js
var errors_exports = {};
__export(errors_exports, {
  JOSEAlgNotAllowed: () => JOSEAlgNotAllowed,
  JOSEError: () => JOSEError,
  JOSENotSupported: () => JOSENotSupported,
  JWEDecryptionFailed: () => JWEDecryptionFailed,
  JWEInvalid: () => JWEInvalid,
  JWKInvalid: () => JWKInvalid,
  JWKSInvalid: () => JWKSInvalid,
  JWKSMultipleMatchingKeys: () => JWKSMultipleMatchingKeys,
  JWKSNoMatchingKey: () => JWKSNoMatchingKey,
  JWKSTimeout: () => JWKSTimeout,
  JWSInvalid: () => JWSInvalid,
  JWSSignatureVerificationFailed: () => JWSSignatureVerificationFailed,
  JWTClaimValidationFailed: () => JWTClaimValidationFailed,
  JWTExpired: () => JWTExpired,
  JWTInvalid: () => JWTInvalid
});
var JOSEError = class extends Error {
  static code = "ERR_JOSE_GENERIC";
  code = "ERR_JOSE_GENERIC";
  constructor(message2, options) {
    super(message2, options), this.name = this.constructor.name, Error.captureStackTrace?.(this, this.constructor);
  }
};
var JWTClaimValidationFailed = class extends JOSEError {
  static code = "ERR_JWT_CLAIM_VALIDATION_FAILED";
  code = "ERR_JWT_CLAIM_VALIDATION_FAILED";
  claim;
  reason;
  payload;
  constructor(message2, payload, claim = "unspecified", reason = "unspecified") {
    super(message2, { cause: { claim, reason, payload } }), this.claim = claim, this.reason = reason, this.payload = payload;
  }
};
var JWTExpired = class extends JOSEError {
  static code = "ERR_JWT_EXPIRED";
  code = "ERR_JWT_EXPIRED";
  claim;
  reason;
  payload;
  constructor(message2, payload, claim = "unspecified", reason = "unspecified") {
    super(message2, { cause: { claim, reason, payload } }), this.claim = claim, this.reason = reason, this.payload = payload;
  }
};
var JOSEAlgNotAllowed = class extends JOSEError {
  static code = "ERR_JOSE_ALG_NOT_ALLOWED";
  code = "ERR_JOSE_ALG_NOT_ALLOWED";
};
var JOSENotSupported = class extends JOSEError {
  static code = "ERR_JOSE_NOT_SUPPORTED";
  code = "ERR_JOSE_NOT_SUPPORTED";
};
var JWEDecryptionFailed = class extends JOSEError {
  static code = "ERR_JWE_DECRYPTION_FAILED";
  code = "ERR_JWE_DECRYPTION_FAILED";
  constructor(message2 = "decryption operation failed", options) {
    super(message2, options);
  }
};
var JWEInvalid = class extends JOSEError {
  static code = "ERR_JWE_INVALID";
  code = "ERR_JWE_INVALID";
};
var JWSInvalid = class extends JOSEError {
  static code = "ERR_JWS_INVALID";
  code = "ERR_JWS_INVALID";
};
var JWTInvalid = class extends JOSEError {
  static code = "ERR_JWT_INVALID";
  code = "ERR_JWT_INVALID";
};
var JWKInvalid = class extends JOSEError {
  static code = "ERR_JWK_INVALID";
  code = "ERR_JWK_INVALID";
};
var JWKSInvalid = class extends JOSEError {
  static code = "ERR_JWKS_INVALID";
  code = "ERR_JWKS_INVALID";
};
var JWKSNoMatchingKey = class extends JOSEError {
  static code = "ERR_JWKS_NO_MATCHING_KEY";
  code = "ERR_JWKS_NO_MATCHING_KEY";
  constructor(message2 = "no applicable key found in the JSON Web Key Set", options) {
    super(message2, options);
  }
};
var JWKSMultipleMatchingKeys = class extends JOSEError {
  [Symbol.asyncIterator] = async function* () {
  };
  static code = "ERR_JWKS_MULTIPLE_MATCHING_KEYS";
  code = "ERR_JWKS_MULTIPLE_MATCHING_KEYS";
  constructor(message2 = "multiple matching keys found in the JSON Web Key Set", options) {
    super(message2, options);
  }
};
var JWKSTimeout = class extends JOSEError {
  static code = "ERR_JWKS_TIMEOUT";
  code = "ERR_JWKS_TIMEOUT";
  constructor(message2 = "request timed out", options) {
    super(message2, options);
  }
};
var JWSSignatureVerificationFailed = class extends JOSEError {
  static code = "ERR_JWS_SIGNATURE_VERIFICATION_FAILED";
  code = "ERR_JWS_SIGNATURE_VERIFICATION_FAILED";
  constructor(message2 = "signature verification failed", options) {
    super(message2, options);
  }
};

// node_modules/jose/dist/webapi/util/base64url.js
var invalid = "The input to be decoded is not correctly encoded.";
function decode(input) {
  try {
    return decodeBase64(typeof input == "string" ? input : decoder.decode(input), true);
  } catch (cause) {
    throw new TypeError(invalid, { cause });
  }
}

// node_modules/jose/dist/webapi/lib/validate.js
function isObject(input) {
  if (typeof input != "object" || input === null || Object.prototype.toString.call(input) !== "[object Object]")
    return false;
  const prototype = Object.getPrototypeOf(input);
  return prototype === null || Object.getPrototypeOf(prototype) === null;
}
function isJwkSet(input) {
  return isObject(input) && Array.isArray(input.keys) && Array.from(input.keys).every(isObject);
}
function isDisjoint(...headers) {
  const parameters = /* @__PURE__ */ new Set();
  for (const header of headers)
    if (header)
      for (const parameter of Object.keys(header)) {
        if (parameters.has(parameter))
          return false;
        parameters.add(parameter);
      }
  return true;
}
function decodeBase64url(value, label, ErrorClass) {
  try {
    return decode(value);
  } catch (cause) {
    throw new ErrorClass(`Failed to base64url decode the ${label}`, { cause });
  }
}
function encodeAsciiMember(value, label, ErrorClass) {
  try {
    return encode(value);
  } catch (cause) {
    throw new ErrorClass(`The ${label} is not a valid base64url string`, { cause });
  }
}
function parseJoseHeader(encodedProtectedHeader, ErrorClass, message2) {
  let parsed;
  try {
    parsed = JSON.parse(strictDecoder.decode(decode(encodedProtectedHeader)));
  } catch (cause) {
    throw new ErrorClass(message2, { cause });
  }
  if (!isObject(parsed))
    throw new ErrorClass(message2);
  return parsed;
}
var JWS_RECOGNIZED = { __proto__: null, b64: true };
function validateAlgorithms(option, algorithms) {
  if (algorithms !== void 0 && (!Array.isArray(algorithms) || algorithms.some((s) => typeof s != "string")))
    throw new TypeError(`"${option}" option must be an array of strings`);
  return algorithms === void 0 ? void 0 : new Set(algorithms);
}
function validateCrit(Err, recognizedDefault, recognizedOption, protectedHeader, joseHeader) {
  if (joseHeader.crit !== void 0 && protectedHeader?.crit === void 0)
    throw new Err('"crit" (Critical) Header Parameter MUST be integrity protected');
  if (!protectedHeader || protectedHeader.crit === void 0)
    return [];
  if (!Array.isArray(protectedHeader.crit) || protectedHeader.crit.length === 0 || protectedHeader.crit.some((input) => typeof input != "string" || input.length === 0))
    throw new Err('"crit" (Critical) Header Parameter MUST be an array of non-empty strings when present');
  const recognized = recognizedOption === void 0 ? recognizedDefault : { __proto__: null, ...recognizedOption, ...recognizedDefault };
  for (const parameter of protectedHeader.crit) {
    if (!(parameter in recognized))
      throw new JOSENotSupported(`Extension Header Parameter "${parameter}" is not recognized`);
    if (!Object.hasOwn(joseHeader, parameter) || joseHeader[parameter] === void 0)
      throw new Err(`Extension Header Parameter "${parameter}" is missing`);
    if (recognized[parameter] && (!Object.hasOwn(protectedHeader, parameter) || protectedHeader[parameter] === void 0))
      throw new Err(`Extension Header Parameter "${parameter}" MUST be integrity protected`);
  }
  return protectedHeader.crit;
}
function validateB64(protectedHeader, extensions) {
  if (extensions.includes("b64")) {
    const b64 = protectedHeader.b64;
    if (typeof b64 != "boolean")
      throw new JWSInvalid('The "b64" (base64url-encode payload) Header Parameter must be a boolean');
    return b64;
  }
  return true;
}

// node_modules/jose/dist/webapi/lib/key.js
var tag = (key) => key[Symbol.toStringTag];
var jwkMatchesOp = (entry, key, usage) => {
  const { alg } = entry;
  if (key.use !== void 0) {
    const expected = usage === "sign" || usage === "verify" ? "sig" : "enc";
    if (key.use !== expected)
      throw new TypeError(`Invalid key for this operation, its "use" must be "${expected}" when present`);
  }
  if (key.kty === "AKP" && key.alg === void 0)
    throw new TypeError('missing "alg" (Algorithm) Parameter value');
  if (key.alg !== void 0 && key.alg !== alg)
    throw new TypeError(`Invalid key for this operation, its "alg" must be "${alg}" when present`);
  if (Array.isArray(key.key_ops)) {
    const expectedKeyOp = usage === "encrypt" || usage === "decrypt" ? entry.ops?.[usage === "encrypt" ? 0 : 1] : usage;
    if (expectedKeyOp && !key.key_ops.includes(expectedKeyOp))
      throw new TypeError(`Invalid key for this operation, its "key_ops" must include "${expectedKeyOp}" when present`);
  }
};
async function prepareKey(entry, key, usage) {
  const { alg, secret } = entry, requiresPrivateKey = usage === "decrypt" || usage === "sign";
  if (secret && key instanceof Uint8Array)
    return key;
  let normalized, keyObject;
  if (isObject(key)) {
    if (normalized = normalizeJwk(key), typeof normalized.kty != "string")
      throw invalidKeyType(alg, key, secret);
    if (!(secret ? normalized.kty === "oct" && typeof normalized.k == "string" : normalized.kty !== "oct" && (requiresPrivateKey ? normalized.kty === "AKP" && typeof normalized.priv == "string" || typeof normalized.d == "string" : normalized.d === void 0 && normalized.priv === void 0)))
      throw new TypeError(secret ? 'JSON Web Key for symmetric algorithms must have JWK "kty" (Key Type) equal to "oct" and the JWK "k" (Key Value) present' : `JSON Web Key for this operation must be a ${requiresPrivateKey ? "private" : "public"} JWK`);
    if (jwkMatchesOp(entry, normalized, usage), normalized.kty === "oct")
      return decode(normalized.k);
    if (!Object.isFrozen(key)) {
      const { key_ops } = key;
      Array.isArray(key_ops) && Object.freeze(key_ops), Object.freeze(key);
    }
  } else {
    if (!isKeyLike(key))
      throw invalidKeyType(alg, key, secret);
    const expectedType = secret ? "secret" : requiresPrivateKey ? "private" : "public";
    if (key.type !== expectedType && (secret || ["secret", "public", "private"].includes(key.type)))
      throw new TypeError(`${tag(key)} instances must be of type "${expectedType}" for the ${alg} algorithm`);
    if (isCryptoKey(key))
      return key;
    if (keyObject = key, keyObject.type === "secret")
      return keyObject.export();
  }
  cache ||= /* @__PURE__ */ new WeakMap();
  const cacheKey = key;
  let cached = cache.get(cacheKey);
  if (cached?.[alg])
    return cached[alg];
  if (cached || cache.set(cacheKey, cached = {}), keyObject && typeof keyObject.toCryptoKey == "function") {
    const isPublic = keyObject.type === "public", crv = nist[keyObject.asymmetricKeyDetails?.namedCurve], params = entry.resolve?.({ crv, asymmetricKeyType: keyObject.asymmetricKeyType }) ?? entry.subtle;
    return cached[alg] = keyObject.toCryptoKey(params, isPublic, entry.usages[isPublic ? 0 : 1]);
  }
  return normalized ??= keyObject.export({ format: "jwk" }), normalized.alg = alg, cached[alg] = await jwkToKey(entry, normalized);
}
var cache;
var nist = {
  __proto__: null,
  prime256v1: "P-256",
  secp384r1: "P-384",
  secp521r1: "P-521"
};
var isCryptoKey = (key) => {
  if (key?.[Symbol.toStringTag] === "CryptoKey")
    return true;
  try {
    return key instanceof CryptoKey;
  } catch {
    return false;
  }
};
var isKeyObject = (key) => key?.[Symbol.toStringTag] === "KeyObject";
var isKeyLike = (key) => isCryptoKey(key) || isKeyObject(key);
function message(msg, actual, ...types) {
  if (types.length > 2) {
    const last = types.pop();
    msg += `one of type ${types.join(", ")}, or ${last}.`;
  } else types.length === 2 ? msg += `one of type ${types[0]} or ${types[1]}.` : msg += `of type ${types[0]}.`;
  return actual == null ? msg += ` Received ${actual}` : typeof actual == "function" && actual.name ? msg += ` Received function ${actual.name}` : typeof actual == "object" && actual != null && actual.constructor?.name && (msg += ` Received an instance of ${actual.constructor.name}`), msg;
}
function invalidKeyType(alg, actual, secret) {
  const types = ["CryptoKey", "KeyObject", "JSON Web Key"];
  return secret && types.push("Uint8Array"), new TypeError(message(`Key for the ${alg} algorithm must be `, actual, ...types));
}
var unusable = (name, prop = "algorithm.name") => new TypeError(`CryptoKey does not support this operation, its ${prop} must be ${name}`);
function checkUsage(key, usage) {
  if (usage && !key.usages.includes(usage))
    throw new TypeError(`CryptoKey does not support this operation, its usages must include ${usage}.`);
}
function checkModulusLength(alg, key) {
  const { modulusLength } = key.algorithm;
  if (typeof modulusLength != "number" || modulusLength < 2048)
    throw new TypeError(`${alg} requires key modulusLength to be 2048 bits or larger`);
}
function checkCryptoKey(key, expected, usage) {
  const algorithm = key.algorithm;
  if (algorithm.name !== expected.name)
    throw unusable(expected.name);
  if (expected.hash && algorithm.hash?.name !== expected.hash)
    throw unusable(expected.hash, "algorithm.hash");
  if (expected.namedCurve && algorithm.namedCurve !== expected.namedCurve)
    throw unusable(expected.namedCurve, "algorithm.namedCurve");
  if (expected.length !== void 0 && algorithm.length !== expected.length)
    throw unusable(expected.length, "algorithm.length");
  checkUsage(key, usage);
}
function snapshotJwk(jwk) {
  return { __proto__: null, ...jwk };
}
function normalizeJwk(jwk) {
  const normalized = snapshotJwk(jwk);
  if (normalized.ext !== void 0 && typeof normalized.ext != "boolean")
    throw new TypeError('"ext" (Extractable) Parameter must be a boolean');
  if (normalized.key_ops !== void 0) {
    const value = normalized.key_ops, keyOps = Array.isArray(value) ? [...value] : void 0;
    if (!keyOps || keyOps.some((operation) => typeof operation != "string") || new Set(keyOps).size !== keyOps.length)
      throw new TypeError('"key_ops" (Key Operations) Parameter must be an array of unique strings');
    normalized.key_ops = keyOps;
  }
  return normalized;
}
async function jwkToKey(entry, jwk, extractable) {
  if (!entry.kty.includes(jwk.kty))
    throw new JOSENotSupported('Invalid or unsupported JWK "alg" (Algorithm) Parameter value');
  const algorithm = entry.resolve?.({ kty: jwk.kty, crv: jwk.crv }) ?? entry.subtle, isPrivate = !!(jwk.d || jwk.priv), keyData = { ...jwk, ext: extractable ?? jwk.ext };
  return keyData.kty !== "AKP" && delete keyData.alg, delete keyData.use, crypto.subtle.importKey("jwk", keyData, algorithm, keyData.ext ?? !isPrivate, jwk.key_ops ?? entry.usages[isPrivate ? 1 : 0]);
}
async function rawKey(key, expected, usage, extractable = false) {
  return key instanceof Uint8Array && (key = await crypto.subtle.importKey("raw", key, expected, extractable, [usage])), checkCryptoKey(key, expected, usage), key;
}

// node_modules/jose/dist/webapi/lib/key_descriptor.js
function table(entries) {
  const out = { __proto__: null };
  for (const alg in entries)
    out[alg] = { ...entries[alg], alg };
  return out;
}

// node_modules/jose/dist/webapi/lib/jws_algorithms.js
var sig = [["verify"], ["sign"]];
function hmac(bits) {
  const subtle = { name: "HMAC", hash: `SHA-${bits}` };
  return { kty: ["oct"], secret: true, subtle, signing: subtle, usages: sig };
}
function rsa(bits, saltLength) {
  const subtle = { name: saltLength ? "RSA-PSS" : "RSASSA-PKCS1-v1_5", hash: `SHA-${bits}` };
  return {
    kty: ["RSA"],
    subtle,
    signing: saltLength ? { ...subtle, saltLength } : subtle,
    usages: sig,
    minRsaBits: 2048
  };
}
function ecdsa(crv, bits) {
  return {
    kty: ["EC"],
    crv,
    rawKeyFormats: ["raw"],
    subtle: { name: "ECDSA", namedCurve: crv },
    signing: { name: "ECDSA", hash: `SHA-${bits}` },
    usages: sig
  };
}
function eddsa() {
  const subtle = { name: "Ed25519" };
  return {
    kty: ["OKP"],
    crv: "Ed25519",
    rawKeyFormats: ["raw"],
    subtle,
    signing: subtle,
    usages: sig
  };
}
function mldsa(parameterSet) {
  const subtle = { name: `ML-DSA-${parameterSet}` };
  return {
    kty: ["AKP"],
    rawKeyFormats: ["raw-public", "raw-seed"],
    subtle,
    signing: subtle,
    usages: sig
  };
}
var JWS = table({
  HS256: hmac(256),
  HS384: hmac(384),
  HS512: hmac(512),
  RS256: rsa(256),
  RS384: rsa(384),
  RS512: rsa(512),
  PS256: rsa(256, 32),
  PS384: rsa(384, 48),
  PS512: rsa(512, 64),
  ES256: ecdsa("P-256", 256),
  ES384: ecdsa("P-384", 384),
  ES512: ecdsa("P-521", 512),
  EdDSA: eddsa(),
  Ed25519: eddsa(),
  "ML-DSA-44": mldsa(44),
  "ML-DSA-65": mldsa(65),
  "ML-DSA-87": mldsa(87)
});
function jwsAlgorithm(alg) {
  const entry = typeof alg == "string" ? JWS[alg] : void 0;
  if (!entry)
    throw new JOSENotSupported(`alg ${alg} is not supported either by JOSE or your javascript runtime`);
  return entry;
}

// node_modules/jose/dist/webapi/lib/jws_verify.js
function prepareVerify(options) {
  return [options && validateAlgorithms("algorithms", options.algorithms), options?.crit];
}
function parseProtectedHeader(encodedProtectedHeader) {
  return encodedProtectedHeader === void 0 ? {} : parseJoseHeader(encodedProtectedHeader, JWSInvalid, "JWS Protected Header is invalid");
}
function encodeCompactUnencodedPayload(payload) {
  try {
    return encode(payload);
  } catch (cause) {
    throw new JWSInvalid("JWS Compact Serialization payload must use only ASCII characters", {
      cause
    });
  }
}
async function verifySignature(jws, shared, key, encodeUnencodedPayload, parsedProtected) {
  const { protected: encodedProtectedHeader, header, payload: inputPayload } = jws, protectedHeader = parsedProtected ?? parseProtectedHeader(encodedProtectedHeader);
  if (!isDisjoint(protectedHeader, header))
    throw new JWSInvalid("JWS Protected and JWS Unprotected Header Parameter names must be disjoint");
  const joseHeader = { ...protectedHeader, ...header }, b64 = validateB64(protectedHeader, validateCrit(JWSInvalid, JWS_RECOGNIZED, shared[1], protectedHeader, joseHeader)), { alg } = joseHeader;
  if (typeof alg != "string" || !alg)
    throw new JWSInvalid('JWS "alg" (Algorithm) Header Parameter missing or invalid');
  if (shared[0] && !shared[0].has(alg))
    throw new JOSEAlgNotAllowed('"alg" (Algorithm) Header Parameter value not allowed');
  if (b64) {
    if (typeof inputPayload != "string")
      throw new JWSInvalid("JWS Payload must be a string");
  } else if (typeof inputPayload != "string" && !(inputPayload instanceof Uint8Array))
    throw new JWSInvalid("JWS Payload must be a string or an Uint8Array instance");
  const signingPayload = b64 || typeof inputPayload != "string" ? inputPayload : encodeUnencodedPayload(inputPayload);
  let resolvedKey = false;
  typeof key == "function" && (key = await key(protectedHeader, jws), resolvedKey = true);
  const entry = jwsAlgorithm(alg), signingInput = concat(encodedProtectedHeader !== void 0 ? encode(encodedProtectedHeader) : new Uint8Array(), encode("."), typeof signingPayload == "string" ? shared[2] ??= encodeAsciiMember(signingPayload, "payload", JWSInvalid) : signingPayload), signature = decodeBase64url(jws.signature, "signature", JWSInvalid), verificationKey = await prepareKey(entry, key, "verify"), cryptoKey = await rawKey(verificationKey, entry.subtle, "verify");
  entry.minRsaBits && checkModulusLength(entry.alg, cryptoKey);
  let verified = false;
  try {
    verified = await crypto.subtle.verify(entry.signing, cryptoKey, signature, signingInput);
  } catch (cause) {
    throw new JWSSignatureVerificationFailed(void 0, { cause });
  }
  if (!verified)
    throw new JWSSignatureVerificationFailed();
  const result = { payload: typeof signingPayload == "string" ? decodeBase64url(signingPayload, "payload", JWSInvalid) : signingPayload };
  return encodedProtectedHeader !== void 0 && (result.protectedHeader = protectedHeader), header !== void 0 && (result.unprotectedHeader = header), resolvedKey ? [{ ...result, key: verificationKey }, b64] : [result, b64];
}
async function verifyCompact(jws, shared, key) {
  if (jws instanceof Uint8Array && (jws = decoder.decode(jws)), typeof jws != "string")
    throw new JWSInvalid("Compact JWS must be a string or Uint8Array");
  const { 0: protectedHeader, 1: payload, 2: signature, length } = jws.split(".");
  if (length !== 3)
    throw new JWSInvalid("Invalid Compact JWS");
  return verifySignature({ payload, protected: protectedHeader, signature }, shared, key, encodeCompactUnencodedPayload);
}

// node_modules/jose/dist/webapi/lib/jwt_claims_set.js
var epoch = (date) => Math.floor(date.getTime() / 1e3);
var multipliers = {
  s: 1,
  m: 60,
  h: 3600,
  d: 86400,
  w: 604800,
  y: 31557600
};
var REGEX = /^(\+|\-)? ?(\d+|\d+\.\d+) ?(seconds?|secs?|s|minutes?|mins?|m|hours?|hrs?|h|days?|d|weeks?|w|years?|yrs?|y)(?: (ago|from now))?$/i;
var checkFailed = "check_failed";
function invalidDuration() {
  throw new TypeError("Invalid time period format");
}
function secs(str) {
  typeof str != "string" && invalidDuration();
  const matched = REGEX.exec(str);
  (!matched || matched[4] && matched[1]) && invalidDuration();
  const value = parseFloat(matched[2]), durationSeconds = Math.round(value * multipliers[matched[3][0].toLowerCase()]);
  return Number.isFinite(durationSeconds) || invalidDuration(), matched[1] === "-" || matched[4]?.toLowerCase() === "ago" ? -durationSeconds : durationSeconds;
}
function validateInput(label, input) {
  if (!Number.isFinite(input))
    throw new TypeError(`Invalid ${label} input`);
  return input;
}
var normalizeTyp = (value) => {
  const normalized = value.toLowerCase();
  return value.includes("/") ? normalized : `application/${normalized}`;
};
var checkAudiencePresence = (audPayload, audOption) => {
  if (typeof audOption == "string")
    audOption = [audOption];
  else if (!Array.isArray(audOption))
    return false;
  return typeof audPayload == "string" ? audOption.includes(audPayload) : Array.isArray(audPayload) ? audOption.some((aud) => typeof aud == "string" && audPayload.includes(aud)) : false;
};
function validateNumericDate(claimsSet, claim, required = false) {
  const value = claimsSet[claim];
  if (!(value === void 0 && !required)) {
    if (typeof value != "number")
      throw new JWTClaimValidationFailed(`"${claim}" claim must be a number`, claimsSet, claim, "invalid");
    return value;
  }
}
function unexpectedClaim(claimsSet, claim) {
  throw new JWTClaimValidationFailed(`unexpected "${claim}" claim value`, claimsSet, claim, checkFailed);
}
function validateClaimsSet(protectedHeader, claimsSetBytes, options = {}) {
  let claimsSet;
  try {
    claimsSet = JSON.parse(strictDecoder.decode(claimsSetBytes));
  } catch (cause) {
    throw new JWTInvalid("JWT Claims Set must be a top-level JSON object", { cause });
  }
  if (!isObject(claimsSet))
    throw new JWTInvalid("JWT Claims Set must be a top-level JSON object");
  const { typ } = options;
  if (typ !== void 0 && (typeof protectedHeader.typ != "string" || normalizeTyp(protectedHeader.typ) !== normalizeTyp(typ)))
    throw new JWTClaimValidationFailed('unexpected "typ" JWT header value', claimsSet, "typ", checkFailed);
  const { requiredClaims = [], issuer, subject, audience, maxTokenAge } = options, presenceCheck = [...requiredClaims];
  maxTokenAge !== void 0 && presenceCheck.push("iat"), audience !== void 0 && presenceCheck.push("aud"), subject !== void 0 && presenceCheck.push("sub"), issuer !== void 0 && presenceCheck.push("iss");
  for (const claim of new Set(presenceCheck.reverse()))
    if (!Object.hasOwn(claimsSet, claim))
      throw new JWTClaimValidationFailed(`missing required "${claim}" claim`, claimsSet, claim, "missing");
  issuer !== void 0 && !(Array.isArray(issuer) ? issuer : [issuer]).includes(claimsSet.iss) && unexpectedClaim(claimsSet, "iss"), subject !== void 0 && claimsSet.sub !== subject && unexpectedClaim(claimsSet, "sub"), audience !== void 0 && !checkAudiencePresence(claimsSet.aud, audience) && unexpectedClaim(claimsSet, "aud");
  const { clockTolerance } = options;
  let tolerance = 0;
  if (typeof clockTolerance == "string")
    tolerance = secs(clockTolerance);
  else if (clockTolerance !== void 0) {
    if (typeof clockTolerance != "number")
      throw new TypeError("Invalid clockTolerance option type");
    tolerance = clockTolerance;
  }
  if (validateInput("clockTolerance option", tolerance), tolerance < 0)
    throw new TypeError("Invalid clockTolerance option input");
  const { currentDate } = options, now = validateInput("currentDate option", epoch(currentDate === void 0 ? /* @__PURE__ */ new Date() : currentDate)), iat = validateNumericDate(claimsSet, "iat", maxTokenAge !== void 0), nbf = validateNumericDate(claimsSet, "nbf");
  if (nbf !== void 0 && nbf > now + tolerance)
    throw new JWTClaimValidationFailed('"nbf" claim timestamp check failed', claimsSet, "nbf", checkFailed);
  const exp = validateNumericDate(claimsSet, "exp");
  if (exp !== void 0 && exp <= now - tolerance)
    throw new JWTExpired('"exp" claim timestamp check failed', claimsSet, "exp", checkFailed);
  if (maxTokenAge !== void 0) {
    const age = now - iat, max = validateInput("maxTokenAge option", typeof maxTokenAge == "number" ? maxTokenAge : secs(maxTokenAge));
    if (max < 0)
      throw new TypeError("Invalid maxTokenAge option input");
    if (age - tolerance > max)
      throw new JWTExpired('"iat" claim timestamp check failed (too far in the past)', claimsSet, "iat", checkFailed);
    if (age < -tolerance)
      throw new JWTClaimValidationFailed('"iat" claim timestamp check failed (it should be in the past)', claimsSet, "iat", checkFailed);
  }
  return claimsSet;
}

// node_modules/jose/dist/webapi/jwt/verify.js
async function jwtVerify(jwt, key, options) {
  const [verified, b64] = await verifyCompact(jwt, prepareVerify(options), key);
  if (!b64)
    throw new JWTInvalid("JWTs MUST NOT use unencoded payload");
  const payload = validateClaimsSet(verified.protectedHeader, verified.payload, options);
  return { ...verified, payload };
}

// node_modules/jose/dist/webapi/jwks/local.js
function isUsableJWK(jwk, entry, alg, kid) {
  const { kty, key_ops: keyOps, ext, kid: jwkKid, alg: jwkAlg, use, crv } = jwk;
  return (ext === void 0 || typeof ext == "boolean") && (keyOps === void 0 || Array.isArray(keyOps) && keyOps.every((operation, index) => typeof operation == "string" && keyOps.indexOf(operation) === index) && keyOps.includes("verify")) && entry.kty.includes(kty) && (kid === void 0 || typeof kid == "string" && kid === jwkKid) && (jwkAlg === void 0 ? kty !== "AKP" : alg === jwkAlg) && (use === void 0 || use === "sig") && (!entry.crv || crv === entry.crv);
}
async function importWithAlgCache(cache2, jwk, entry) {
  const cached = cache2.get(jwk) || cache2.set(jwk, {}).get(jwk), { alg } = entry;
  if (cached[alg] === void 0) {
    const pending = jwkToKey(entry, jwk, true).then((key) => {
      if (key.type !== "public")
        throw new JWKSInvalid("JSON Web Key Set members must be public keys");
      return cached[alg] = key, key;
    }).catch((error) => {
      throw cached[alg] === pending && delete cached[alg], error;
    });
    cached[alg] = pending;
  }
  return cached[alg];
}
function createLocalJWKSet(jwks) {
  let snapshot;
  try {
    snapshot = structuredClone(jwks);
  } catch (cause) {
    throw new JWKSInvalid("JSON Web Key Set malformed", { cause });
  }
  if (!isJwkSet(snapshot))
    throw new JWKSInvalid("JSON Web Key Set malformed");
  const metadata = snapshot.keys.map((jwk) => {
    const normalized = snapshotJwk(jwk);
    return Array.isArray(normalized.key_ops) && (normalized.key_ops = [...normalized.key_ops]), normalized;
  }), cached = /* @__PURE__ */ new WeakMap();
  return Object.defineProperty(async (protectedHeader, token) => {
    const { alg, kid } = { ...protectedHeader, ...token?.header }, entry = typeof alg == "string" ? JWS[alg] : void 0;
    if (!entry || entry.secret)
      throw new JOSENotSupported('Unsupported "alg" value for a JSON Web Key Set');
    const candidates = snapshot.keys.filter((_, index) => isUsableJWK(metadata[index], entry, alg, kid)), { 0: jwk, length } = candidates;
    if (!length)
      throw new JWKSNoMatchingKey();
    if (length !== 1) {
      const error = new JWKSMultipleMatchingKeys();
      throw error[Symbol.asyncIterator] = async function* () {
        for (const jwk2 of candidates)
          try {
            yield await importWithAlgCache(cached, jwk2, entry);
          } catch {
          }
      }, error;
    }
    return importWithAlgCache(cached, jwk, entry);
  }, "jwks", {
    value: () => structuredClone(snapshot)
  });
}

// node_modules/jose/dist/webapi/jwks/remote.js
function isCloudflareWorkers() {
  return typeof WebSocketPair < "u" || typeof navigator < "u" && navigator.userAgent === "Cloudflare-Workers" || typeof EdgeRuntime < "u" && EdgeRuntime === "vercel";
}
var USER_AGENT;
(typeof navigator > "u" || !navigator.userAgent?.startsWith?.("Mozilla/5.0 ")) && (USER_AGENT = "jose/v6.3.0");
var customFetch = /* @__PURE__ */ Symbol();
async function fetchJwks(url, headers, signal, fetchImpl = fetch) {
  const response = await fetchImpl(url, {
    method: "GET",
    signal,
    redirect: "manual",
    headers
  }).catch((err) => {
    throw err.name === "TimeoutError" ? new JWKSTimeout(void 0, { cause: err }) : err;
  });
  if (response.status !== 200)
    throw new JOSEError("Expected 200 OK from the JSON Web Key Set HTTP response");
  try {
    return await response.json();
  } catch (cause) {
    throw signal.aborted ? new JWKSTimeout(void 0, { cause }) : new JOSEError("Failed to parse the JSON Web Key Set HTTP response as JSON", { cause });
  }
}
var jwksCache = /* @__PURE__ */ Symbol();
function isFreshFor(timestamp, duration) {
  return Number.isFinite(timestamp) && Date.now() < timestamp + duration;
}
function validateDuration(value, fallback, option) {
  if (Number.isNaN(value))
    throw new TypeError(`"${option}" option must not be NaN`);
  if (typeof value == "number" && value < 0)
    throw new TypeError(`"${option}" option must not be negative`);
  return typeof value == "number" ? value : fallback;
}
function createRemoteJWKSet(url, options) {
  if (!(url instanceof URL))
    throw new TypeError("url must be an instance of URL");
  const href = new URL(url.href).href, opts = options ?? {}, timeoutOption = opts.timeoutDuration;
  if (typeof timeoutOption == "number" && (!Number.isInteger(timeoutOption) || timeoutOption < 0))
    throw new TypeError('"timeoutDuration" option must be a non-negative integer');
  const timeoutDuration = typeof timeoutOption == "number" ? timeoutOption : 5e3, cooldownDuration = validateDuration(opts.cooldownDuration, 3e4, "cooldownDuration"), cacheMaxAge = validateDuration(opts.cacheMaxAge, 6e5, "cacheMaxAge"), headers = new Headers(opts.headers);
  USER_AGENT && !headers.has("User-Agent") && headers.set("User-Agent", USER_AGENT), headers.has("accept") || headers.set("accept", "application/json, application/jwk-set+json");
  const fetchImpl = opts[customFetch], cache2 = opts[jwksCache];
  let jwksTimestamp, pendingFetch, reloadSequence = 0, appliedSequence = 0, local;
  if (cache2 && typeof cache2 == "object") {
    const { uat, jwks } = cache2;
    isFreshFor(uat, cacheMaxAge) && isJwkSet(jwks) && (jwksTimestamp = uat, local = createLocalJWKSet(jwks));
  }
  const reload = async () => {
    if (pendingFetch && isCloudflareWorkers() && (pendingFetch = void 0), !pendingFetch) {
      const sequence = ++reloadSequence, current = pendingFetch = fetchJwks(href, headers, AbortSignal.timeout(timeoutDuration), fetchImpl).then((json2) => {
        const next = createLocalJWKSet(json2);
        if (sequence <= appliedSequence)
          return;
        local = next;
        const updatedAt = Date.now();
        cache2 && (cache2.uat = updatedAt, cache2.jwks = json2), jwksTimestamp = updatedAt, appliedSequence = sequence;
      }).finally(() => {
        pendingFetch === current && (pendingFetch = void 0);
      });
    }
    await pendingFetch;
  };
  return Object.defineProperties(async (protectedHeader, token) => {
    (!local || !isFreshFor(jwksTimestamp, cacheMaxAge)) && await reload();
    try {
      return await local(protectedHeader, token);
    } catch (err) {
      if (err instanceof JWKSNoMatchingKey && !isFreshFor(jwksTimestamp, cooldownDuration))
        return await reload(), local(protectedHeader, token);
      throw err;
    }
  }, {
    coolingDown: {
      get: () => isFreshFor(jwksTimestamp, cooldownDuration),
      enumerable: true
    },
    fresh: {
      get: () => isFreshFor(jwksTimestamp, cacheMaxAge),
      enumerable: true
    },
    reload: {
      value: reload,
      enumerable: true
    },
    reloading: {
      get: () => !!pendingFetch,
      enumerable: true
    },
    jwks: {
      value: () => local?.jwks(),
      enumerable: true
    }
  });
}

// node_modules/@freebuff/auth/dist/index.js
var DEFAULT_ISSUER = "https://freebuff.com/oidc";
var AUTH_ROUTE_PREFIX = "/auth/freebuff";
var TRANSACTION_TTL = 600;
var SESSION_COOKIE_TTL = 30 * 86400;
var REFRESH_SKEW_SECONDS = 30;
var MAX_COOKIE_LENGTH = 4e3;
var FETCH_TIMEOUT_MS = 8e3;
var LOOPBACK = /* @__PURE__ */ new Set(["localhost", "127.0.0.1", "[::1]"]);
var ALL_SCOPES = ["openid", "email", "profile"];
var PROMPTS = /* @__PURE__ */ new Set(["login", "consent", "select_account"]);
var NO_STORE = {
  "Cache-Control": "private, no-store",
  "Referrer-Policy": "no-referrer",
  "X-Content-Type-Options": "nosniff"
};
function checkedUrl(value, allowLoopback, what) {
  let url;
  try {
    url = new URL(value);
  } catch {
    throw new Error(`${what} must be an absolute URL.`);
  }
  const loopbackHttp = allowLoopback && LOOPBACK.has(url.hostname) && url.protocol === "http:";
  if (url.protocol !== "https:" && !loopbackHttp || url.username || url.password || url.search || url.hash) {
    throw new Error(`${what} must be an https URL without credentials, query or fragment (http is allowed only for localhost with allowInsecureLocalhost).`);
  }
  return url;
}
function base64url(bytes) {
  let binary = "";
  for (const byte of bytes)
    binary += String.fromCharCode(byte);
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}
function randomToken() {
  return base64url(crypto.getRandomValues(new Uint8Array(32)));
}
async function pkceChallenge(verifier) {
  const bytes = new TextEncoder().encode(verifier);
  const buffer = bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength);
  return base64url(new Uint8Array(await crypto.subtle.digest("SHA-256", buffer)));
}
function isSameOriginRequest(request, origin) {
  const header = request.headers.get("origin");
  if (header && header !== "null")
    return header === origin;
  return request.headers.get("sec-fetch-site") === "same-origin";
}
function timingSafeEqual(left, right) {
  if (left.length !== right.length)
    return false;
  let diff = 0;
  for (let i = 0; i < left.length; i++)
    diff |= left.charCodeAt(i) ^ right.charCodeAt(i);
  return diff === 0;
}
function readCookie(header, name) {
  const values = (header ?? "").split(";").map((part) => part.trim()).filter((part) => part.startsWith(`${name}=`));
  if (values.length !== 1)
    return null;
  const value = values[0].slice(name.length + 1);
  return value && value.length <= MAX_COOKIE_LENGTH ? value : null;
}
function safeReturnTo(value) {
  if (!value || value.length > 2048 || !value.startsWith("/") || value.startsWith("//") || /[\\\u0000-\u001f\u007f]/.test(value)) {
    return "/";
  }
  const base = "https://return-to.invalid";
  let url;
  try {
    url = new URL(value, base);
  } catch {
    return "/";
  }
  if (url.origin !== base || url.pathname === AUTH_ROUTE_PREFIX || url.pathname.startsWith(`${AUTH_ROUTE_PREFIX}/`)) {
    return "/";
  }
  return `${url.pathname}${url.search}${url.hash}`;
}
function userFrom(claims, scopes) {
  if (typeof claims.sub !== "string" || !claims.sub || claims.sub.length > 255)
    return null;
  const user = { sub: claims.sub };
  if (scopes.includes("email")) {
    if (typeof claims.email === "string" && claims.email.length <= 320)
      user.email = claims.email;
    if (typeof claims.email_verified === "boolean")
      user.email_verified = claims.email_verified;
  }
  if (scopes.includes("profile")) {
    if (typeof claims.name === "string" && claims.name.length <= 200)
      user.name = claims.name;
    if (typeof claims.picture === "string" && claims.picture.startsWith("https://") && claims.picture.length <= 1024) {
      user.picture = claims.picture;
    }
  }
  return user;
}
function json(body, status = 200, cookies = []) {
  const headers = new Headers({ ...NO_STORE, "Content-Type": "application/json; charset=utf-8" });
  for (const cookie of cookies)
    headers.append("Set-Cookie", cookie);
  return new Response(JSON.stringify(body), { status, headers });
}
function redirect(location, cookies = []) {
  const headers = new Headers({ ...NO_STORE, Location: location });
  for (const cookie of cookies)
    headers.append("Set-Cookie", cookie);
  return new Response(null, { status: 303, headers });
}
function problem(status, message2, cookies = []) {
  const headers = new Headers({ ...NO_STORE, "Content-Type": "text/plain; charset=utf-8" });
  for (const cookie of cookies)
    headers.append("Set-Cookie", cookie);
  return new Response(message2, { status, headers });
}
async function readJson(response) {
  const text = await response.text();
  if (text.length > 65536)
    throw new Error("Freebuff response too large");
  const value = JSON.parse(text);
  if (!value || typeof value !== "object" || Array.isArray(value))
    throw new Error("Unexpected Freebuff response");
  return value;
}
function createFreebuffAuth(options) {
  const allowLoopback = options.allowInsecureLocalhost === true;
  const issuer = (options.issuer ?? DEFAULT_ISSUER).replace(/\/$/, "");
  const issuerUrl = checkedUrl(issuer, allowLoopback, "issuer");
  const base = checkedUrl(options.baseUrl, allowLoopback, "baseUrl");
  if (base.pathname !== "/")
    throw new Error("baseUrl must be an origin, without a path.");
  const origin = base.origin;
  const clientId = options.clientId;
  if (!/^[A-Za-z0-9_-]{1,200}$/.test(clientId ?? "")) {
    throw new Error("clientId is missing or malformed; use the ID from Freebuff provisioning.");
  }
  const scopes = ALL_SCOPES.filter((scope) => scope === "openid" || (options.scopes ?? ALL_SCOPES).includes(scope));
  const now = options.now ?? Date.now;
  const fetcher = options.fetch ?? ((input, init) => globalThis.fetch(input, init));
  const secure = base.protocol === "https:";
  const cookiePrefix = secure ? "__Host-" : "";
  const sessionCookie = `${cookiePrefix}freebuff_session`;
  const transactionCookie = (state) => `${cookiePrefix}freebuff_txn-${state.slice(0, 16)}`;
  const callbackUrl = `${origin}${AUTH_ROUTE_PREFIX}/callback`;
  const setCookie = (name, value, maxAge) => `${name}=${value}; Path=/; HttpOnly; SameSite=Lax; Max-Age=${maxAge}${secure ? "; Secure" : ""}`;
  const clearCookie = (name) => setCookie(name, "", 0);
  const sessionCookieFor = (session) => {
    const value = `v1~${session.accessToken}~${session.refreshToken}`;
    if (value.length > MAX_COOKIE_LENGTH)
      throw new Error("Freebuff session is too large for a cookie");
    return setCookie(sessionCookie, value, SESSION_COOKIE_TTL);
  };
  async function freebuffFetch(input, init = {}) {
    const response = await fetcher(input, {
      ...init,
      // Workers rejects redirect: 'error'. Never follow redirects carrying codes
      // or refresh tokens; reject them explicitly on every provider request.
      redirect: "manual",
      credentials: "omit",
      signal: init.signal ?? AbortSignal.timeout(FETCH_TIMEOUT_MS)
    });
    if (response.status >= 300 && response.status < 400) {
      await response.body?.cancel();
      throw new Error("Freebuff endpoint returned a redirect");
    }
    return response;
  }
  let discovery;
  function endpoints() {
    discovery ??= (async () => {
      const response = await freebuffFetch(`${issuer}/.well-known/openid-configuration`, {
        headers: { accept: "application/json" }
      });
      if (!response.ok)
        throw new Error(`Freebuff discovery failed: ${response.status}`);
      const document = await readJson(response);
      if (document.issuer !== issuer)
        throw new Error("Freebuff discovery named a different issuer");
      const endpoint = (name, required = true) => {
        const value = document[name];
        if (typeof value !== "string") {
          if (required)
            throw new Error(`Freebuff discovery is missing ${name}`);
          return null;
        }
        const url = checkedUrl(value, allowLoopback, name);
        if (url.origin !== issuerUrl.origin)
          throw new Error(`Freebuff ${name} left the issuer origin`);
        return url.href;
      };
      return {
        authorization: endpoint("authorization_endpoint"),
        token: endpoint("token_endpoint"),
        revocation: endpoint("revocation_endpoint", false),
        keys: createRemoteJWKSet(new URL(endpoint("jwks_uri")), {
          [customFetch]: (url, init) => freebuffFetch(url, init),
          timeoutDuration: FETCH_TIMEOUT_MS
        })
      };
    })().catch((error) => {
      discovery = void 0;
      throw error;
    });
    return discovery;
  }
  function readSession(request) {
    const value = readCookie(request.headers.get("cookie"), sessionCookie);
    const match = value ? /^v1~([A-Za-z0-9._-]+)~(fbrt_[A-Za-z0-9_-]+)$/.exec(value) : null;
    return match ? { accessToken: match[1], refreshToken: match[2] } : null;
  }
  async function verifyAccessToken(token) {
    try {
      const { payload } = await jwtVerify(token, (await endpoints()).keys, {
        issuer,
        audience: clientId,
        algorithms: ["RS256"],
        typ: "at+jwt",
        requiredClaims: ["sub", "exp", "iat", "client_id"],
        clockTolerance: 5,
        currentDate: new Date(now())
      });
      if (payload.client_id !== clientId)
        return null;
      const user = userFrom(payload, scopes);
      if (!user)
        return null;
      if (payload.exp <= Math.floor(now() / 1e3) + REFRESH_SKEW_SECONDS)
        return "expired";
      return { user, expiresAt: payload.exp };
    } catch (error) {
      return error instanceof errors_exports.JWTExpired ? "expired" : null;
    }
  }
  async function refresh(refreshToken) {
    let response;
    try {
      response = await freebuffFetch((await endpoints()).token, {
        method: "POST",
        headers: { "content-type": "application/x-www-form-urlencoded", accept: "application/json" },
        body: new URLSearchParams({ grant_type: "refresh_token", client_id: clientId, refresh_token: refreshToken })
      });
    } catch {
      return "unavailable";
    }
    const body = await readJson(response).catch(() => null);
    if (!response.ok) {
      return body?.error === "invalid_grant" || body?.error === "invalid_client" ? "invalid" : "unavailable";
    }
    if (typeof body?.access_token !== "string" || typeof body.refresh_token !== "string")
      return "unavailable";
    const verified = await verifyAccessToken(body.access_token);
    if (!verified || verified === "expired")
      return "unavailable";
    return { accessToken: body.access_token, refreshToken: body.refresh_token, user: verified.user };
  }
  async function authenticate(request) {
    const session = readSession(request);
    if (!session)
      return { user: null, cookies: [] };
    const verified = await verifyAccessToken(session.accessToken);
    if (verified && verified !== "expired")
      return { user: verified.user, cookies: [] };
    if (verified === null) {
      return { user: null, cookies: [] };
    }
    const refreshed = await refresh(session.refreshToken);
    if (refreshed === "invalid")
      return { user: null, cookies: [clearCookie(sessionCookie)] };
    if (refreshed === "unavailable")
      return { user: null, cookies: [] };
    return { user: refreshed.user, cookies: [sessionCookieFor(refreshed)] };
  }
  const contexts = /* @__PURE__ */ new WeakMap();
  async function getUser(request) {
    const context = contexts.get(request);
    if (context) {
      context.result ??= authenticate(request);
      return (await context.result).user;
    }
    const session = readSession(request);
    if (!session)
      return null;
    const verified = await verifyAccessToken(session.accessToken);
    return verified && verified !== "expired" ? verified.user : null;
  }
  async function signIn(url) {
    let authorization;
    try {
      authorization = (await endpoints()).authorization;
    } catch {
      return problem(503, "Sign in with Freebuff is temporarily unavailable. Please try again.");
    }
    const state = randomToken();
    const nonce = randomToken();
    const verifier = randomToken();
    const target = new URL(authorization);
    target.search = new URLSearchParams({
      response_type: "code",
      client_id: clientId,
      redirect_uri: callbackUrl,
      scope: scopes.join(" "),
      state,
      nonce,
      code_challenge: await pkceChallenge(verifier),
      code_challenge_method: "S256"
    }).toString();
    const prompt = url.searchParams.get("prompt");
    if (prompt && PROMPTS.has(prompt))
      target.searchParams.set("prompt", prompt);
    const transaction = base64url(new TextEncoder().encode(JSON.stringify({ s: state, n: nonce, v: verifier, r: safeReturnTo(url.searchParams.get("returnTo")) })));
    return redirect(target.href, [setCookie(transactionCookie(state), transaction, TRANSACTION_TTL)]);
  }
  function readTransaction(request, state) {
    const raw = readCookie(request.headers.get("cookie"), transactionCookie(state));
    if (!raw)
      return null;
    try {
      const padded = raw.replace(/-/g, "+").replace(/_/g, "/");
      const decoded = JSON.parse(new TextDecoder().decode(Uint8Array.from(atob(padded), (char) => char.charCodeAt(0))));
      if (typeof decoded.s !== "string" || typeof decoded.n !== "string" || typeof decoded.v !== "string" || !timingSafeEqual(decoded.s, state)) {
        return null;
      }
      return { nonce: decoded.n, verifier: decoded.v, returnTo: safeReturnTo(typeof decoded.r === "string" ? decoded.r : "/") };
    } catch {
      return null;
    }
  }
  async function callback(request, url) {
    const params = url.searchParams;
    const state = params.get("state") ?? "";
    if (!/^[A-Za-z0-9_-]{43}$/.test(state) || [...params.keys()].some((key) => params.getAll(key).length > 1)) {
      return problem(400, "This sign-in link is invalid. Please sign in again.");
    }
    const transaction = readTransaction(request, state);
    const clearTransaction = clearCookie(transactionCookie(state));
    if (!transaction) {
      return problem(400, "This sign-in expired or was started in another browser. Please sign in again.", [clearTransaction]);
    }
    if (params.get("iss") !== issuer) {
      return problem(400, "Sign-in response came from an unexpected issuer.", [clearTransaction]);
    }
    const error = params.get("error");
    if (error) {
      if (error === "access_denied")
        return redirect(transaction.returnTo, [clearTransaction]);
      return problem(400, "Sign in with Freebuff did not complete. Please try again.", [clearTransaction]);
    }
    const code = params.get("code");
    if (!code || code.length > 512) {
      return problem(400, "This sign-in link is invalid. Please sign in again.", [clearTransaction]);
    }
    try {
      const { token, keys } = await endpoints();
      const response = await freebuffFetch(token, {
        method: "POST",
        headers: { "content-type": "application/x-www-form-urlencoded", accept: "application/json" },
        body: new URLSearchParams({
          grant_type: "authorization_code",
          client_id: clientId,
          code,
          redirect_uri: callbackUrl,
          code_verifier: transaction.verifier
        })
      });
      const tokens = await readJson(response);
      if (!response.ok || typeof tokens.id_token !== "string" || typeof tokens.access_token !== "string" || typeof tokens.refresh_token !== "string") {
        throw new Error("token exchange failed");
      }
      const { payload } = await jwtVerify(tokens.id_token, keys, {
        issuer,
        audience: clientId,
        algorithms: ["RS256"],
        requiredClaims: ["sub", "exp", "iat", "nonce"],
        maxTokenAge: TRANSACTION_TTL,
        clockTolerance: 5,
        currentDate: new Date(now())
      });
      if (typeof payload.nonce !== "string" || !timingSafeEqual(payload.nonce, transaction.nonce) || payload.azp !== void 0 && payload.azp !== clientId) {
        throw new Error("ID token is not bound to this sign-in");
      }
      const access = await verifyAccessToken(tokens.access_token);
      if (!access || access === "expired" || access.user.sub !== payload.sub) {
        throw new Error("access token does not match the ID token");
      }
      return redirect(transaction.returnTo, [
        sessionCookieFor({ accessToken: tokens.access_token, refreshToken: tokens.refresh_token }),
        clearTransaction
      ]);
    } catch {
      return problem(400, "Sign in with Freebuff could not be completed. Please try again.", [clearTransaction]);
    }
  }
  async function signOut(request, url) {
    if (!isSameOriginRequest(request, origin)) {
      return problem(403, "Sign-out must be submitted from this site.");
    }
    const session = readSession(request);
    if (session) {
      try {
        const { revocation } = await endpoints();
        if (revocation) {
          await freebuffFetch(revocation, {
            method: "POST",
            headers: { "content-type": "application/x-www-form-urlencoded" },
            body: new URLSearchParams({ client_id: clientId, token: session.refreshToken, token_type_hint: "refresh_token" })
          });
        }
      } catch {
      }
    }
    let returnTo = url.searchParams.get("returnTo");
    const type = request.headers.get("content-type")?.split(";")[0]?.trim().toLowerCase();
    if (!returnTo && type === "application/x-www-form-urlencoded") {
      const text = await request.text().catch(() => "");
      if (text.length <= 4096)
        returnTo = new URLSearchParams(text).get("returnTo");
    }
    return redirect(safeReturnTo(returnTo), [clearCookie(sessionCookie)]);
  }
  async function handle(request) {
    const url = new URL(request.url);
    if (!url.pathname.startsWith(`${AUTH_ROUTE_PREFIX}/`))
      return null;
    const route = url.pathname.slice(AUTH_ROUTE_PREFIX.length);
    const method = request.method;
    switch (route) {
      case "/signin":
        return method === "GET" ? signIn(url) : problem(405, "Use GET.");
      case "/callback":
        return method === "GET" ? callback(request, url) : problem(405, "Use GET.");
      case "/signout":
        return method === "POST" ? signOut(request, url) : problem(405, "Use POST.");
      case "/session": {
        if (method !== "GET")
          return problem(405, "Use GET.");
        const { user, cookies } = await authenticate(request);
        return json({ user }, 200, cookies);
      }
      default:
        return null;
    }
  }
  function wrap(handler) {
    return async (request, ...rest) => {
      const own = await handle(request);
      if (own)
        return own;
      const context = {};
      contexts.set(request, context);
      const response = await handler(request, ...rest);
      const cookies = context.result ? (await context.result).cookies : [];
      if (cookies.length === 0 || response.status === 101)
        return response;
      const headers = new Headers(response.headers);
      for (const cookie of cookies)
        headers.append("Set-Cookie", cookie);
      headers.set("Cache-Control", "private, no-store");
      return new Response(response.body, { status: response.status, statusText: response.statusText, headers });
    };
  }
  return { issuer, clientId, handle, authenticate, getUser, wrap };
}

// worker.js
var DEFAULT_ODOO_URL = "https://namlah.lokal.or.id";
var SYNC_ATTACHMENT_PREFIX = "sarang/";
var SYNC_WATERMARK_START = "1970-01-01 00:00:00";
var SESSION_TTL_MS = 1e3 * 60 * 60 * 24 * 30;
var MAX_PAYLOAD_BYTES = 48 * 1024;
var PROXY_PATHS = ["/v1", "/api/legacy", "/web", "/scentmod", "/scent", "/alkaff", "/websocket", "/.well-known"];
var MENUS = [
  { key: "niaga", label: "Niaga", subtitle: "Katalog, toko, kasir & lainnya", category: "Niaga", icon: "storefront", roles: [], dedicated: "niaga" },
  { key: "jastip", label: "Katalog Jastip", subtitle: "Produk toko luar via jastip", category: "Niaga", icon: "shopping_bag", roles: [], dedicated: "" },
  { key: "komunitas", label: "Komunitas", subtitle: "Kabar, Forum & Chat", category: "Komunitas", icon: "groups", roles: [], dedicated: "" },
  { key: "aktivitas", label: "Aktivitas", subtitle: "Kanban tugas & template SOP", category: "Koloni", icon: "view_kanban", roles: [], dedicated: "aktivitas" },
  { key: "mobilitas", label: "Mobilitas", subtitle: "Peta, transportasi, ojek & trip", category: "Koloni", icon: "route", roles: [], dedicated: "mobilitas" },
  { key: "misi", label: "Misi Namlah", subtitle: "Penugasan berbasis role", category: "Koloni", icon: "flag", roles: [], dedicated: "" },
  { key: "kurasi", label: "Kurasi Katalog", subtitle: "Pindah produk antar katalog", category: "Kurasi", icon: "swap_horiz", roles: ["ratu", "admin"], dedicated: "" },
  { key: "survey", label: "Survey", subtitle: "Survey produk UMKM", category: "Komunitas", icon: "assignment", roles: ["surveyor"], dedicated: "survey" },
  { key: "wa_log", label: "Log WhatsApp", subtitle: "Riwayat WA", category: "Kurasi", icon: "chat", roles: ["ratu", "admin"], dedicated: "" },
  { key: "authenticator", label: "Authenticator", subtitle: "Kunci 2FA akun Ratu/Admin", category: "Kurasi", icon: "enhanced_encryption", roles: ["ratu", "admin"], dedicated: "" },
  { key: "koloni", label: "Koloni", subtitle: "Kelola semua koloni & anggota", category: "Koloni", icon: "hive", roles: ["admin"], dedicated: "" },
  { key: "qr_tracing", label: "QR & Tracing", subtitle: "Pindai, kelola & tracing QR", category: "Koloni", icon: "qr_code_scanner", roles: [], dedicated: "qr_tracing" },
  { key: "pustaka", label: "Pustaka", subtitle: "Katalog ebook & progres baca", category: "Komunitas", icon: "menu_book", roles: [], dedicated: "" },
  { key: "website", label: "Website", subtitle: "Halaman & artikel Odoo", category: "Kurasi", icon: "language", roles: ["ratu", "admin"], dedicated: "website" },
  { key: "sarang_api", label: "Sarang API", subtitle: "Integrasi Odoo /v1", category: "Kurasi", icon: "hub", roles: ["admin"], dedicated: "sarang_api" },
  { key: "sarang_resources", label: "Sumber Daya", subtitle: "Sumber daya koloni (Odoo)", category: "Kurasi", icon: "inventory_2", roles: ["admin", "ratu"], dedicated: "sarang_resources" },
  { key: "sarang_products", label: "Produk Odoo", subtitle: "Katalog produk (Odoo)", category: "Kurasi", icon: "shopping_bag", roles: ["admin", "ratu"], dedicated: "sarang_products" },
  { key: "teater", label: "Teater", subtitle: "Console, editor & live theater", category: "Kurasi", icon: "live_tv", roles: [], dedicated: "teater" },
  { key: "akun", label: "Akun Saya", subtitle: "Profil & pengaturan", category: "Akun", icon: "person", roles: [], dedicated: "akun" }
];
var COLLECTIONS = /* @__PURE__ */ new Set([...MENUS.map((menu) => menu.key), "peta", "peta_trip", "produk", "web_page", "blog_post", "web_gallery", "project_activity", "pustaka_library", "pustaka_author", "pustaka_publisher", "pustaka_category", "pustaka_book", "pustaka_copy", "pustaka_ebook", "pustaka_member", "pustaka_loan", "pustaka_reservation", "pustaka_fine", "theater_quote", "sarang_resource", "sarang_membership", "sarang_event", "komunitas_lokasi", "komunitas_rumah"]);
var COLLECTION_ROLES = {
  website: { read: null, write: ["admin"] },
  web_page: { read: null, write: ["ratu", "admin"] },
  blog_post: { read: null, write: ["ratu", "admin"] },
  web_gallery: { read: null, write: ["ratu", "admin"] },
  project_activity: { read: null, write: ["ratu", "admin"] },
  pustaka_library: { read: null, write: ["pustakawan", "admin"] },
  pustaka_author: { read: null, write: ["pustakawan", "admin"] },
  pustaka_publisher: { read: null, write: ["pustakawan", "admin"] },
  pustaka_category: { read: null, write: ["pustakawan", "admin"] },
  pustaka_book: { read: null, write: ["pustakawan", "admin"] },
  pustaka_copy: { read: null, write: ["pustakawan", "admin"] },
  pustaka_ebook: { read: null, write: ["pustakawan", "admin"] },
  pustaka_member: { read: null, write: ["pustakawan", "admin"] },
  pustaka_loan: { read: null, write: ["semut", "anggota", "pustakawan", "admin"] },
  pustaka_reservation: { read: null, write: ["semut", "anggota", "pustakawan", "admin"] },
  pustaka_fine: { read: null, write: ["pustakawan", "admin"] },
  theater_quote: { read: null, write: null },
  survey: { read: ["surveyor", "ratu"], write: ["surveyor"] },
  validasi: { read: ["ratu"], write: ["ratu"] },
  kurasi: { read: ["ratu"], write: ["ratu"] },
  toko: { read: ["ratu"], write: ["ratu"] },
  wa_log: { read: ["ratu"], write: ["ratu"] },
  authenticator: { read: ["ratu"], write: ["ratu"] },
  jejaring: { read: ["ratu"], write: ["ratu"] },
  komunitas_lokasi: { read: null, write: null },
  komunitas_rumah: { read: null, write: null },
  koloni: { read: [], write: [] },
  qr: { read: [], write: [] },
  theater_editor: { read: [], write: [] },
  live_theater: { read: ["ratu"], write: ["ratu"] },
  cctv: { read: ["ratu"], write: ["ratu"] }
};
function menuForCollection(collection) {
  return MENUS.find((menu) => menu.key === collection) || null;
}
function canUseCollection(role, collection, mode = "read") {
  if (role === "admin") return true;
  if (!COLLECTIONS.has(collection)) return false;
  const rules = COLLECTION_ROLES[collection];
  if (rules) {
    const allowed = rules[mode];
    if (allowed === null) return true;
    return (allowed || []).includes(role);
  }
  const menu = menuForCollection(collection);
  if (!menu || !Array.isArray(menu.roles) || !menu.roles.length) return true;
  return menu.roles.includes(role);
}
function menusForRole(role) {
  return MENUS.filter((menu) => {
    if (role === "admin") return true;
    if (!menu.roles.length) return true;
    return menu.roles.includes(role);
  });
}
function jsonBody(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "content-type": "application/json; charset=utf-8", "cache-control": "no-store" }
  });
}
function problem2(status, code, detail, extraHeaders = {}) {
  return new Response(JSON.stringify({ status, code, detail }), {
    status,
    headers: { "content-type": "application/problem+json; charset=utf-8", "cache-control": "no-store", ...extraHeaders }
  });
}
function normalizeOrigin(raw) {
  const value = String(raw || "").trim().replace(/\/+$/, "");
  if (!value) return "";
  return /^https?:\/\//i.test(value) ? value : `https://${value}`;
}
function isProxyPath(pathname) {
  return PROXY_PATHS.some((prefix) => pathname === prefix || pathname.startsWith(`${prefix}/`));
}
function rewriteSetCookie(headers) {
  const cookies = typeof headers.getSetCookie === "function" ? headers.getSetCookie() : [];
  if (!cookies.length) return;
  headers.delete("set-cookie");
  for (const raw of cookies) {
    const kept = raw.split(";").map((part) => part.trim()).filter((part) => part && !/^domain=/i.test(part));
    headers.append("set-cookie", kept.join("; "));
  }
}
function base64EncodeText(text) {
  const bytes = new TextEncoder().encode(text);
  let binary = "";
  for (let index = 0; index < bytes.length; index += 1) binary += String.fromCharCode(bytes[index]);
  return btoa(binary);
}
function base64DecodeText(data) {
  const binary = atob(String(data || "").replace(/\s+/g, ""));
  const bytes = new Uint8Array(binary.length);
  for (let index = 0; index < binary.length; index += 1) bytes[index] = binary.charCodeAt(index);
  return new TextDecoder().decode(bytes);
}
function attachmentName(collection, recordId) {
  return `${SYNC_ATTACHMENT_PREFIX}${collection}/${recordId}.json`;
}
var ATTACHMENT_NAME = /^sarang\/([a-z0-9_]+)\/([0-9a-f-]{36})\.json$/;
function randomToken2() {
  const random = new Uint8Array(24);
  crypto.getRandomValues(random);
  return [...random].map((byte) => byte.toString(16).padStart(2, "0")).join("");
}
async function pbkdf2(password, salt) {
  const encoder2 = new TextEncoder();
  const material = await crypto.subtle.importKey("raw", encoder2.encode(password), "PBKDF2", false, ["deriveBits"]);
  const bits = await crypto.subtle.deriveBits(
    { name: "PBKDF2", salt: encoder2.encode(salt), iterations: 6e4, hash: "SHA-256" },
    material,
    256
  );
  return [...new Uint8Array(bits)].map((byte) => byte.toString(16).padStart(2, "0")).join("");
}
function sameText(left, right) {
  if (left.length !== right.length) return false;
  let diff = 0;
  for (let index = 0; index < left.length; index += 1) diff |= left.charCodeAt(index) ^ right.charCodeAt(index);
  return diff === 0;
}
var SCHEMA = [
  `CREATE TABLE IF NOT EXISTS settings (
     key TEXT PRIMARY KEY,
     value TEXT NOT NULL
   )`,
  `CREATE TABLE IF NOT EXISTS sessions (
     token TEXT PRIMARY KEY,
     login TEXT NOT NULL,
     name TEXT NOT NULL,
     role TEXT NOT NULL,
     expires_at INTEGER NOT NULL,
     created_at INTEGER NOT NULL
   )`,
  `CREATE TABLE IF NOT EXISTS records (
     id TEXT PRIMARY KEY,
     collection TEXT NOT NULL,
     odoo_id INTEGER,
     data TEXT NOT NULL,
     created_at INTEGER NOT NULL,
     updated_at INTEGER NOT NULL,
     dirty INTEGER NOT NULL DEFAULT 1,
     deleted INTEGER NOT NULL DEFAULT 0,
     version INTEGER NOT NULL DEFAULT 1,
     base_version INTEGER,
     conflict_state TEXT NOT NULL DEFAULT 'none',
     conflict_id TEXT
   )`,
  `CREATE INDEX IF NOT EXISTS records_collection_idx ON records (collection, deleted, updated_at)`,
  `CREATE TABLE IF NOT EXISTS outbox (
     id INTEGER PRIMARY KEY AUTOINCREMENT,
     record_id TEXT NOT NULL,
     collection TEXT NOT NULL,
     op TEXT NOT NULL,
     odoo_id INTEGER,
     status TEXT NOT NULL DEFAULT 'pending',
     attempts INTEGER NOT NULL DEFAULT 0,
     last_error TEXT,
     created_at INTEGER NOT NULL,
     mutation_id TEXT,
     base_version INTEGER
   )`,
  `CREATE TABLE IF NOT EXISTS sync_conflicts (
     id TEXT PRIMARY KEY,
     record_id TEXT NOT NULL,
     collection TEXT NOT NULL,
     local_data TEXT NOT NULL,
     remote_data TEXT NOT NULL,
     remote_odoo_id INTEGER,
     status TEXT NOT NULL DEFAULT 'open',
     resolution TEXT,
     created_at INTEGER NOT NULL,
     resolved_at INTEGER
   )`,
  `CREATE INDEX IF NOT EXISTS outbox_status_idx ON outbox (status, id)`,
  `CREATE TABLE IF NOT EXISTS theater_commands (
     id INTEGER PRIMARY KEY AUTOINCREMENT,
     channel TEXT NOT NULL,
     command TEXT NOT NULL,
     payload TEXT NOT NULL,
     source TEXT NOT NULL,
     created_at INTEGER NOT NULL
   )`,
  `CREATE INDEX IF NOT EXISTS theater_commands_channel_idx ON theater_commands (channel, id)`,
  `CREATE TABLE IF NOT EXISTS theater_state (
     channel TEXT PRIMARY KEY,
     state TEXT NOT NULL,
     updated_at INTEGER NOT NULL
   )`,
  `CREATE TABLE IF NOT EXISTS theater_gift_queue (
     id INTEGER PRIMARY KEY AUTOINCREMENT,
     channel TEXT NOT NULL,
     username TEXT NOT NULL,
     nickname TEXT NOT NULL,
     avatar TEXT NOT NULL,
     gift_name TEXT NOT NULL,
     diamonds INTEGER NOT NULL,
     tier INTEGER NOT NULL,
     served INTEGER NOT NULL DEFAULT 0,
     created_at INTEGER NOT NULL
   )`,
  `CREATE INDEX IF NOT EXISTS theater_gift_queue_channel_idx ON theater_gift_queue (channel, served, id)`,
  `CREATE TABLE IF NOT EXISTS theater_coin_drive (
     channel TEXT PRIMARY KEY,
     coins INTEGER NOT NULL DEFAULT 0,
     prompts INTEGER NOT NULL DEFAULT 0,
     updated_at INTEGER NOT NULL
   )`,
  `CREATE TABLE IF NOT EXISTS theater_live_events (
     seq INTEGER PRIMARY KEY AUTOINCREMENT,
     channel TEXT NOT NULL,
     type TEXT NOT NULL,
     subject TEXT NOT NULL,
     data TEXT NOT NULL,
     created_at INTEGER NOT NULL
   )`,
  `CREATE INDEX IF NOT EXISTS theater_live_events_channel_idx ON theater_live_events (channel, seq)`,
  `CREATE TABLE IF NOT EXISTS freebuff_users (
     sub TEXT PRIMARY KEY,
     email TEXT,
     name TEXT,
     picture TEXT,
     colony_code TEXT,
     semut_id TEXT,
     odoo_login TEXT,
     odoo_token TEXT,
     created_at INTEGER NOT NULL,
     updated_at INTEGER NOT NULL
   )`,
  `CREATE INDEX IF NOT EXISTS freebuff_users_colony_idx ON freebuff_users (colony_code)`
];
var schemaReady = false;
async function ensureSchema(env) {
  if (!env.DB) throw new Error("Binding D1 `DB` belum terpasang.");
  if (schemaReady) return;
  await env.DB.batch(SCHEMA.map((sql) => env.DB.prepare(sql)));
  const defaults = {
    "odoo.url": env.ODOO_URL || env.SARANG_ODOO_URL || "",
    "odoo.db": "",
    "odoo.user": "admin",
    "odoo.password": "admin",
    "odoo.session": "",
    "odoo.connected": "0",
    "odoo.uid": "",
    "auth.role": "semut",
    "sync.auto": "0",
    "sync.last_at": "0",
    "sync.last_status": "belum",
    "sync.last_message": "Belum pernah sinkron.",
    "sync.watermark": SYNC_WATERMARK_START,
    "sync.running": "0"
  };
  await env.DB.batch(
    Object.entries(defaults).map(
      ([key, value]) => env.DB.prepare("INSERT OR IGNORE INTO settings (key, value) VALUES (?, ?)").bind(key, String(value))
    )
  );
  const salt = await env.DB.prepare("SELECT value FROM settings WHERE key = 'auth.salt'").first();
  if (!salt) {
    const value = randomToken2();
    const hash = await pbkdf2("admin", value);
    await env.DB.batch([
      env.DB.prepare("INSERT OR IGNORE INTO settings (key, value) VALUES ('auth.login', 'admin')"),
      env.DB.prepare("INSERT OR IGNORE INTO settings (key, value) VALUES ('auth.salt', ?)").bind(value),
      env.DB.prepare("INSERT OR IGNORE INTO settings (key, value) VALUES ('auth.hash', ?)").bind(hash)
    ]);
  }
  await ensureColumn(env, "records", "version", "INTEGER NOT NULL DEFAULT 1");
  await ensureColumn(env, "records", "base_version", "INTEGER");
  await ensureColumn(env, "records", "conflict_state", "TEXT NOT NULL DEFAULT 'none'");
  await ensureColumn(env, "records", "conflict_id", "TEXT");
  await ensureColumn(env, "outbox", "mutation_id", "TEXT");
  await ensureColumn(env, "outbox", "base_version", "INTEGER");
  await env.DB.prepare(`CREATE TABLE IF NOT EXISTS sync_conflicts (
     id TEXT PRIMARY KEY,
     record_id TEXT NOT NULL,
     collection TEXT NOT NULL,
     local_data TEXT NOT NULL,
     remote_data TEXT NOT NULL,
     remote_odoo_id INTEGER,
     status TEXT NOT NULL DEFAULT 'open',
     resolution TEXT,
     created_at INTEGER NOT NULL,
     resolved_at INTEGER
   )`).run();
  await env.DB.prepare(`CREATE TABLE IF NOT EXISTS audit_events (
     id TEXT PRIMARY KEY,
     department_id INTEGER,
     seq INTEGER,
     event_type TEXT NOT NULL,
     subject TEXT,
     actor_user_id INTEGER,
     data TEXT,
     at INTEGER NOT NULL,
     hash TEXT
   )`).run();
  schemaReady = true;
}
async function ensureColumn(env, table2, column, definition) {
  try {
    const info = await env.DB.prepare(`PRAGMA table_info(${table2})`).all();
    if ((info.results || []).some((row) => row.name === column)) return;
    await env.DB.prepare(`ALTER TABLE ${table2} ADD COLUMN ${column} ${definition}`).run();
  } catch (error) {
    if (!/duplicate column/i.test(String(error || ""))) throw error;
  }
}
function envOdooSettings(env) {
  return {
    "odoo.url": env.ODOO_URL || env.SARANG_ODOO_URL || "",
    "odoo.db": env.ODOO_DB || "",
    "odoo.user": env.ODOO_USER || "",
    "odoo.password": env.ODOO_PASSWORD || "",
    "sarang.api.url": env.SARANG_API_URL || env.SARANG_ODOO_URL || "",
    "sarang.api.token": env.SARANG_API_TOKEN || "",
    "sarang.api.refresh": env.SARANG_API_REFRESH || ""
  };
}
async function loadSettings(env) {
  const result = await env.DB.prepare("SELECT key, value FROM settings").all();
  const settings = {};
  for (const row of result.results || []) settings[row.key] = row.value;
  for (const [key, value] of Object.entries(envOdooSettings(env))) {
    if (value) settings[key] = value;
  }
  return settings;
}
function setSetting(env, key, value) {
  return env.DB.prepare(
    "INSERT INTO settings (key, value) VALUES (?, ?) ON CONFLICT(key) DO UPDATE SET value = excluded.value"
  ).bind(key, String(value)).run();
}
async function sarangApiCall(env, settings, path, method = "GET", body = null, extraHeaders = {}) {
  const base = normalizeOrigin(
    settings["sarang.api.url"] || settings["odoo.url"] || env.SARANG_API_URL || env.SARANG_ODOO_URL || env.ODOO_URL || ""
  );
  if (!base) throw new Error("URL Sarang API belum diisi.");
  const token = settings["sarang.api.token"];
  const headers = { accept: "application/json", ...extraHeaders };
  if (token) headers.authorization = `Bearer ${token}`;
  if (body !== null) headers["content-type"] = "application/json";
  if (method !== "GET" && !headers["Idempotency-Key"] && !headers["idempotency-key"]) {
    headers["Idempotency-Key"] = `sarang-${Date.now()}-${Math.random().toString(36).slice(2)}`;
  }
  const response = await fetchWithTimeout(`${base}${path}`, {
    method,
    headers,
    body: body !== null ? JSON.stringify(body) : void 0
  });
  const text = await response.text();
  let payload;
  try {
    payload = text ? JSON.parse(text) : null;
  } catch {
    payload = { raw: text };
  }
  if (!response.ok) {
    const err = new Error(`Sarang API ${method} ${path}: HTTP ${response.status}`);
    err.status = response.status;
    err.payload = payload;
    const ra = response.headers.get("retry-after");
    if (ra) err.retryAfter = ra;
    throw err;
  }
  return payload;
}
async function handleSarangToken(request, env) {
  const settings = await loadSettings(env);
  let body;
  try {
    body = await request.json();
  } catch {
    body = {};
  }
  const identifier = String(body.identifier || body.username || body.email || "").trim();
  const password = String(body.password || "");
  const deviceName = String(body.device_name || "sarang-webapp").trim();
  if (!identifier || !password) return problem2(422, "validation_failed", "identifier dan password wajib.");
  try {
    const result = await sarangApiCall(env, settings, "/v1/auth/token", "POST", { identifier, password, device_name: deviceName }, { "Idempotency-Key": `sarang-${Date.now()}` });
    if (result && result.token) await setSetting(env, "sarang.api.token", result.token);
    if (result && result.refresh_token) await setSetting(env, "sarang.api.refresh", result.refresh_token);
    return jsonBody({ ok: true, token: result && result.token ? result.token : null });
  } catch (error) {
    return problem2(error.status || 502, "sarang_api_error", String(error.message || error), error.retryAfter ? { "retry-after": String(error.retryAfter) } : {});
  }
}
async function handleSarangNotifications(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  const settings = await loadSettings(env);
  let rest = "";
  if (url.pathname.startsWith("/api/notifications/")) rest = decodeURIComponent(url.pathname.slice("/api/notifications/".length));
  const target = rest ? `/v1/notifications/${rest}` : "/v1/notifications";
  let body = null;
  if (request.method !== "GET" && request.method !== "DELETE") {
    try {
      body = await request.json();
    } catch {
      body = null;
    }
  }
  const extraHeaders = {};
  const idempotencyKey = request.headers.get("Idempotency-Key") || request.headers.get("idempotency-key");
  if (idempotencyKey) extraHeaders["Idempotency-Key"] = idempotencyKey;
  if (request.method !== "GET" && !idempotencyKey) extraHeaders["Idempotency-Key"] = `sarang-${Date.now()}`;
  try {
    const result = await sarangApiCall(env, settings, target, request.method, body, extraHeaders);
    return jsonBody(result);
  } catch (error) {
    return problem2(error.status || 502, "sarang_api_error", String(error.message || error), error.retryAfter ? { "retry-after": String(error.retryAfter) } : {});
  }
}
async function handleSarangProxy(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  const settings = await loadSettings(env);
  const rest = url.pathname.slice("/api/sarang/".length);
  const target = `/v1/${rest}`;
  let body = null;
  if (request.method !== "GET" && request.method !== "DELETE") {
    try {
      body = await request.json();
    } catch {
      body = null;
    }
  }
  const extraHeaders = {};
  const idempotencyKey = request.headers.get("Idempotency-Key") || request.headers.get("idempotency-key");
  if (idempotencyKey) extraHeaders["Idempotency-Key"] = idempotencyKey;
  try {
    const result = await sarangApiCall(env, settings, target, request.method, body, extraHeaders);
    return jsonBody(result);
  } catch (error) {
    return problem2(error.status || 502, "sarang_api_error", String(error.message || error), error.retryAfter ? { "retry-after": String(error.retryAfter) } : {});
  }
}
var __rateBuckets = /* @__PURE__ */ new Map();
function rateLimit(request, key, limit = 60, windowMs = 6e4) {
  const ip = request.headers.get("cf-connecting-ip") || request.headers.get("x-forwarded-for") || "local";
  const bucketKey = `${ip}:${key}`;
  const now = Date.now();
  const bucket = __rateBuckets.get(bucketKey) || { count: 0, reset: now + windowMs };
  if (now > bucket.reset) {
    bucket.count = 0;
    bucket.reset = now + windowMs;
  }
  bucket.count += 1;
  __rateBuckets.set(bucketKey, bucket);
  return bucket.count <= limit;
}
async function currentSession(request, env) {
  const header = request.headers.get("authorization") || "";
  const match = /^Bearer\s+(.+)$/i.exec(header.trim());
  if (!match) return null;
  const row = await env.DB.prepare("SELECT * FROM sessions WHERE token = ?").bind(match[1].trim()).first();
  if (!row) return null;
  if (Number(row.expires_at) < Date.now()) {
    await env.DB.prepare("DELETE FROM sessions WHERE token = ?").bind(row.token).run();
    return null;
  }
  return row;
}
async function fetchWithTimeout(url, init, timeoutMs = 15e3) {
  return fetch(url, { ...init, signal: AbortSignal.timeout(timeoutMs) });
}
async function odooListDatabases(origin) {
  try {
    const response = await fetchWithTimeout(
      `${origin}/web/database/list`,
      {
        method: "POST",
        headers: { "content-type": "application/json", accept: "application/json" },
        body: JSON.stringify({ jsonrpc: "2.0", method: "call", params: {} })
      },
      1e4
    );
    const payload = JSON.parse(await response.text());
    const list = payload?.result;
    if (Array.isArray(list)) return { ok: true, databases: list.map(String) };
    return { ok: false, message: payload?.error?.data?.message || "Daftar database Odoo tidak tersedia." };
  } catch (error) {
    return { ok: false, message: String(error) };
  }
}
async function odooLogin(env, settings, credentials = {}) {
  const origin = normalizeOrigin(settings["odoo.url"]);
  if (!origin) return { ok: false, message: "URL Odoo belum diisi di layar Akun." };
  let database = settings["odoo.db"] || "";
  if (!database) {
    const discovery = await odooListDatabases(origin);
    if (discovery.ok && discovery.databases.length === 1) {
      database = discovery.databases[0];
      await setSetting(env, "odoo.db", database);
      settings["odoo.db"] = database;
    } else if (discovery.ok && discovery.databases.length === 0) {
      return { ok: false, message: "Odoo tidak memiliki database. Buat database baru dulu." };
    } else if (discovery.ok) {
      return {
        ok: false,
        message: `Odoo memiliki ${discovery.databases.length} database; isi nama database di layar Akun.`
      };
    }
  }
  const params = {
    login: credentials.login || settings["odoo.user"] || "admin",
    password: credentials.password !== void 0 ? credentials.password : settings["odoo.password"] || ""
  };
  if (database) params.db = database;
  let response;
  try {
    response = await fetchWithTimeout(`${origin}/web/session/authenticate`, {
      method: "POST",
      headers: { "content-type": "application/json", accept: "application/json" },
      body: JSON.stringify({ jsonrpc: "2.0", method: "call", params })
    });
  } catch (error) {
    return { ok: false, offline: true, message: `Odoo tidak bisa dihubungi: ${error}` };
  }
  const text = await response.text();
  let payload;
  try {
    payload = JSON.parse(text);
  } catch {
    if (response.status >= 500) {
      return { ok: false, offline: true, message: `Odoo tidak bisa dihubungi (HTTP ${response.status}).` };
    }
    return { ok: false, message: `Odoo menjawab bukan JSON (HTTP ${response.status}).` };
  }
  if (payload.error) {
    const detail = payload.error?.data?.message || payload.error?.message || "Odoo menolak login.";
    const firstLine = String(detail).split("\n")[0];
    if (!database && /required positional argument: 'db'|database.*not.*(found|exist)/i.test(firstLine)) {
      return {
        ok: false,
        message: "Nama database Odoo wajib diisi di layar Akun (Odoo 20 menutup daftar database)."
      };
    }
    return { ok: false, message: firstLine };
  }
  const result = payload.result || {};
  if (!result.uid) return { ok: false, message: "Odoo menerima permintaan tetapi tidak memberi uid." };
  let sessionId = "";
  const cookies = typeof response.headers.getSetCookie === "function" ? response.headers.getSetCookie() : [];
  for (const raw of cookies) {
    const match = /(?:^|;\s*)session_id=([^;]+)/.exec(raw);
    if (match) sessionId = match[1];
  }
  if (!sessionId) {
    const match = /session_id=([^;]+)/.exec(response.headers.get("set-cookie") || "");
    if (match) sessionId = match[1];
  }
  if (!sessionId) return { ok: false, message: "Odoo tidak mengirim cookie sesi." };
  await setSetting(env, "odoo.session", sessionId);
  await setSetting(env, "odoo.connected", "1");
  settings["odoo.session"] = sessionId;
  await setSetting(env, "odoo.uid", String(result.uid));
  const role = await odooRole(env, settings, result.uid);
  await setSetting(env, "auth.role", role);
  const login = String(credentials.login || params.login || "admin").trim();
  const salt = settings["auth.salt"] || randomToken2();
  const hash = await pbkdf2(String(params.password || ""), salt);
  await env.DB.batch([
    env.DB.prepare("INSERT OR REPLACE INTO settings (key, value) VALUES ('auth.login', ?)").bind(login),
    env.DB.prepare("INSERT OR REPLACE INTO settings (key, value) VALUES ('auth.salt', ?)").bind(salt),
    env.DB.prepare("INSERT OR REPLACE INTO settings (key, value) VALUES ('auth.hash', ?)").bind(hash)
  ]);
  return {
    ok: true,
    uid: result.uid,
    sessionId,
    name: String(result.name || result.username || login),
    role
  };
}
function normalizeGroupName(name) {
  return String(name || "").toLowerCase().replace(/\s+/g, " ").trim();
}
var ROLE_GROUPS = /* @__PURE__ */ new Map([
  ["sarang semut: surveyor", "surveyor"],
  ["sarang semut: ratu koloni", "ratu"],
  ["sarang semut: kasir", "kasir"],
  ["sarang semut: admin", "admin"],
  ["sarang semut: member", "semut"],
  ["sarang semut: kurir", "semut"],
  ["sarang pustaka: admin", "admin"],
  ["sarang pustaka: pustakawan", "pustakawan"],
  ["sarang pustaka: anggota", "anggota"],
  ["sarang pustaka: tamu", "anggota"],
  ["settings", "admin"],
  ["access rights", "admin"],
  // Odoo 19/20 mengganti nama grup sistem menjadi "Administrator".
  ["administrator", "admin"],
  ["role / administrator", "admin"],
  ["erp manager", "admin"]
]);
var ROLE_PRECEDENCE = ["admin", "ratu", "pustakawan", "kasir", "surveyor", "anggota", "semut"];
async function odooRole(env, settings, uid) {
  try {
    let ids = [];
    try {
      const users = await odooCall(env, settings, "res.users", "read", [[uid], ["group_ids"]]);
      ids = Array.isArray(users) && users.length ? users[0].group_ids || [] : [];
    } catch {
      const users = await odooCall(env, settings, "res.users", "read", [[uid], ["groups_id"]]);
      ids = Array.isArray(users) && users.length ? users[0].groups_id || [] : [];
    }
    if (!ids.length) return "semut";
    const groups = await odooCall(env, settings, "res.groups", "read", [ids, ["name"]]);
    const found = /* @__PURE__ */ new Set();
    for (const group of groups || []) {
      const role = ROLE_GROUPS.get(normalizeGroupName(group.name));
      if (role) found.add(role);
    }
    for (const role of ROLE_PRECEDENCE) {
      if (found.has(role)) return role;
    }
  } catch {
  }
  return "semut";
}
async function odooCall(env, settings, model, method, args = [], kwargs = {}) {
  const origin = normalizeOrigin(settings["odoo.url"]);
  if (!origin) throw new Error("URL Odoo belum diisi.");
  const headers = { "content-type": "application/json", accept: "application/json" };
  if (settings["odoo.session"]) headers.cookie = `session_id=${settings["odoo.session"]}`;
  const response = await fetchWithTimeout(`${origin}/web/dataset/call_kw`, {
    method: "POST",
    headers,
    body: JSON.stringify({ jsonrpc: "2.0", method: "call", params: { model, method, args, kwargs } })
  });
  const text = await response.text();
  let payload;
  try {
    payload = JSON.parse(text);
  } catch {
    throw new Error(`Odoo ${model}.${method}: jawaban bukan JSON (HTTP ${response.status}).`);
  }
  if (payload.error) {
    const message2 = payload.error?.data?.message || payload.error?.message || `Odoo menolak ${model}.${method}.`;
    const error = new Error(String(message2).split("\n")[0]);
    error.sessionInvalid = response.status === 401 || /session|access denied/i.test(String(message2));
    throw error;
  }
  return payload.result;
}
async function odooReady(env, settings) {
  if (!settings["odoo.url"]) return { ok: false, message: "URL Odoo belum diisi." };
  if (!settings["odoo.session"]) return odooLogin(env, settings);
  try {
    await odooCall(env, settings, "ir.attachment", "search_read", [[["name", "=", "__sarang_ping__"]]], {
      fields: ["id"],
      limit: 1
    });
    return { ok: true };
  } catch (error) {
    if (error.sessionInvalid) {
      await setSetting(env, "odoo.session", "");
      delete settings["odoo.session"];
      return odooLogin(env, settings);
    }
    return { ok: false, message: String(error) };
  }
}
async function createSyncConflict(env, existing, remoteSerialized, remoteOdooId) {
  const id = crypto.randomUUID();
  const now = Date.now();
  const open = await env.DB.prepare(
    "SELECT id FROM sync_conflicts WHERE record_id = ? AND status = 'open' LIMIT 1"
  ).bind(existing.id).first();
  if (open) {
    await env.DB.prepare("UPDATE sync_conflicts SET remote_data = ?, remote_odoo_id = ?, created_at = ? WHERE id = ?").bind(remoteSerialized, remoteOdooId || null, now, open.id).run();
    await env.DB.prepare("UPDATE records SET conflict_id = ? WHERE id = ?").bind(open.id, existing.id).run();
    return open.id;
  }
  await env.DB.prepare(
    "INSERT INTO sync_conflicts (id, record_id, collection, local_data, remote_data, remote_odoo_id, status, created_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?)"
  ).bind(id, existing.id, existing.collection, existing.data, remoteSerialized, remoteOdooId || null, "open", now).run();
  await env.DB.prepare("UPDATE records SET conflict_id = ?, conflict_state = ? WHERE id = ?").bind(id, "conflict", existing.id).run();
  return id;
}
async function handleAudit(request, env, url) {
  if (!rateLimit(request, "audit", 30, 6e4)) return problem2(429, "rate_limited", "Terlalu banyak permintaan.");
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  const settings = await loadSettings(env);
  const target = "/v1/events";
  try {
    const result = await sarangApiCall(env, settings, target, "GET", null, {});
    return jsonBody(result);
  } catch (error) {
    return problem2(error.status || 502, "sarang_api_error", String(error.message || error), error.retryAfter ? { "retry-after": String(error.retryAfter) } : {});
  }
}
async function handleConflicts(request, env, url) {
  if (!rateLimit(request, "conflicts", 30, 6e4)) return problem2(429, "rate_limited", "Terlalu banyak permintaan.");
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  if (request.method === "GET") {
    const rows = await env.DB.prepare(
      "SELECT * FROM sync_conflicts WHERE status = 'open' ORDER BY created_at DESC LIMIT 200"
    ).all();
    return jsonBody({
      items: (rows.results || []).map((row) => ({
        id: row.id,
        record_id: row.record_id,
        collection: row.collection,
        local: safeJson(row.local_data),
        remote: safeJson(row.remote_data),
        created_at: Number(row.created_at || 0)
      }))
    });
  }
  if (request.method !== "POST") return problem2(405, "method_not_allowed", "Metode tidak didukung.");
  let body;
  try {
    body = await request.json();
  } catch {
    return problem2(400, "invalid_json", "Isi permintaan bukan JSON.");
  }
  const conflictId = String(body?.id || url.searchParams.get("id") || "").trim();
  const choice = String(body?.resolution || body?.choice || "").trim().toLowerCase();
  if (!conflictId) return problem2(400, "missing_id", "id konflik wajib.");
  if (choice !== "local" && choice !== "remote") {
    return problem2(400, "invalid_resolution", "resolution harus local atau remote.");
  }
  const conflict = await env.DB.prepare("SELECT * FROM sync_conflicts WHERE id = ?").bind(conflictId).first();
  if (!conflict) return problem2(404, "not_found", "Konflik tidak ditemukan.");
  const record = await env.DB.prepare("SELECT * FROM records WHERE id = ?").bind(conflict.record_id).first();
  if (!record) return problem2(404, "not_found", "Catatan konflik tidak ditemukan.");
  if (choice === "local") {
    await env.DB.prepare("UPDATE records SET dirty = 1, conflict_state = 'none', conflict_id = NULL, updated_at = ? WHERE id = ?").bind(Date.now(), record.id).run();
    await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'upsert' AND status = 'pending'").bind(record.id).run();
    await env.DB.prepare("INSERT INTO outbox (record_id, collection, op, odoo_id, status, created_at) VALUES (?, ?, 'upsert', ?, 'pending', ?)").bind(record.id, record.collection, record.odoo_id || null, Date.now()).run();
  } else {
    let remoteData = {};
    try {
      remoteData = JSON.parse(conflict.remote_data || "{}");
    } catch {
      remoteData = {};
    }
    const serialized = JSON.stringify(remoteData);
    await env.DB.prepare("UPDATE records SET data = ?, dirty = 0, conflict_state = ?, conflict_id = NULL, updated_at = ?, version = ? WHERE id = ?").bind(serialized, "none", Date.now(), Number(record.version || 1) + 1, record.id).run();
  }
  await env.DB.prepare("UPDATE sync_conflicts SET status = 'resolved', resolution = ?, resolved_at = ? WHERE id = ?").bind(choice, Date.now(), conflictId).run();
  return jsonBody({ ok: true, id: conflictId, resolution: choice });
}
function safeJson(value) {
  try {
    const parsed = JSON.parse(String(value || "{}"));
    return parsed && typeof parsed === "object" ? parsed : {};
  } catch {
    return {};
  }
}
function isDedicatedSyncCollection(collection) {
  const value = String(collection || "");
  return value === "website" || value === "web_page" || value === "blog_post" || value.startsWith("pustaka_");
}
async function syncNow(env) {
  const settings = await loadSettings(env);
  const report = { ok: false, status: "luring", message: "", pushed: 0, pulled: 0, pending: 0, conflicts: 0, connected: false, at: (/* @__PURE__ */ new Date()).toISOString() };
  const pendingRow = await env.DB.prepare("SELECT COUNT(*) AS total FROM outbox WHERE status = 'pending'").first();
  report.pending = Number(pendingRow?.total || 0);
  if (!settings["odoo.url"]) {
    report.status = "nonaktif";
    report.message = "URL Odoo belum diisi. Data tetap tersimpan di D1.";
    await saveSyncState(env, report);
    return report;
  }
  const ready = await odooReady(env, settings);
  if (!ready.ok) {
    report.status = "luring";
    const detail = String(ready.message || "").replace(/\.+$/, "");
    report.message = `Odoo belum bisa dihubungi: ${detail}. Data tetap tersimpan di D1.`;
    await saveSyncState(env, report);
    return report;
  }
  report.connected = true;
  try {
    const rows = await env.DB.prepare("SELECT * FROM outbox WHERE status = 'pending' ORDER BY id LIMIT 40").all();
    for (const row of rows.results || []) {
      if (isDedicatedSyncCollection(row.collection)) continue;
      try {
        if (row.op === "delete") {
          if (row.odoo_id) await odooCall(env, settings, "ir.attachment", "unlink", [[row.odoo_id]]);
          await env.DB.prepare("DELETE FROM outbox WHERE id = ?").bind(row.id).run();
          await env.DB.prepare("DELETE FROM records WHERE id = ? AND deleted = 1").bind(row.record_id).run();
          report.pushed += 1;
          continue;
        }
        const record = await env.DB.prepare("SELECT * FROM records WHERE id = ? AND deleted = 0").bind(row.record_id).first();
        if (!record) {
          await env.DB.prepare("DELETE FROM outbox WHERE id = ?").bind(row.id).run();
          continue;
        }
        const name = attachmentName(record.collection, record.id);
        const datas = base64EncodeText(record.data);
        let odooId = row.odoo_id || record.odoo_id;
        if (!odooId) {
          const found = await odooCall(env, settings, "ir.attachment", "search_read", [[["name", "=", name]]], {
            fields: ["id"],
            limit: 1
          });
          if (Array.isArray(found) && found.length) odooId = found[0].id;
        }
        if (odooId) {
          await odooCall(env, settings, "ir.attachment", "write", [[odooId], { name, raw: datas }]);
        } else {
          odooId = await odooCall(env, settings, "ir.attachment", "create", [
            { name, raw: datas, mimetype: "application/json" }
          ]);
        }
        await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'upsert' AND id <= ?").bind(record.id, row.id).run();
        const newer = await env.DB.prepare("SELECT COUNT(*) AS total FROM outbox WHERE record_id = ?").bind(record.id).first();
        const remaining = Number(newer?.total || 0);
        await env.DB.prepare("UPDATE records SET odoo_id = ?, dirty = ? WHERE id = ?").bind(odooId, remaining > 0 ? 1 : 0, record.id).run();
        report.pushed += 1;
      } catch (error) {
        const attempts = Number(row.attempts || 0) + 1;
        const message2 = String(error).split("\n")[0];
        if (/session|access denied/i.test(message2)) {
          await setSetting(env, "odoo.session", "");
          settings["odoo.session"] = "";
          report.message = "Sesi Odoo berakhir; akan dicoba lagi pada sinkron berikutnya.";
          break;
        }
        await env.DB.prepare(
          "UPDATE outbox SET attempts = ?, last_error = ?, status = CASE WHEN ? >= 6 THEN 'blocked' ELSE 'pending' END WHERE id = ?"
        ).bind(attempts, message2, attempts, row.id).run();
        report.message = message2;
      }
    }
  } catch (error) {
    report.message = String(error);
  }
  try {
    const watermark = String(settings["sync.watermark"] || SYNC_WATERMARK_START);
    const rows = await odooCall(
      env,
      settings,
      "ir.attachment",
      "search_read",
      [[["name", "like", SYNC_ATTACHMENT_PREFIX], ["write_date", ">", watermark]]],
      { fields: ["id", "name", "raw", "write_date"], limit: 120, order: "write_date asc" }
    );
    let newest = watermark;
    for (const row of rows || []) {
      const name = String(row.name || "");
      const match = ATTACHMENT_NAME.exec(name);
      if (!match) continue;
      const [, collection, recordId] = match;
      if (String(row.write_date || "") > newest) newest = String(row.write_date);
      if (!COLLECTIONS.has(collection)) continue;
      if (isDedicatedSyncCollection(collection)) continue;
      let data;
      try {
        data = JSON.parse(base64DecodeText(row.raw || row.datas || ""));
        if (!data || typeof data !== "object" || Array.isArray(data)) continue;
      } catch {
        continue;
      }
      const existing = await env.DB.prepare("SELECT * FROM records WHERE id = ?").bind(recordId).first();
      const serialized = JSON.stringify(data);
      if (!existing) {
        const stamp = Date.now();
        await env.DB.prepare(
          "INSERT INTO records (id, collection, odoo_id, data, created_at, updated_at, dirty, deleted, version, conflict_state) VALUES (?, ?, ?, ?, ?, ?, 0, 0, 1, ?)"
        ).bind(recordId, collection, row.id, serialized, stamp, stamp, "none").run();
        report.pulled += 1;
      } else if (Number(existing.deleted)) {
        if (!existing.odoo_id) await env.DB.prepare("UPDATE records SET odoo_id = ? WHERE id = ?").bind(row.id, recordId).run();
      } else if (!Number(existing.dirty) && existing.data !== serialized) {
        await env.DB.prepare("UPDATE records SET odoo_id = ?, data = ?, updated_at = ?, dirty = 0, version = ?, conflict_state = ?, conflict_id = NULL WHERE id = ?").bind(row.id, serialized, Date.now(), Number(existing.version || 1) + 1, "none", recordId).run();
        report.pulled += 1;
      } else if (Number(existing.dirty) && existing.data !== serialized) {
        await createSyncConflict(env, existing, serialized, row.id);
        await env.DB.prepare("UPDATE records SET conflict_state = ? WHERE id = ? AND conflict_state != ?").bind("conflict", recordId, "conflict").run();
        report.conflicts = (report.conflicts || 0) + 1;
      } else if (!existing.odoo_id) {
        await env.DB.prepare("UPDATE records SET odoo_id = ? WHERE id = ?").bind(row.id, recordId).run();
      }
    }
    await setSetting(env, "sync.watermark", newest);
  } catch (error) {
    if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
  }
  try {
    await syncWebsiteDomain(env, settings, report);
  } catch (error) {
    if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
  }
  try {
    await syncPustakaDomain(env, settings, report);
  } catch (error) {
    if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
  }
  try {
    await syncEventDomain(env, settings, report);
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
  }
  try {
    await syncDonationDomain(env, settings, report);
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
  }
  try {
    await syncColonyDomain(env, settings, report);
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
  }
  try {
    await syncTheaterDomain(env, settings, report);
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
  }
  try {
    await syncProductDomain(env, settings, report);
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
  }
  try {
    await syncMembershipDomain(env, settings, report);
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
  }
  try {
    await syncMissionDomain(env, settings, report);
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
  }
  try {
    await syncResourceDomain(env, settings, report);
  } catch (error) {
    if (!/session|access denied/i.test(String(error || ""))) {
      if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
    } else {
      throw error;
    }
  }
  const pendingAfter = await env.DB.prepare("SELECT COUNT(*) AS total FROM outbox WHERE status = 'pending'").first();
  report.pending = Number(pendingAfter?.total || 0);
  report.ok = true;
  report.status = "tersambung";
  report.message = report.message || `Tersinkron dengan Odoo \u2014 ${report.pushed} dikirim, ${report.pulled} diterima` + (report.pending ? `, ${report.pending} menunggu.` : ".");
  await saveSyncState(env, report);
  return report;
}
async function syncWebsiteDomain(env, settings, report) {
  const collections = /* @__PURE__ */ new Set(["website", "web_page", "blog_post"]);
  const watermarkKey = "sync.website_watermark";
  let watermark = String(settings[watermarkKey] || SYNC_WATERMARK_START);
  try {
    const rows = await env.DB.prepare("SELECT * FROM outbox WHERE status = 'pending' ORDER BY id LIMIT 40").all();
    for (const row of rows.results || []) {
      if (!collections.has(row.collection)) continue;
      try {
        if (row.op === "delete") {
          if (row.odoo_id) {
            const model = row.collection === "website" ? "website" : row.collection === "web_page" ? "website.page" : "blog.post";
            await odooCall(env, settings, model, "unlink", [[row.odoo_id]]);
          }
          await env.DB.prepare("DELETE FROM outbox WHERE id = ?").bind(row.id).run();
          await env.DB.prepare("DELETE FROM records WHERE id = ? AND deleted = 1").bind(row.record_id).run();
          report.pushed += 1;
          continue;
        }
        const record = await env.DB.prepare("SELECT * FROM records WHERE id = ? AND deleted = 0").bind(row.record_id).first();
        if (!record) {
          await env.DB.prepare("DELETE FROM outbox WHERE id = ?").bind(row.id).run();
          continue;
        }
        const data = recordData(record);
        let odooId = row.odoo_id || record.odoo_id;
        if (record.collection === "website") {
          const payload = { name: String(data.name || "").trim() || "Website", domain: data.domain ? String(data.domain).trim() : false };
          if (odooId) {
            await odooCall(env, settings, "website", "write", [[odooId], payload]);
          } else {
            odooId = await odooCall(env, settings, "website", "create", [payload]);
          }
        } else if (record.collection === "blog_post") {
          let blogId = data.blog_odoo_id || null;
          const websiteOdooId = await odooIdForCollection(env, "website", data.website_id);
          if (!blogId && websiteOdooId) {
            const found = await odooCall(env, settings, "blog.blog", "search_read", [[["website_id", "=", websiteOdooId]]], { fields: ["id"], limit: 1 });
            if (Array.isArray(found) && found.length) blogId = found[0].id;
            else blogId = await odooCall(env, settings, "blog.blog", "create", [{ name: "Artikel", website_id: websiteOdooId }]);
            data.blog_odoo_id = blogId;
          }
          const payload = {
            name: String(data.title || "").trim() || "Tanpa judul",
            subtitle: String(data.subtitle || "").trim(),
            content: String(data.body_html || ""),
            is_published: !!data.is_published
          };
          if (blogId) payload.blog_id = blogId;
          if (websiteOdooId) payload.website_id = websiteOdooId;
          if (odooId) {
            await odooCall(env, settings, "blog.post", "write", [[odooId], payload]);
          } else {
            odooId = await odooCall(env, settings, "blog.post", "create", [payload]);
          }
        } else if (record.collection === "web_page") {
          const websiteOdooId = await odooIdForCollection(env, "website", data.website_id);
          const arch = `<div class="container"><h1>${escapeHtml(String(data.title || ""))}</h1>${String(data.body_html || "")}</div>`;
          let viewId = data.view_odoo_id || null;
          if (!viewId) {
            viewId = await odooCall(env, settings, "ir.ui.view", "create", [{ name: String(data.title || "Halaman"), type: "qweb", arch_db: arch, website_id: websiteOdooId || false }]);
            data.view_odoo_id = viewId;
          } else {
            await odooCall(env, settings, "ir.ui.view", "write", [[viewId], { arch_db: arch }]);
          }
          const pagePayload = { name: String(data.title || "").trim() || "Halaman", website_id: websiteOdooId || false, view_id: viewId, is_published: !!data.is_published };
          if (odooId) {
            await odooCall(env, settings, "website.page", "write", [[odooId], pagePayload]);
          } else {
            odooId = await odooCall(env, settings, "website.page", "create", [pagePayload]);
          }
        }
        const enriched = JSON.stringify(data);
        await env.DB.prepare("UPDATE records SET odoo_id = ?, data = ?, dirty = 0 WHERE id = ?").bind(odooId, enriched, record.id).run();
        await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'upsert' AND id <= ?").bind(record.id, row.id).run();
        report.pushed += 1;
      } catch (error) {
        const attempts = Number(row.attempts || 0) + 1;
        const message2 = String(error).split("\n")[0];
        await env.DB.prepare(
          "UPDATE outbox SET attempts = ?, last_error = ?, status = CASE WHEN ? >= 6 THEN 'blocked' ELSE 'pending' END WHERE id = ?"
        ).bind(attempts, message2, attempts, row.id).run();
        if (/session|access denied/i.test(message2)) {
          await setSetting(env, "odoo.session", "");
          settings["odoo.session"] = "";
          throw error;
        }
      }
    }
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
  }
  const isMissingModel = (e) => /not found|404/i.test(String(e || ""));
  try {
    const sites = await odooCall(env, settings, "website", "search_read", [[["write_date", ">=", watermark]]], { fields: ["id", "name", "domain", "write_date"], limit: 120, order: "write_date asc" });
    for (const r of sites || []) {
      await upsertOdooRecord(env, "website", r.id, {
        name: r.name,
        domain: r.domain || "",
        colony_code: colonyCodeFromDomain(r.domain || ""),
        public_url: r.domain ? `https://${r.domain}` : "",
        updated_at: r.write_date
      }, r.write_date, watermark);
      if (String(r.write_date || "") > watermark) watermark = String(r.write_date);
    }
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!isMissingModel(error)) report.message = report.message || String(error);
  }
  try {
    const posts = await odooCall(env, settings, "blog.post", "search_read", [[["write_date", ">=", watermark]]], { fields: ["id", "name", "subtitle", "content", "is_published", "website_id", "write_date"], limit: 120, order: "write_date asc" });
    for (const r of posts || []) {
      const websiteLocalId = await localIdForOdoo(env, "website", Array.isArray(r.website_id) ? r.website_id[0] : r.website_id);
      const data = { title: r.name, subtitle: r.subtitle || "", body_html: r.content || "", is_published: !!r.is_published, website_id: websiteLocalId || "", published_at: r.is_published ? r.write_date || "" : "" };
      await upsertOdooRecord(env, "blog_post", r.id, data, r.write_date, watermark);
      if (String(r.write_date || "") > watermark) watermark = String(r.write_date);
    }
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!isMissingModel(error)) report.message = report.message || String(error);
  }
  try {
    const pages = await odooCall(env, settings, "website.page", "search_read", [[["write_date", ">=", watermark]]], { fields: ["id", "name", "website_id", "view_id", "is_published", "write_date"], limit: 120, order: "write_date asc" });
    for (const r of pages || []) {
      const websiteLocalId = await localIdForOdoo(env, "website", Array.isArray(r.website_id) ? r.website_id[0] : r.website_id);
      let bodyHtml = "";
      const viewId = Array.isArray(r.view_id) ? r.view_id[0] : r.view_id;
      if (viewId) {
        try {
          const views = await odooCall(env, settings, "ir.ui.view", "read", [[viewId], ["arch_db"]]);
          const arch = Array.isArray(views) && views.length ? views[0]?.arch_db : "";
          bodyHtml = String(arch || "");
        } catch {
          bodyHtml = "";
        }
      }
      const data = { title: r.name || "", slug: "", summary: "", body_html: bodyHtml, is_published: !!r.is_published, website_id: websiteLocalId || "", published_at: r.is_published ? r.write_date || "" : "" };
      await upsertOdooRecord(env, "web_page", r.id, data, r.write_date, watermark);
      if (String(r.write_date || "") > watermark) watermark = String(r.write_date);
    }
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!isMissingModel(error)) report.message = report.message || String(error);
  }
  await setSetting(env, watermarkKey, watermark);
  settings[watermarkKey] = watermark;
}
async function syncPustakaDomain(env, settings, report) {
  const pustakaCollections = [...COLLECTIONS].filter((c) => String(c).startsWith("pustaka_"));
  const pustakaSet = new Set(pustakaCollections);
  const watermarkKey = "sync.pustaka_watermark";
  let watermark = String(settings[watermarkKey] || SYNC_WATERMARK_START);
  try {
    const rows = await env.DB.prepare("SELECT * FROM outbox WHERE status = 'pending' ORDER BY id LIMIT 40").all();
    for (const row of rows.results || []) {
      if (!pustakaSet.has(row.collection)) continue;
      try {
        if (row.op === "delete") {
          if (row.odoo_id) await odooCall(env, settings, "ir.attachment", "unlink", [[row.odoo_id]]);
          await env.DB.prepare("DELETE FROM outbox WHERE id = ?").bind(row.id).run();
          await env.DB.prepare("DELETE FROM records WHERE id = ? AND deleted = 1").bind(row.record_id).run();
          report.pushed += 1;
          continue;
        }
        const record = await env.DB.prepare("SELECT * FROM records WHERE id = ? AND deleted = 0").bind(row.record_id).first();
        if (!record) {
          await env.DB.prepare("DELETE FROM outbox WHERE id = ?").bind(row.id).run();
          continue;
        }
        const name = attachmentName(record.collection, record.id);
        const datas = base64EncodeText(record.data);
        let odooId = row.odoo_id || record.odoo_id;
        if (!odooId) {
          const found = await odooCall(env, settings, "ir.attachment", "search_read", [[["name", "=", name]]], {
            fields: ["id"],
            limit: 1
          });
          if (Array.isArray(found) && found.length) odooId = found[0].id;
        }
        if (odooId) {
          await odooCall(env, settings, "ir.attachment", "write", [[odooId], { name, raw: datas }]);
        } else {
          odooId = await odooCall(env, settings, "ir.attachment", "create", [
            { name, raw: datas, mimetype: "application/json" }
          ]);
        }
        await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'upsert' AND id <= ?").bind(record.id, row.id).run();
        const newer = await env.DB.prepare("SELECT COUNT(*) AS total FROM outbox WHERE record_id = ?").bind(record.id).first();
        const remaining = Number(newer?.total || 0);
        await env.DB.prepare("UPDATE records SET odoo_id = ?, dirty = ? WHERE id = ?").bind(odooId, remaining > 0 ? 1 : 0, record.id).run();
        report.pushed += 1;
      } catch (error) {
        const attempts = Number(row.attempts || 0) + 1;
        const message2 = String(error).split("\n")[0];
        await env.DB.prepare(
          "UPDATE outbox SET attempts = ?, last_error = ?, status = CASE WHEN ? >= 6 THEN 'blocked' ELSE 'pending' END WHERE id = ?"
        ).bind(attempts, message2, attempts, row.id).run();
        if (/session|access denied/i.test(message2)) {
          await setSetting(env, "odoo.session", "");
          settings["odoo.session"] = "";
          throw error;
        }
      }
    }
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
  }
  try {
    const rows = await odooCall(
      env,
      settings,
      "ir.attachment",
      "search_read",
      [[["name", "like", SYNC_ATTACHMENT_PREFIX], ["write_date", ">", watermark]]],
      { fields: ["id", "name", "raw", "write_date"], limit: 120, order: "write_date asc" }
    );
    let newest = watermark;
    for (const row of rows || []) {
      const name = String(row.name || "");
      const match = ATTACHMENT_NAME.exec(name);
      if (!match) continue;
      const [, collection, recordId] = match;
      if (!pustakaSet.has(collection)) continue;
      if (String(row.write_date || "") > newest) newest = String(row.write_date);
      let data;
      try {
        data = JSON.parse(base64DecodeText(row.raw || row.datas || ""));
        if (!data || typeof data !== "object" || Array.isArray(data)) continue;
      } catch {
        continue;
      }
      const existing = await env.DB.prepare("SELECT * FROM records WHERE id = ?").bind(recordId).first();
      const serialized = JSON.stringify(data);
      if (!existing) {
        const stamp = Date.now();
        await env.DB.prepare(
          "INSERT INTO records (id, collection, odoo_id, data, created_at, updated_at, dirty, deleted, version, conflict_state) VALUES (?, ?, ?, ?, ?, ?, 0, 0, 1, ?)"
        ).bind(recordId, collection, row.id, serialized, stamp, stamp, "none").run();
        report.pulled += 1;
      } else if (Number(existing.deleted)) {
        if (!existing.odoo_id) await env.DB.prepare("UPDATE records SET odoo_id = ? WHERE id = ?").bind(row.id, recordId).run();
      } else if (!Number(existing.dirty) && existing.data !== serialized) {
        await env.DB.prepare("UPDATE records SET odoo_id = ?, data = ?, updated_at = ?, dirty = 0, version = ?, conflict_state = ?, conflict_id = NULL WHERE id = ?").bind(row.id, serialized, Date.now(), Number(existing.version || 1) + 1, "none", recordId).run();
        report.pulled += 1;
      } else if (Number(existing.dirty) && existing.data !== serialized) {
        await createSyncConflict(env, existing, serialized, row.id);
        await env.DB.prepare("UPDATE records SET conflict_state = ? WHERE id = ? AND conflict_state != ?").bind("conflict", recordId, "conflict").run();
        report.conflicts = (report.conflicts || 0) + 1;
      } else if (!existing.odoo_id) {
        await env.DB.prepare("UPDATE records SET odoo_id = ? WHERE id = ?").bind(row.id, recordId).run();
      }
    }
    await setSetting(env, watermarkKey, newest);
    settings[watermarkKey] = newest;
  } catch (error) {
    if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
  }
}
async function syncResourceDomain(env, settings, report) {
  const watermarkKey = "sync.resource_watermark";
  let watermark = String(settings[watermarkKey] || SYNC_WATERMARK_START);
  try {
    const pending = await env.DB.prepare("SELECT * FROM outbox WHERE status = 'pending' ORDER BY id LIMIT 40").all();
    for (const row of pending.results || []) {
      if (row.collection !== "sarang_resource") continue;
      try {
        if (row.op === "delete") {
          if (row.odoo_id) await odooCall(env, settings, "sarang.resource", "unlink", [[row.odoo_id]]);
          await env.DB.prepare("DELETE FROM outbox WHERE id = ?").bind(row.id).run();
          await env.DB.prepare("DELETE FROM records WHERE id = ? AND deleted = 1").bind(row.record_id).run();
          report.pushed += 1;
          continue;
        }
        const record = await env.DB.prepare("SELECT * FROM records WHERE id = ? AND deleted = 0").bind(row.record_id).first();
        if (!record) {
          await env.DB.prepare("DELETE FROM outbox WHERE id = ?").bind(row.id).run();
          continue;
        }
        const data = recordData(record);
        const payload = {
          name: String(data.name || "").trim() || "Sumber Daya",
          kind: data.kind === "facility" ? "facility" : "commodity",
          unit: data.unit ? String(data.unit).trim() : false,
          active: data.active !== false
        };
        if (data.department_id) payload.department_id = Number(data.department_id);
        let odooId = row.odoo_id || record.odoo_id;
        if (odooId) {
          await odooCall(env, settings, "sarang.resource", "write", [[odooId], payload]);
        } else {
          odooId = await odooCall(env, settings, "sarang.resource", "create", [payload]);
        }
        await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'upsert' AND id <= ?").bind(record.id, row.id).run();
        const newer = await env.DB.prepare("SELECT COUNT(*) AS total FROM outbox WHERE record_id = ?").bind(record.id).first();
        const remaining = Number(newer?.total || 0);
        await env.DB.prepare("UPDATE records SET odoo_id = ?, dirty = ? WHERE id = ?").bind(odooId, remaining > 0 ? 1 : 0, record.id).run();
        report.pushed += 1;
      } catch (error) {
        const attempts = Number(row.attempts || 0) + 1;
        const message2 = String(error).split("\n")[0];
        await env.DB.prepare("UPDATE outbox SET attempts = ?, last_error = ?, status = CASE WHEN ? >= 6 THEN 'blocked' ELSE 'pending' END WHERE id = ?").bind(attempts, message2, attempts, row.id).run();
        if (/session|access denied/i.test(message2)) throw error;
      }
    }
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
  }
  try {
    const rows = await odooCall(env, settings, "sarang.resource", "search_read", [[["write_date", ">", watermark]]], {
      fields: ["id", "name", "kind", "unit", "department_id", "active", "version", "sarang_protocol_id", "write_date"],
      limit: 200,
      order: "write_date asc"
    });
    for (const r of rows || []) {
      const dept = Array.isArray(r.department_id) ? r.department_id : [r.department_id, ""];
      await upsertOdooRecord(env, "sarang_resource", r.id, {
        name: r.name,
        kind: r.kind,
        unit: r.unit || "",
        department_id: dept[0] || null,
        department_name: dept[1] || "",
        active: !!r.active,
        version: r.version || 1,
        sarang_protocol_id: r.sarang_protocol_id || "",
        updated_at: r.write_date
      }, r.write_date, watermark);
      if (String(r.write_date || "") > watermark) watermark = String(r.write_date);
    }
    await setSetting(env, watermarkKey, watermark);
    settings[watermarkKey] = watermark;
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
  }
}
async function odooIdForCollection(env, collection, localId) {
  if (!localId) return null;
  const row = await env.DB.prepare("SELECT odoo_id FROM records WHERE id = ? AND collection = ?").bind(localId, collection).first();
  return row?.odoo_id || null;
}
async function localIdForOdoo(env, collection, odooId) {
  if (!odooId) return null;
  const row = await env.DB.prepare("SELECT id FROM records WHERE collection = ? AND odoo_id = ?").bind(collection, odooId).first();
  return row?.id || null;
}
async function upsertOdooRecord(env, collection, odooId, data, writeDate, watermarkRef) {
  const existing = await env.DB.prepare("SELECT * FROM records WHERE collection = ? AND odoo_id = ?").bind(collection, odooId).first();
  const serialized = JSON.stringify(data);
  const now = Date.now();
  if (!existing) {
    const id = crypto.randomUUID();
    await env.DB.prepare("INSERT INTO records (id, collection, odoo_id, data, created_at, updated_at, dirty, deleted) VALUES (?, ?, ?, ?, ?, ?, 0, 0)").bind(id, collection, odooId, serialized, now, now).run();
  } else if (!Number(existing.dirty) && !Number(existing.deleted) && existing.data !== serialized) {
    await env.DB.prepare("UPDATE records SET data = ?, updated_at = ? WHERE id = ?").bind(serialized, now, existing.id).run();
  }
}
function escapeHtml(s) {
  return String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");
}
async function saveSyncState(env, report) {
  await env.DB.batch([
    env.DB.prepare("INSERT OR REPLACE INTO settings (key, value) VALUES ('sync.last_at', ?)").bind(String(Date.now())),
    env.DB.prepare("INSERT OR REPLACE INTO settings (key, value) VALUES ('sync.last_status', ?)").bind(report.status),
    env.DB.prepare("INSERT OR REPLACE INTO settings (key, value) VALUES ('sync.last_message', ?)").bind(report.message),
    env.DB.prepare("INSERT OR REPLACE INTO settings (key, value) VALUES ('odoo.connected', ?)").bind(report.connected ? "1" : "0")
  ]);
}
function publicSettings(settings) {
  return {
    odoo_url: settings["odoo.url"] || "",
    odoo_db: settings["odoo.db"] || "",
    odoo_user: settings["odoo.user"] || "admin",
    auto_sync: settings["sync.auto"] === "1",
    has_password: (settings["odoo.password"] || "").length > 0,
    connected: settings["odoo.connected"] === "1"
  };
}
function publicSync(settings) {
  return {
    last_at: Number(settings["sync.last_at"] || 0),
    status: settings["sync.last_status"] || "belum",
    message: settings["sync.last_message"] || "",
    auto: settings["sync.auto"] === "1"
  };
}
function recordData(row) {
  try {
    const parsed = JSON.parse(row?.data || "{}");
    if (parsed && typeof parsed === "object" && !Array.isArray(parsed)) return parsed;
  } catch {
  }
  return {};
}
function recordFromRow(row) {
  const data = recordData(row);
  return {
    id: row.id,
    collection: row.collection,
    odoo_id: row.odoo_id || null,
    data,
    updated_at: Number(row.updated_at || 0),
    dirty: Number(row.dirty) === 1,
    version: Number(row.version || 1),
    conflict_state: String(row.conflict_state || "none"),
    conflict_id: row.conflict_id || null
  };
}
async function writeRecord(env, { id, collection, data, expectedVersion = null, mutationId = null }) {
  const serialized = JSON.stringify(data);
  const now = Date.now();
  let recordId = String(id || "").trim();
  const existing = recordId ? await env.DB.prepare("SELECT * FROM records WHERE id = ?").bind(recordId).first() : null;
  if (existing && existing.collection !== collection) {
    const error = new Error("Koleksi catatan tidak cocok.");
    error.code = "collection_mismatch";
    throw error;
  }
  const currentVersion = Number(existing?.version || 1);
  if (existing && expectedVersion !== null && expectedVersion !== void 0 && Number(expectedVersion) !== currentVersion) {
    const error = new Error("Versi catatan berubah; muat ulang sebelum menyimpan.");
    error.code = "conflict";
    error.current = existing;
    throw error;
  }
  const nextVersion = existing ? currentVersion + 1 : 1;
  if (existing) {
    await env.DB.prepare(
      "UPDATE records SET data = ?, updated_at = ?, dirty = 1, deleted = 0, version = ?, base_version = ?, conflict_state = ?, conflict_id = NULL WHERE id = ?"
    ).bind(serialized, now, nextVersion, currentVersion, "none", recordId).run();
    await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'upsert' AND status = 'pending'").bind(recordId).run();
  } else {
    if (!recordId) recordId = crypto.randomUUID();
    await env.DB.prepare(
      "INSERT INTO records (id, collection, odoo_id, data, created_at, updated_at, dirty, deleted, version, base_version, conflict_state) VALUES (?, ?, NULL, ?, ?, ?, 1, 0, ?, ?, ?)"
    ).bind(recordId, collection, serialized, now, now, 1, null, "none").run();
  }
  await env.DB.prepare(
    "INSERT INTO outbox (record_id, collection, op, odoo_id, status, created_at, mutation_id, base_version) VALUES (?, ?, 'upsert', ?, 'pending', ?, ?, ?)"
  ).bind(recordId, collection, existing?.odoo_id || null, now, mutationId || null, expectedVersion !== null && expectedVersion !== void 0 ? Number(expectedVersion) : currentVersion).run();
  return env.DB.prepare("SELECT * FROM records WHERE id = ?").bind(recordId).first();
}
async function removeRecord(env, record) {
  if (!record) return;
  await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'upsert'").bind(record.id).run();
  if (record.odoo_id) {
    await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'delete'").bind(record.id).run();
    await env.DB.prepare("UPDATE records SET deleted = 1, dirty = 1, updated_at = ? WHERE id = ?").bind(Date.now(), record.id).run();
    await env.DB.prepare(
      "INSERT INTO outbox (record_id, collection, op, odoo_id, status, created_at) VALUES (?, ?, 'delete', ?, 'pending', ?)"
    ).bind(record.id, record.collection, record.odoo_id, Date.now()).run();
  } else {
    await env.DB.prepare("DELETE FROM records WHERE id = ?").bind(record.id).run();
  }
}
async function surveyQueueRecord(env, surveyId) {
  return env.DB.prepare(
    "SELECT * FROM records WHERE collection = 'validasi' AND deleted = 0 AND json_extract(data, '$.survey_id') = ? LIMIT 1"
  ).bind(surveyId).first();
}
function surveyQueueStatus(surveyStatus, existingStatus) {
  if (surveyStatus === "valid") return "selesai";
  if (surveyStatus === "ditolak") return "batal";
  if (surveyStatus !== "terkirim") return "";
  if (existingStatus === "selesai" || existingStatus === "batal") return "baru";
  return existingStatus || "baru";
}
async function syncSurveyQueue(env, surveyRow) {
  const surveyId = String(surveyRow?.id || "");
  if (!surveyId) return;
  const survey = recordData(surveyRow);
  const status = String(survey.status || "draf").trim() || "draf";
  const existing = await surveyQueueRecord(env, surveyId);
  const existingData = existing ? recordData(existing) : {};
  const queueStatus = surveyQueueStatus(status, String(existingData.status || ""));
  if (!queueStatus) {
    if (existing) await removeRecord(env, existing);
    return;
  }
  const umkm = String(survey.umkm || "").trim();
  const notes = String(survey.description || "").trim();
  const data = {
    name: String(survey.name || "").trim() || "Tanpa judul",
    description: [umkm ? `UMKM: ${umkm}` : "", notes].filter(Boolean).join(" \xB7 "),
    status: queueStatus,
    amount: Number(survey.amount || 0),
    place: String(survey.place || "").trim(),
    category: String(survey.category || "").trim(),
    survey_id: surveyId
  };
  const merged = existing ? { ...existingData, ...data } : data;
  if (existing && JSON.stringify(merged) === JSON.stringify(existingData)) return;
  await writeRecord(env, { id: existing?.id, collection: "validasi", data: merged });
}
async function syncSurveyDecision(env, queueRow) {
  const queue = recordData(queueRow);
  const surveyId = String(queue.survey_id || "").trim();
  if (!surveyId) return;
  const surveyRow = await env.DB.prepare("SELECT * FROM records WHERE id = ? AND deleted = 0").bind(surveyId).first();
  if (!surveyRow || surveyRow.collection !== "survey") return;
  const queueStatus = String(queue.status || "").trim();
  const next = queueStatus === "selesai" ? "valid" : queueStatus === "batal" ? "ditolak" : queueStatus === "baru" || queueStatus === "proses" ? "terkirim" : "";
  if (!next) return;
  const survey = recordData(surveyRow);
  if (String(survey.status || "") === next) return;
  await writeRecord(env, {
    id: surveyId,
    collection: "survey",
    data: { ...survey, status: next, updated: (/* @__PURE__ */ new Date()).toISOString() }
  });
}
async function handleLogin(request, env) {
  let body;
  try {
    body = await request.json();
  } catch {
    return problem2(400, "invalid_json", "Isi permintaan bukan JSON.");
  }
  const identifier = String(body?.identifier || "").trim();
  const password = String(body?.password || "");
  if (!identifier || !password) return problem2(400, "missing_credentials", "Isi nama pengguna dan kata sandi.");
  const settings = await loadSettings(env);
  const odoo = await odooLogin(env, settings, { login: identifier, password });
  if (!odoo.ok) {
    if (!odoo.offline) {
      return problem2(401, "unauthenticated", `Masuk ditolak (Odoo: ${odoo.message}).`);
    }
    const cachedLogin = settings["auth.login"] || "admin";
    const salt = settings["auth.salt"] || "";
    const expected = settings["auth.hash"] || "";
    const hash = salt ? await pbkdf2(password, salt) : "";
    if (identifier.toLowerCase() !== cachedLogin.toLowerCase() || !expected || !sameText(hash, expected)) {
      return problem2(401, "unauthenticated", `Masuk ditolak (Odoo: ${odoo.message}).`);
    }
  }
  const login = identifier;
  const cachedRole = settings["auth.role"] || "";
  const role = odoo.ok ? odoo.role || "semut" : cachedRole || "semut";
  const name = odoo.ok ? odoo.name || identifier : identifier;
  const token = randomToken2();
  const now = Date.now();
  await env.DB.prepare(
    "INSERT INTO sessions (token, login, name, role, expires_at, created_at) VALUES (?, ?, ?, ?, ?, ?)"
  ).bind(token, login, name, role, now + SESSION_TTL_MS, now).run();
  if (odoo.ok) {
    await env.DB.prepare("DELETE FROM sessions WHERE expires_at < ?").bind(now).run();
  }
  return jsonBody({
    token,
    user: { login, name, role },
    odoo: { connected: odoo.ok, message: odoo.ok ? "Tersambung ke Odoo." : odoo.message }
  });
}
async function handleState(request, env, ctx) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  const settings = await loadSettings(env);
  const counts = {};
  const rows = await env.DB.prepare(
    "SELECT collection, COUNT(*) AS total FROM records WHERE deleted = 0 GROUP BY collection"
  ).all();
  for (const row of rows.results || []) counts[row.collection] = Number(row.total || 0);
  const pending = await env.DB.prepare("SELECT COUNT(*) AS total FROM outbox WHERE status = 'pending'").first();
  return jsonBody({
    user: { login: session.login, name: session.name, role: session.role },
    menus: menusForRole(session.role),
    counts,
    pending: Number(pending?.total || 0),
    settings: publicSettings(settings),
    sync: publicSync(settings)
  });
}
async function handleRecords(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  if (request.method === "GET") {
    const collection = String(url.searchParams.get("collection") || "").trim();
    if (!collection) return problem2(400, "missing_collection", "Parameter collection wajib diisi.");
    if (!COLLECTIONS.has(collection)) return problem2(400, "unknown_collection", "Koleksi tidak dikenal.");
    if (!canUseCollection(session.role, collection)) {
      return problem2(403, "forbidden", "Peran Anda tidak boleh membuka koleksi ini.");
    }
    const rows = await env.DB.prepare(
      "SELECT * FROM records WHERE deleted = 0 AND collection = ? ORDER BY updated_at DESC LIMIT 300"
    ).bind(collection).all();
    return jsonBody({ items: (rows.results || []).map(recordFromRow) });
  }
  if (request.method === "POST") {
    let body;
    try {
      body = await request.json();
    } catch {
      return problem2(400, "invalid_json", "Isi permintaan bukan JSON.");
    }
    const collection = String(body?.collection || "").trim();
    if (!COLLECTIONS.has(collection)) return problem2(400, "unknown_collection", "Koleksi tidak dikenal.");
    if (!canUseCollection(session.role, collection, "write")) {
      return problem2(403, "forbidden", "Peran Anda tidak boleh mengisi koleksi ini.");
    }
    const data = body?.data;
    if (!data || typeof data !== "object" || Array.isArray(data)) {
      return problem2(400, "invalid_data", "Data harus berupa objek.");
    }
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) {
      return problem2(413, "payload_too_large", "Data melebihi 48 KB.");
    }
    const id = String(body?.id || "").trim();
    const existing = id ? await env.DB.prepare("SELECT * FROM records WHERE id = ?").bind(id).first() : null;
    if (existing && existing.collection !== collection) {
      return problem2(409, "collection_mismatch", "Koleksi catatan tidak cocok.");
    }
    if (existing && !canUseCollection(session.role, existing.collection, "write")) {
      return problem2(403, "forbidden", "Peran Anda tidak boleh mengubah catatan ini.");
    }
    const expectedVersion = body?.expected_version ?? body?.base_version ?? body?.if_version ?? null;
    const mutationId = String(body?.mutation_id || request.headers.get("Idempotency-Key") || request.headers.get("idempotency-key") || "").trim() || null;
    let row;
    try {
      row = await writeRecord(env, { id, collection, data, expectedVersion, mutationId });
    } catch (error) {
      if (error?.code === "conflict") {
        return new Response(
          JSON.stringify({
            status: 409,
            code: "conflict",
            detail: String(error.message || "Versi catatan berubah."),
            record: recordFromRow(error.current)
          }),
          { status: 409, headers: { "content-type": "application/json; charset=utf-8", "cache-control": "no-store" } }
        );
      }
      throw error;
    }
    if (collection === "survey") await syncSurveyQueue(env, row);
    if (collection === "validasi") await syncSurveyDecision(env, row);
    return jsonBody({ record: recordFromRow(row) });
  }
  return problem2(405, "method_not_allowed", "Metode tidak didukung.");
}
async function readWebsiteRecord(env, id) {
  return env.DB.prepare("SELECT * FROM records WHERE id = ?").bind(id).first();
}
function colonyCodeFromDomain(domain) {
  const host = String(domain || "").replace(/^https?:\/\//i, "").split("/")[0].split(":")[0].trim().toLowerCase();
  const first = host.split(".")[0];
  return first && first.length >= 3 ? first : "";
}
function websiteColonyCode(data) {
  return String(data?.colony_code || colonyCodeFromDomain(data?.domain || data?.public_url) || "").toLowerCase();
}
async function sessionOwnsWebsite(env, settings, session, data) {
  if (session.role === "admin") return true;
  if (session.role !== "ratu") return false;
  const myColony = await colonyCodeForSession(env, settings, session);
  if (!myColony) return false;
  const code = websiteColonyCode(data);
  return !!code && code === myColony.toLowerCase();
}
async function websiteColonyForId(env, websiteId) {
  const id = String(websiteId || "").trim();
  if (!id) return null;
  const row = await env.DB.prepare(
    "SELECT * FROM records WHERE id = ? AND deleted = 0 AND collection = 'website'"
  ).bind(id).first();
  return row ? websiteColonyCode(recordData(row)) || null : null;
}
async function manageableWebsiteIds(env, settings, session) {
  if (session.role === "admin") return null;
  if (session.role !== "ratu") return [];
  let colony = null;
  try {
    colony = await colonyCodeForSession(env, settings, session);
  } catch {
    colony = null;
  }
  if (!colony) return [];
  const rows = await env.DB.prepare(
    "SELECT * FROM records WHERE deleted = 0 AND collection = 'website'"
  ).all();
  return (rows.results || []).filter((row) => websiteColonyCode(recordData(row)) === colony.toLowerCase()).map((row) => row.id);
}
async function canManageWebsite(env, settings, session, websiteId) {
  if (session.role === "admin") return true;
  if (session.role !== "ratu") return false;
  let colony = null;
  try {
    colony = await colonyCodeForSession(env, settings, session);
  } catch {
    colony = null;
  }
  if (!colony) return false;
  const code = await websiteColonyForId(env, websiteId);
  return !!code && code === colony.toLowerCase();
}
function filterByWebsiteIds(items, allowed) {
  if (allowed === null) return items;
  const set = new Set(allowed);
  return items.filter((rec) => set.has(String(rec.data?.website_id || "")));
}
function corsJsonBody(data, status = 200, cache2 = "public, max-age=60") {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      "content-type": "application/json; charset=utf-8",
      "cache-control": cache2,
      "access-control-allow-origin": "*"
    }
  });
}
function corsPreflight() {
  return new Response(null, {
    status: 204,
    headers: {
      "access-control-allow-origin": "*",
      "access-control-allow-methods": "POST, OPTIONS",
      "access-control-allow-headers": "content-type",
      "access-control-max-age": "86400"
    }
  });
}
async function handlePublicWebsiteProjects(request, env, domain) {
  try {
    await ensureSchema(env);
  } catch {
  }
  const host = String(domain || "").replace(/^https?:\/\//i, "").split("/")[0].toLowerCase();
  const colony = colonyCodeFromDomain(host);
  let website = null;
  try {
    website = await env.DB.prepare(
      "SELECT * FROM records WHERE collection = 'website' AND deleted = 0 AND (lower(json_extract(data, '$.domain')) = ? OR lower(json_extract(data, '$.colony_code')) = ?) LIMIT 1"
    ).bind(host, colony).first();
  } catch {
    website = null;
  }
  let sql = "SELECT * FROM records WHERE collection = 'project_activity' AND deleted = 0 AND json_extract(data, '$.is_published') = 1 AND json_extract(data, '$.template_id') IS NOT NULL AND json_extract(data, '$.template_id') != ''";
  const binds = [];
  if (website) {
    sql += " AND json_extract(data, '$.website_id') = ?";
    binds.push(website.id);
  } else {
    sql += " AND lower(json_extract(data, '$.colony_code')) = ?";
    binds.push(colony);
  }
  sql += " ORDER BY updated_at DESC LIMIT 100";
  let rows = { results: [] };
  try {
    rows = binds.length ? await env.DB.prepare(sql).bind(...binds).all() : await env.DB.prepare(sql).all();
  } catch {
    rows = { results: [] };
  }
  const items = (rows.results || []).map((row) => {
    const data = recordData(row);
    const rab = Array.isArray(data.rab_json) ? data.rab_json : [];
    return {
      id: row.id,
      slug: data.slug || row.id,
      title: data.title || "",
      description: data.description || "",
      project_type: data.project_type || "",
      colony_code: data.colony_code || colony,
      template_id: data.template_id || null,
      odoo_project_id: data.odoo_project_id || null,
      budget_total: Number(data.budget_total || 0),
      funding_target: Number(data.funding_target || 0),
      funding_raised: Number(data.funding_raised || 0),
      rab,
      tasks: Array.isArray(data.tasks) ? data.tasks : [],
      missions: Array.isArray(data.missions) ? data.missions : Array.isArray(data.tasks) ? data.tasks : [],
      milestones: Array.isArray(data.milestones) ? data.milestones : [],
      cover_image_url: data.cover_image_url || "",
      published_at: data.published_at || null
    };
  });
  return corsJsonBody({ website: website ? recordFromRow(website) : null, items });
}
async function handlePublicWebsiteArticles(request, env, domain) {
  try {
    await ensureSchema(env);
  } catch {
  }
  const host = String(domain || "").replace(/^https?:\/\//i, "").split("/")[0].toLowerCase();
  const colony = colonyCodeFromDomain(host);
  let website = null;
  try {
    website = await env.DB.prepare(
      "SELECT * FROM records WHERE collection = 'website' AND deleted = 0 AND (lower(json_extract(data, '$.domain')) = ? OR lower(json_extract(data, '$.colony_code')) = ?) LIMIT 1"
    ).bind(host, colony).first();
  } catch {
    website = null;
  }
  let sql = "SELECT * FROM records WHERE collection = 'blog_post' AND deleted = 0 AND json_extract(data, '$.is_published') = 1";
  const binds = [];
  if (website) {
    sql += " AND json_extract(data, '$.website_id') = ?";
    binds.push(website.id);
  }
  sql += " ORDER BY updated_at DESC LIMIT 50";
  let rows = { results: [] };
  try {
    rows = binds.length ? await env.DB.prepare(sql).bind(...binds).all() : await env.DB.prepare(sql).all();
  } catch {
    rows = { results: [] };
  }
  const items = (rows.results || []).map((row) => {
    const data = recordData(row);
    return {
      id: row.id,
      title: data.title || data.name || "",
      summary: data.subtitle || data.summary || "",
      body: data.content || data.body_html || "",
      published_at: row.updated_at
    };
  });
  return corsJsonBody({ website: website ? recordFromRow(website) : null, items });
}
async function handlePublicWebsiteGallery(request, env, domain) {
  try {
    await ensureSchema(env);
  } catch {
  }
  const host = String(domain || "").replace(/^https?:\/\//i, "").split("/")[0].toLowerCase();
  const colony = colonyCodeFromDomain(host);
  let website = null;
  try {
    website = await env.DB.prepare(
      "SELECT * FROM records WHERE collection = 'website' AND deleted = 0 AND (lower(json_extract(data, '$.domain')) = ? OR lower(json_extract(data, '$.colony_code')) = ?) LIMIT 1"
    ).bind(host, colony).first();
  } catch {
    website = null;
  }
  let sql = "SELECT * FROM records WHERE collection = 'web_gallery' AND deleted = 0";
  const binds = [];
  if (website) {
    sql += " AND json_extract(data, '$.website_id') = ?";
    binds.push(website.id);
  }
  sql += " ORDER BY updated_at DESC LIMIT 50";
  let rows = { results: [] };
  try {
    rows = binds.length ? await env.DB.prepare(sql).bind(...binds).all() : await env.DB.prepare(sql).all();
  } catch {
    rows = { results: [] };
  }
  const items = (rows.results || []).map((row) => {
    const data = recordData(row);
    return {
      id: row.id,
      title: data.title || data.name || "",
      description: data.description || "",
      image_url: data.image_url || data.url || "",
      published_at: row.updated_at
    };
  });
  return corsJsonBody({ website: website ? recordFromRow(website) : null, items });
}
async function handlePublicWebsiteMap(request, env, domain) {
  try {
    await ensureSchema(env);
  } catch {
  }
  const host = String(domain || "").replace(/^https?:\/\//i, "").split("/")[0].toLowerCase();
  const colony = colonyCodeFromDomain(host);
  let website = null;
  try {
    website = await env.DB.prepare(
      "SELECT * FROM records WHERE collection = 'website' AND deleted = 0 AND (lower(json_extract(data, '$.domain')) = ? OR lower(json_extract(data, '$.colony_code')) = ?) LIMIT 1"
    ).bind(host, colony).first();
  } catch {
    website = null;
  }
  let rows = { results: [] };
  try {
    rows = await env.DB.prepare(
      "SELECT * FROM records WHERE collection = 'peta' AND deleted = 0 ORDER BY updated_at DESC LIMIT 200"
    ).all();
  } catch {
    rows = { results: [] };
  }
  const points = (rows.results || []).map((row) => {
    const data = recordData(row);
    return {
      id: row.id,
      name: String(data.name || "Titik peta"),
      description: String(data.description || ""),
      lat: Number(data.lat),
      lng: Number(data.lng),
      place: String(data.place || ""),
      colony_code: String(data.colony_code || "").toLowerCase(),
      updated_at: row.updated_at
    };
  }).filter((point) => Number.isFinite(point.lat) && Number.isFinite(point.lng)).filter((point) => !point.colony_code || !colony || point.colony_code === colony);
  let programs = 0;
  try {
    const sql = "SELECT COUNT(*) AS total FROM records WHERE collection = 'project_activity' AND deleted = 0 AND json_extract(data, '$.is_published') = 1 AND json_extract(data, '$.template_id') IS NOT NULL AND json_extract(data, '$.template_id') != '' " + (website ? "AND json_extract(data, '$.website_id') = ?" : "AND lower(json_extract(data, '$.colony_code')) = ?");
    const result = await env.DB.prepare(sql).bind(website ? website.id : colony).first();
    programs = Number(result?.total || 0);
  } catch {
    programs = 0;
  }
  return corsJsonBody({
    website: website ? recordFromRow(website) : null,
    colony: colony || "",
    points,
    stats: { points: points.length, programs },
    generated_at: (/* @__PURE__ */ new Date()).toISOString()
  });
}
async function handlePublicDonation(request, env, domain) {
  try {
    await ensureSchema(env);
  } catch {
  }
  const host = String(domain || "").replace(/^https?:\/\//i, "").split("/")[0].toLowerCase();
  const colony = colonyCodeFromDomain(host);
  if (!colony) return corsJsonBody({ detail: "Domain situs tidak dikenal." }, 400, "no-store");
  const length = Number(request.headers.get("content-length") || 0);
  if (length > 8e6) return corsJsonBody({ detail: "Berkas terlalu besar." }, 413, "no-store");
  let body;
  try {
    body = await request.json();
  } catch {
    return corsJsonBody({ detail: "Body JSON tidak sah." }, 400, "no-store");
  }
  const rawProjectId = String(body?.project_id || "").trim();
  const amount = Number(body?.amount);
  const donorName = String(body?.donor_name || "").trim();
  if (!rawProjectId) {
    return corsJsonBody({ detail: "Proyek donasi wajib dipilih." }, 422, "no-store");
  }
  if (!Number.isFinite(amount) || amount <= 0 || amount > 1e12) {
    return corsJsonBody({ detail: "Nominal donasi tidak sah." }, 422, "no-store");
  }
  if (!donorName) {
    return corsJsonBody({ detail: "Nama donatur wajib diisi." }, 422, "no-store");
  }
  let project = null;
  try {
    project = await env.DB.prepare(
      "SELECT * FROM records WHERE collection = 'project_activity' AND deleted = 0 AND (id = ? OR json_extract(data, '$.odoo_project_id') = ?) AND json_extract(data, '$.is_published') = 1 LIMIT 1"
    ).bind(rawProjectId, rawProjectId).first();
  } catch {
    project = null;
  }
  if (!project) {
    return corsJsonBody({ detail: "Proyek ini tidak sedang membuka donasi." }, 404, "no-store");
  }
  const projectData = recordData(project);
  const odooProjectId = Number(projectData.odoo_project_id || 0);
  if (!Number.isInteger(odooProjectId) || odooProjectId <= 0) {
    return corsJsonBody({ detail: "Proyek ini belum terhubung ke Odoo." }, 409, "no-store");
  }
  const projectColony = String(projectData.colony_code || "").toLowerCase();
  if (projectColony && projectColony !== colony) {
    return corsJsonBody({ detail: "Proyek bukan milik situs ini." }, 403, "no-store");
  }
  const settings = await loadSettings(env);
  const origin = normalizeOrigin(settings["odoo.url"]);
  if (!origin) return corsJsonBody({ detail: "Odoo belum terhubung." }, 503, "no-store");
  const payload = {
    colony,
    project_id: odooProjectId,
    amount,
    donor_name: donorName,
    donor_email: String(body?.donor_email || "").trim(),
    donor_phone: String(body?.donor_phone || "").trim(),
    is_anonymous: Boolean(body?.is_anonymous),
    message: String(body?.message || "").trim(),
    transfer_ref: String(body?.transfer_ref || "").trim(),
    proof: String(body?.proof || ""),
    proof_name: String(body?.proof_name || "bukti-transfer").trim(),
    proof_type: String(body?.proof_type || "").trim(),
    external_ref: String(body?.external_ref || `web-${Date.now()}-${Math.random().toString(36).slice(2)}`)
  };
  try {
    const idempotencyKey = request.headers.get("Idempotency-Key") || request.headers.get("idempotency-key") || `web-${Date.now()}-${Math.random().toString(36).slice(2)}`;
    const response = await fetchWithTimeout(`${origin}/v1/public/donations`, {
      method: "POST",
      headers: { "content-type": "application/json", accept: "application/json", "Idempotency-Key": idempotencyKey },
      body: JSON.stringify(payload)
    }, 3e4);
    let result = {};
    try {
      result = await response.json();
    } catch {
      result = {};
    }
    if (!response.ok) {
      return corsJsonBody(
        { detail: result.detail || result.title || "Donasi belum dapat dicatat." },
        response.status >= 400 ? response.status : 422,
        "no-store"
      );
    }
    return corsJsonBody({ ok: true, donation: result.donation || result }, 201, "no-store");
  } catch (error) {
    return corsJsonBody({ detail: `Odoo tidak dapat dihubungi: ${error.message}` }, 502, "no-store");
  }
}
async function handleWebsites(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  const settings = await loadSettings(env);
  if (request.method === "GET") {
    if (settings["odoo.url"]) {
      try {
        const loginRes = await odooLogin(env, settings);
        if (loginRes.ok) {
          const sites = await odooCall(env, settings, "website", "search_read", [[[]], ["id", "name", "domain"]], { limit: 20 });
          for (const site of sites || []) {
            if (!site.domain) continue;
            const colony = colonyCodeFromDomain(site.domain);
            await upsertOdooRecord(env, "website", site.id, {
              name: site.name,
              domain: site.domain,
              colony_code: colony,
              public_url: `https://${site.domain}`,
              updated_at: (/* @__PURE__ */ new Date()).toISOString()
            }, (/* @__PURE__ */ new Date()).toISOString(), "website.lazy");
          }
        }
      } catch {
      }
    }
    const rows = await env.DB.prepare(
      "SELECT * FROM records WHERE deleted = 0 AND collection = 'website' ORDER BY updated_at DESC LIMIT 300"
    ).all();
    let items = (rows.results || []).map(recordFromRow);
    if (session.role === "ratu") {
      let myColony = null;
      try {
        myColony = await colonyCodeForSession(env, settings, session);
      } catch {
        myColony = null;
      }
      items = myColony ? items.filter((rec) => websiteColonyCode(rec.data) === myColony.toLowerCase()) : [];
    } else if (session.role !== "admin") {
      items = [];
    }
    return jsonBody({ items });
  }
  if (request.method === "POST") {
    if (session.role !== "admin") return problem2(403, "forbidden", "Hanya admin yang boleh membuat website.");
    let body;
    try {
      body = await request.json();
    } catch {
      return problem2(400, "invalid_json", "Isi permintaan bukan JSON.");
    }
    const data = body?.data;
    if (!data || typeof data !== "object" || Array.isArray(data)) return problem2(400, "invalid_data", "Data harus berupa objek.");
    const name = String(data.name || "").trim();
    if (!name) return problem2(400, "missing_name", "Nama website wajib diisi.");
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem2(413, "payload_too_large", "Data melebihi 48 KB.");
    const row = await writeRecord(env, { id: body?.id, collection: "website", data });
    return jsonBody({ record: recordFromRow(row) });
  }
  return problem2(405, "method_not_allowed", "Metode tidak didukung.");
}
async function handleWebsiteItem(request, env, id) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  const record = await readWebsiteRecord(env, id);
  if (!record || record.collection !== "website") return problem2(404, "not_found", "Website tidak ditemukan.");
  if (request.method === "GET") {
    const settings = await loadSettings(env);
    if (!await sessionOwnsWebsite(env, settings, session, recordData(record))) {
      return problem2(403, "forbidden", "Website ini bukan milik koloni Anda.");
    }
    return jsonBody({ record: recordFromRow(record) });
  }
  if (request.method === "PUT") {
    const settings = await loadSettings(env);
    const current = recordData(record);
    if (!await sessionOwnsWebsite(env, settings, session, current)) {
      return problem2(403, "forbidden", "Hanya ratu pemilik koloni atau admin yang boleh mengubah website.");
    }
    let body;
    try {
      body = await request.json();
    } catch {
      return problem2(400, "invalid_json", "Isi permintaan bukan JSON.");
    }
    const data = body?.data;
    if (!data || typeof data !== "object" || Array.isArray(data)) return problem2(400, "invalid_data", "Data harus berupa objek.");
    if (session.role !== "admin") {
      const before = String(current.colony_code || "").trim().toLowerCase();
      const after = String(data.colony_code || current.colony_code || "").trim().toLowerCase();
      if (before && after !== before) return problem2(403, "forbidden", "Kode koloni website tidak boleh diubah ratu.");
    }
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem2(413, "payload_too_large", "Data melebihi 48 KB.");
    const row = await writeRecord(env, { id, collection: "website", data });
    return jsonBody({ record: recordFromRow(row) });
  }
  if (request.method === "DELETE") {
    const settings = await loadSettings(env);
    const current = recordData(record);
    if (!await sessionOwnsWebsite(env, settings, session, current)) {
      return problem2(403, "forbidden", "Hanya ratu pemilik koloni atau admin yang boleh menghapus website.");
    }
    await removeRecord(env, record);
    return jsonBody({ ok: true });
  }
  return problem2(405, "method_not_allowed", "Metode tidak didukung.");
}
async function handleWebPages(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  if (request.method === "GET") {
    const websiteId = String(url.searchParams.get("website_id") || "").trim();
    let sql = "SELECT * FROM records WHERE deleted = 0 AND collection = 'web_page'";
    const binds = [];
    if (websiteId) {
      sql += " AND json_extract(data, '$.website_id') = ?";
      binds.push(websiteId);
    }
    sql += " ORDER BY updated_at DESC LIMIT 300";
    const stmt = binds.length ? env.DB.prepare(sql).bind(...binds) : env.DB.prepare(sql);
    const rows = await stmt.all();
    const settings = await loadSettings(env);
    let items = (rows.results || []).map(recordFromRow);
    items = filterByWebsiteIds(items, await manageableWebsiteIds(env, settings, session));
    return jsonBody({ items });
  }
  if (request.method === "POST") {
    if (session.role !== "ratu" && session.role !== "admin") return problem2(403, "forbidden", "Hanya ratu/admin yang boleh membuat halaman.");
    let body;
    try {
      body = await request.json();
    } catch {
      return problem2(400, "invalid_json", "Isi permintaan bukan JSON.");
    }
    const data = body?.data;
    if (!data || typeof data !== "object" || Array.isArray(data)) return problem2(400, "invalid_data", "Data harus berupa objek.");
    const title = String(data.title || "").trim();
    if (!title) return problem2(400, "missing_title", "Judul halaman wajib diisi.");
    const settings = await loadSettings(env);
    if (!await canManageWebsite(env, settings, session, data.website_id)) {
      return problem2(403, "forbidden", "Halaman ini bukan milik website koloni Anda.");
    }
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem2(413, "payload_too_large", "Data melebihi 48 KB.");
    const row = await writeRecord(env, { id: body?.id, collection: "web_page", data });
    return jsonBody({ record: recordFromRow(row) });
  }
  return problem2(405, "method_not_allowed", "Metode tidak didukung.");
}
async function handleWebPageItem(request, env, id, action) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  const record = await env.DB.prepare("SELECT * FROM records WHERE id = ?").bind(id).first();
  if (!record || record.collection !== "web_page") return problem2(404, "not_found", "Halaman tidak ditemukan.");
  const settings = await loadSettings(env);
  if (!await canManageWebsite(env, settings, session, recordData(record).website_id)) {
    return problem2(403, "forbidden", "Konten ini bukan milik website koloni Anda.");
  }
  if (action === "publish" || action === "unpublish") {
    if (session.role !== "ratu" && session.role !== "admin") return problem2(403, "forbidden", "Hanya ratu/admin.");
    const data = recordData(record);
    data.is_published = action === "publish";
    if (action === "publish" && !data.published_at) data.published_at = (/* @__PURE__ */ new Date()).toISOString();
    const row = await writeRecord(env, { id, collection: "web_page", data });
    return jsonBody({ record: recordFromRow(row) });
  }
  if (request.method === "GET") return jsonBody({ record: recordFromRow(record) });
  if (request.method === "PUT") {
    if (session.role !== "ratu" && session.role !== "admin") return problem2(403, "forbidden", "Hanya ratu/admin.");
    let body;
    try {
      body = await request.json();
    } catch {
      return problem2(400, "invalid_json", "Isi permintaan bukan JSON.");
    }
    const data = body?.data;
    if (!data || typeof data !== "object" || Array.isArray(data)) return problem2(400, "invalid_data", "Data harus berupa objek.");
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem2(413, "payload_too_large", "Data melebihi 48 KB.");
    const row = await writeRecord(env, { id, collection: "web_page", data });
    return jsonBody({ record: recordFromRow(row) });
  }
  if (request.method === "DELETE") {
    if (session.role !== "ratu" && session.role !== "admin") return problem2(403, "forbidden", "Hanya ratu/admin.");
    await removeRecord(env, record);
    return jsonBody({ ok: true });
  }
  return problem2(405, "method_not_allowed", "Metode tidak didukung.");
}
async function handleBlogPosts(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  if (request.method === "GET") {
    const websiteId = String(url.searchParams.get("website_id") || "").trim();
    let sql = "SELECT * FROM records WHERE deleted = 0 AND collection = 'blog_post'";
    const binds = [];
    if (websiteId) {
      sql += " AND json_extract(data, '$.website_id') = ?";
      binds.push(websiteId);
    }
    sql += " ORDER BY updated_at DESC LIMIT 300";
    const stmt = binds.length ? env.DB.prepare(sql).bind(...binds) : env.DB.prepare(sql);
    const rows = await stmt.all();
    const settings = await loadSettings(env);
    let items = (rows.results || []).map(recordFromRow);
    items = filterByWebsiteIds(items, await manageableWebsiteIds(env, settings, session));
    return jsonBody({ items });
  }
  if (request.method === "POST") {
    if (session.role !== "ratu" && session.role !== "admin") return problem2(403, "forbidden", "Hanya ratu/admin yang boleh membuat artikel.");
    let body;
    try {
      body = await request.json();
    } catch {
      return problem2(400, "invalid_json", "Isi permintaan bukan JSON.");
    }
    const data = body?.data;
    if (!data || typeof data !== "object" || Array.isArray(data)) return problem2(400, "invalid_data", "Data harus berupa objek.");
    const title = String(data.title || "").trim();
    if (!title) return problem2(400, "missing_title", "Judul artikel wajib diisi.");
    const settings = await loadSettings(env);
    if (!await canManageWebsite(env, settings, session, data.website_id)) {
      return problem2(403, "forbidden", "Artikel ini bukan milik website koloni Anda.");
    }
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem2(413, "payload_too_large", "Data melebihi 48 KB.");
    const row = await writeRecord(env, { id: body?.id, collection: "blog_post", data });
    return jsonBody({ record: recordFromRow(row) });
  }
  return problem2(405, "method_not_allowed", "Metode tidak didukung.");
}
async function handleBlogPostItem(request, env, id, action) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  const record = await env.DB.prepare("SELECT * FROM records WHERE id = ?").bind(id).first();
  if (!record || record.collection !== "blog_post") return problem2(404, "not_found", "Artikel tidak ditemukan.");
  const settings = await loadSettings(env);
  if (!await canManageWebsite(env, settings, session, recordData(record).website_id)) {
    return problem2(403, "forbidden", "Konten ini bukan milik website koloni Anda.");
  }
  if (action === "publish" || action === "unpublish") {
    if (session.role !== "ratu" && session.role !== "admin") return problem2(403, "forbidden", "Hanya ratu/admin.");
    const data = recordData(record);
    data.is_published = action === "publish";
    if (action === "publish" && !data.published_at) data.published_at = (/* @__PURE__ */ new Date()).toISOString();
    const row = await writeRecord(env, { id, collection: "blog_post", data });
    return jsonBody({ record: recordFromRow(row) });
  }
  if (request.method === "GET") return jsonBody({ record: recordFromRow(record) });
  if (request.method === "PUT") {
    if (session.role !== "ratu" && session.role !== "admin") return problem2(403, "forbidden", "Hanya ratu/admin.");
    let body;
    try {
      body = await request.json();
    } catch {
      return problem2(400, "invalid_json", "Isi permintaan bukan JSON.");
    }
    const data = body?.data;
    if (!data || typeof data !== "object" || Array.isArray(data)) return problem2(400, "invalid_data", "Data harus berupa objek.");
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem2(413, "payload_too_large", "Data melebihi 48 KB.");
    const row = await writeRecord(env, { id, collection: "blog_post", data });
    return jsonBody({ record: recordFromRow(row) });
  }
  if (request.method === "DELETE") {
    if (session.role !== "ratu" && session.role !== "admin") return problem2(403, "forbidden", "Hanya ratu/admin.");
    await removeRecord(env, record);
    return jsonBody({ ok: true });
  }
  return problem2(405, "method_not_allowed", "Metode tidak didukung.");
}
async function handleWebGalleries(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  if (request.method === "GET") {
    const websiteId = String(url.searchParams.get("website_id") || "").trim();
    let sql = "SELECT * FROM records WHERE deleted = 0 AND collection = 'web_gallery'";
    const binds = [];
    if (websiteId) {
      sql += " AND json_extract(data, '$.website_id') = ?";
      binds.push(websiteId);
    }
    sql += " ORDER BY updated_at DESC LIMIT 300";
    const stmt = binds.length ? env.DB.prepare(sql).bind(...binds) : env.DB.prepare(sql);
    const rows = await stmt.all();
    const settings = await loadSettings(env);
    let items = (rows.results || []).map(recordFromRow);
    items = filterByWebsiteIds(items, await manageableWebsiteIds(env, settings, session));
    return jsonBody({ items });
  }
  if (request.method === "POST") {
    if (session.role !== "ratu" && session.role !== "admin") return problem2(403, "forbidden", "Hanya ratu/admin yang boleh membuat galeri.");
    let body;
    try {
      body = await request.json();
    } catch {
      return problem2(400, "invalid_json", "Isi permintaan bukan JSON.");
    }
    const data = body?.data;
    if (!data || typeof data !== "object" || Array.isArray(data)) return problem2(400, "invalid_data", "Data harus berupa objek.");
    const title = String(data.title || "").trim();
    if (!title) return problem2(400, "missing_title", "Judul galeri wajib diisi.");
    const settings = await loadSettings(env);
    if (!await canManageWebsite(env, settings, session, data.website_id)) {
      return problem2(403, "forbidden", "Galeri ini bukan milik website koloni Anda.");
    }
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem2(413, "payload_too_large", "Data melebihi 48 KB.");
    const row = await writeRecord(env, { id: body?.id, collection: "web_gallery", data });
    return jsonBody({ record: recordFromRow(row) });
  }
  return problem2(405, "method_not_allowed", "Metode tidak didukung.");
}
async function handleWebGalleryItem(request, env, id, action) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  const record = await env.DB.prepare("SELECT * FROM records WHERE id = ?").bind(id).first();
  if (!record || record.collection !== "web_gallery") return problem2(404, "not_found", "Galeri tidak ditemukan.");
  const settings = await loadSettings(env);
  if (!await canManageWebsite(env, settings, session, recordData(record).website_id)) {
    return problem2(403, "forbidden", "Konten ini bukan milik website koloni Anda.");
  }
  if (action === "publish" || action === "unpublish") {
    if (session.role !== "ratu" && session.role !== "admin") return problem2(403, "forbidden", "Hanya ratu/admin.");
    const data = recordData(record);
    data.is_published = action === "publish";
    if (action === "publish" && !data.published_at) data.published_at = (/* @__PURE__ */ new Date()).toISOString();
    const row = await writeRecord(env, { id, collection: "web_gallery", data });
    return jsonBody({ record: recordFromRow(row) });
  }
  if (request.method === "GET") return jsonBody({ record: recordFromRow(record) });
  if (request.method === "PUT") {
    if (session.role !== "ratu" && session.role !== "admin") return problem2(403, "forbidden", "Hanya ratu/admin.");
    let body;
    try {
      body = await request.json();
    } catch {
      return problem2(400, "invalid_json", "Isi permintaan bukan JSON.");
    }
    const data = body?.data;
    if (!data || typeof data !== "object" || Array.isArray(data)) return problem2(400, "invalid_data", "Data harus berupa objek.");
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem2(413, "payload_too_large", "Data melebihi 48 KB.");
    const row = await writeRecord(env, { id, collection: "web_gallery", data });
    return jsonBody({ record: recordFromRow(row) });
  }
  if (request.method === "DELETE") {
    if (session.role !== "ratu" && session.role !== "admin") return problem2(403, "forbidden", "Hanya ratu/admin.");
    await removeRecord(env, record);
    return jsonBody({ ok: true });
  }
  return problem2(405, "method_not_allowed", "Metode tidak didukung.");
}
async function handleProjectActivities(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  if (request.method === "GET") {
    const websiteId = String(url.searchParams.get("website_id") || "").trim();
    const colonyCode = String(url.searchParams.get("colony_code") || "").trim();
    let sql = "SELECT * FROM records WHERE deleted = 0 AND collection = 'project_activity'";
    const binds = [];
    if (websiteId) {
      sql += " AND json_extract(data, '$.website_id') = ?";
      binds.push(websiteId);
    }
    if (colonyCode) {
      sql += " AND json_extract(data, '$.colony_code') = ?";
      binds.push(colonyCode);
    }
    sql += " ORDER BY updated_at DESC LIMIT 300";
    const stmt = binds.length ? env.DB.prepare(sql).bind(...binds) : env.DB.prepare(sql);
    const rows = await stmt.all();
    const settings = await loadSettings(env);
    let items = (rows.results || []).map(recordFromRow);
    items = filterByWebsiteIds(items, await manageableWebsiteIds(env, settings, session));
    return jsonBody({ items });
  }
  if (request.method === "POST") {
    if (session.role !== "ratu" && session.role !== "admin") return problem2(403, "forbidden", "Hanya ratu/admin yang boleh mengelola proyek.");
    let body;
    try {
      body = await request.json();
    } catch {
      return problem2(400, "invalid_json", "Isi permintaan bukan JSON.");
    }
    const data = body?.data;
    if (!data || typeof data !== "object" || Array.isArray(data)) return problem2(400, "invalid_data", "Data harus berupa objek.");
    const settings = await loadSettings(env);
    if (session.role === "ratu") {
      const myColony = await colonyCodeForSession(env, settings, session);
      const dataColony = String(data.colony_code || "").trim().toUpperCase();
      if (dataColony && myColony && dataColony !== myColony) return problem2(403, "forbidden", "Proyek bukan dari koloni Anda.");
    }
    if (data.website_id && !await canManageWebsite(env, settings, session, data.website_id)) {
      return problem2(403, "forbidden", "Proyek ini bukan milik website koloni Anda.");
    }
    const title = String(data.title || "").trim();
    if (!title) return problem2(400, "missing_title", "Judul proyek wajib diisi.");
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem2(413, "payload_too_large", "Data melebihi 48 KB.");
    const row = await writeRecord(env, { id: body?.id, collection: "project_activity", data });
    return jsonBody({ record: recordFromRow(row) });
  }
  return problem2(405, "method_not_allowed", "Metode tidak didukung.");
}
async function handleProjectActivityItem(request, env, id, action) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  const record = await env.DB.prepare("SELECT * FROM records WHERE id = ?").bind(id).first();
  if (!record || record.collection !== "project_activity") return problem2(404, "not_found", "Proyek tidak ditemukan.");
  const settings = await loadSettings(env);
  if (!await canManageWebsite(env, settings, session, recordData(record).website_id)) {
    return problem2(403, "forbidden", "Konten ini bukan milik website koloni Anda.");
  }
  if (action === "publish" || action === "unpublish") {
    if (session.role !== "ratu" && session.role !== "admin") return problem2(403, "forbidden", "Hanya ratu/admin.");
    const data = recordData(record);
    data.is_published = action === "publish";
    if (action === "publish" && !data.published_at) data.published_at = (/* @__PURE__ */ new Date()).toISOString();
    const row = await writeRecord(env, { id, collection: "project_activity", data });
    return jsonBody({ record: recordFromRow(row) });
  }
  if (request.method === "GET") return jsonBody({ record: recordFromRow(record) });
  if (request.method === "PUT") {
    if (session.role !== "ratu" && session.role !== "admin") return problem2(403, "forbidden", "Hanya ratu/admin.");
    let body;
    try {
      body = await request.json();
    } catch {
      return problem2(400, "invalid_json", "Isi permintaan bukan JSON.");
    }
    const data = body?.data;
    if (!data || typeof data !== "object" || Array.isArray(data)) return problem2(400, "invalid_data", "Data harus berupa objek.");
    const settings2 = await loadSettings(env);
    if (session.role === "ratu") {
      const myColony = await colonyCodeForSession(env, settings2, session);
      const dataColony = String(data.colony_code || "").trim().toUpperCase();
      if (dataColony && myColony && dataColony !== myColony) return problem2(403, "forbidden", "Proyek bukan dari koloni Anda.");
    }
    if (data.website_id && !await canManageWebsite(env, settings2, session, data.website_id)) {
      return problem2(403, "forbidden", "Proyek ini bukan milik website koloni Anda.");
    }
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem2(413, "payload_too_large", "Data melebihi 48 KB.");
    const row = await writeRecord(env, { id, collection: "project_activity", data });
    return jsonBody({ record: recordFromRow(row) });
  }
  if (request.method === "DELETE") {
    if (session.role !== "ratu" && session.role !== "admin") return problem2(403, "forbidden", "Hanya ratu/admin.");
    await removeRecord(env, record);
    return jsonBody({ ok: true });
  }
  return problem2(405, "method_not_allowed", "Metode tidak didukung.");
}
async function colonyCodeForSession(env, settings, session) {
  try {
    const employees = await odooCall(env, settings, "hr.employee", "search_read", [[["user_id.login", "=", session.login]], ["department_id"]], { limit: 1 });
    if (Array.isArray(employees) && employees.length && employees[0].department_id) {
      const deptId = Array.isArray(employees[0].department_id) ? employees[0].department_id[0] : employees[0].department_id;
      const depts = await odooCall(env, settings, "hr.department", "read", [[deptId], ["sarang_code"]]);
      if (Array.isArray(depts) && depts.length) return (depts[0].sarang_code || "").toUpperCase();
    }
  } catch {
  }
  return null;
}
async function handleSarangProjectTemplateUpdate(request, env, templateId) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  if (session.role !== "ratu" && session.role !== "admin") return problem2(403, "forbidden", "Hanya ratu/admin.");
  const settings = await loadSettings(env);
  const loginRes = await odooLogin(env, settings);
  if (!loginRes.ok) return problem2(503, "odoo_unavailable", loginRes.message);
  let body = {};
  try {
    body = await request.json();
  } catch {
    body = {};
  }
  let tpl;
  try {
    const rows = await odooCall(env, settings, "project.project", "read", [[Number(templateId)], ["id", "name", "is_template"]]);
    tpl = Array.isArray(rows) && rows.length ? rows[0] : null;
  } catch (e) {
    return problem2(500, "odoo_error", String(e));
  }
  if (!tpl || !tpl.is_template) return problem2(404, "not_found", "Template project tidak ditemukan.");
  const vals = {};
  if (body?.name) vals.name = String(body.name).trim();
  if (body?.description !== void 0) vals.description = body.description ? String(body.description).trim() : false;
  if (body?.date_start) vals.date_start = String(body.date_start);
  if (body?.date) vals.date = String(body.date);
  if (Object.keys(vals).length) {
    try {
      await odooCall(env, settings, "project.project", "write", [[Number(templateId)], vals]);
    } catch (e) {
      return problem2(500, "update_failed", String(e));
    }
  }
  if (Array.isArray(body?.tasks)) {
    for (const t of body.tasks) {
      const taskVals = {};
      if (t?.name) taskVals.name = String(t.name).trim();
      if (t?.allocated_hours !== void 0) taskVals.allocated_hours = Number(t.allocated_hours || 0);
      if (t?.date_deadline) taskVals.date_deadline = String(t.date_deadline);
      if (t?.id) {
        try {
          await odooCall(env, settings, "project.task", "write", [[Number(t.id)], taskVals]);
        } catch (e) {
          return problem2(500, "task_update_failed", String(e));
        }
      } else if (taskVals.name) {
        taskVals.project_id = Number(templateId);
        try {
          await odooCall(env, settings, "project.task", "create", [taskVals]);
        } catch (e) {
          return problem2(500, "task_create_failed", String(e));
        }
      }
    }
  }
  if (Array.isArray(body?.milestones)) {
    for (const m of body.milestones) {
      const msVals = {};
      if (m?.name) msVals.name = String(m.name).trim();
      if (m?.deadline) msVals.deadline = String(m.deadline);
      if (m?.sequence !== void 0) msVals.sequence = Number(m.sequence || 0);
      if (m?.id) {
        try {
          await odooCall(env, settings, "project.milestone", "write", [[Number(m.id)], msVals]);
        } catch (e) {
          return problem2(500, "milestone_update_failed", String(e));
        }
      } else if (msVals.name) {
        msVals.project_id = Number(templateId);
        try {
          await odooCall(env, settings, "project.milestone", "create", [msVals]);
        } catch (e) {
          return problem2(500, "milestone_create_failed", String(e));
        }
      }
    }
  }
  if (Array.isArray(body?.rab)) {
    for (const r of body.rab) {
      if (!r?.id) continue;
      const rabVals = {};
      if (r?.planned_amount !== void 0) rabVals.planned_amount = Number(r.planned_amount || 0);
      if (Object.keys(rabVals).length) {
        try {
          await odooCall(env, settings, "budget.lines", "write", [[Number(r.id)], rabVals]);
        } catch (e) {
          return problem2(500, "rab_update_failed", String(e));
        }
      }
    }
  }
  return jsonBody({ ok: true, id: Number(templateId) });
}
async function handleSarangMemberships(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  if (session.role !== "ratu" && session.role !== "admin" && session.role !== "semut") {
    return problem2(403, "forbidden", "Akses ditolak.");
  }
  const settings = await loadSettings(env);
  const loginRes = await odooLogin(env, settings);
  if (!loginRes.ok) return problem2(503, "odoo_unavailable", loginRes.message);
  const colonyParam = String(url.searchParams.get("colony_code") || "").trim().toUpperCase();
  const statusParam = String(url.searchParams.get("status") || "").trim();
  const myColony = await colonyCodeForSession(env, settings, session);
  if (session.role === "ratu" && !myColony) return problem2(403, "forbidden", "Koloni ratu tidak ditemukan.");
  let colonyCode = colonyParam;
  if ((session.role === "ratu" || session.role === "admin") && myColony) {
    if (session.role === "ratu" && !myColony) return problem2(403, "forbidden", "Koloni ratu tidak ditemukan.");
    colonyCode = myColony;
  } else if (session.role === "semut") {
    colonyCode = myColony || colonyParam;
  }
  const domain = [];
  if (colonyCode) {
    const depts = await odooCall(env, settings, "hr.department", "search", [[["sarang_code", "=", colonyCode.toLowerCase()]], { limit: 1 }]);
    if (Array.isArray(depts) && depts.length) domain.push(["department_id", "=", depts[0]]);
  }
  if (statusParam) domain.push(["status", "=", statusParam]);
  if (session.role === "semut") {
    const emps = await odooCall(env, settings, "hr.employee", "search", [[["user_id.login", "=", session.login]], { limit: 1 }]);
    if (Array.isArray(emps) && emps.length) domain.push(["employee_id", "=", emps[0]]);
  }
  let rows = [];
  try {
    rows = await odooCall(env, settings, "sarang.membership", "search_read", [domain, ["id", "employee_id", "user_id", "department_id", "kind", "status", "role_code", "approval_mode", "valid_until", "create_date", "decision_note"]], { limit: 200, order: "create_date desc" });
  } catch (e) {
    return problem2(500, "odoo_error", String(e));
  }
  return jsonBody({ items: Array.isArray(rows) ? rows : [] });
}
var MEMBERSHIP_ROLE_GROUPS = {
  member: ["Sarang Semut: Member", "Semut (member)"],
  kasir: ["Sarang Semut: Kasir"],
  surveyor: ["Sarang Semut: Surveyor"],
  kurir: ["Sarang Semut: Kurir"],
  steward: ["Sarang Semut: Ratu Koloni", "Steward (Ratu)"],
  admin: ["Sarang Semut: Admin", "Admin platform"]
};
async function odooRoleGroupId(env, settings, roleCode) {
  const names = MEMBERSHIP_ROLE_GROUPS[roleCode];
  if (!names) return null;
  for (const name of names) {
    const ids = await odooCall(env, settings, "res.groups", "search", [[["name", "=", name]], { limit: 1 }]);
    if (Array.isArray(ids) && ids.length) return ids[0];
  }
  return null;
}
async function applyOdooRoleGroup(env, settings, userId, roleCode) {
  const targetId = await odooRoleGroupId(env, settings, roleCode);
  if (!targetId) throw new Error(`Grup Odoo untuk peran "${roleCode}" tidak ditemukan.`);
  const users = await odooCall(env, settings, "res.users", "read", [[userId], ["group_ids"]]);
  const current = (Array.isArray(users) && users.length ? users[0].group_ids : []) || [];
  const roleGroups = await odooCall(env, settings, "res.groups", "search", [[
    "|",
    ["name", "like", "Sarang Semut:"],
    ["privilege_id.name", "=", "Sarang Semut"]
  ]]);
  const roleGroupIds = new Set(Array.isArray(roleGroups) ? roleGroups : []);
  const commands = current.filter((gid) => roleGroupIds.has(gid)).map((gid) => [3, gid]);
  commands.push([4, targetId]);
  await odooCall(env, settings, "res.users", "write", [[userId], { group_ids: commands }]);
}
async function handleSarangMembershipItem(request, env, id, action) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  if (session.role !== "ratu" && session.role !== "admin") {
    return problem2(403, "forbidden", "Hanya ratu/admin yang boleh memutuskan.");
  }
  const settings = await loadSettings(env);
  const loginRes = await odooLogin(env, settings);
  if (!loginRes.ok) return problem2(503, "odoo_unavailable", loginRes.message);
  let mems;
  try {
    mems = await odooCall(env, settings, "sarang.membership", "read", [[Number(id)], ["id", "department_id", "employee_id"]]);
  } catch (e) {
    return problem2(500, "odoo_error", String(e));
  }
  if (!Array.isArray(mems) || !mems.length) return problem2(404, "not_found", "Membership tidak ditemukan.");
  const mem = mems[0];
  const deptId = Array.isArray(mem.department_id) ? mem.department_id[0] : mem.department_id;
  const depts = await odooCall(env, settings, "hr.department", "read", [[deptId], ["sarang_code"]]);
  const memColony = Array.isArray(depts) && depts.length ? String(depts[0].sarang_code || "").toUpperCase() : "";
  const myColony = await colonyCodeForSession(env, settings, session);
  if (session.role === "ratu" && myColony && memColony && myColony !== memColony) {
    return problem2(403, "forbidden", "Membership bukan dari koloni Anda.");
  }
  let body = {};
  try {
    body = await request.json();
  } catch {
    body = {};
  }
  try {
    if (action === "approve") {
      const roleCode = String(body?.role_code || "member").trim();
      if (!Object.prototype.hasOwnProperty.call(MEMBERSHIP_ROLE_GROUPS, roleCode)) {
        return problem2(422, "invalid_role", `Peran "${roleCode}" tidak didukung.`);
      }
      const note = body?.note ? String(body.note) : null;
      const membershipRole = roleCode === "steward" || roleCode === "admin" ? roleCode : "member";
      await odooCall(env, settings, "sarang.membership", "write", [[[Number(id)], { role_code: membershipRole }]]);
      await odooCall(env, settings, "sarang.membership", "action_approve", [[Number(id)]], note ? { note } : {});
      const empId = Array.isArray(mem.employee_id) ? mem.employee_id[0] : mem.employee_id;
      if (empId) {
        const employees = await odooCall(env, settings, "hr.employee", "read", [[empId], ["user_id"]]);
        const userId = Array.isArray(employees) && employees.length && employees[0].user_id ? Array.isArray(employees[0].user_id) ? employees[0].user_id[0] : employees[0].user_id : null;
        if (userId) await applyOdooRoleGroup(env, settings, userId, roleCode);
      }
    } else if (action === "reject") {
      const note = body?.note ? String(body.note) : null;
      await odooCall(env, settings, "sarang.membership", "action_reject", [[Number(id)]], note ? { note } : {});
    } else if (action === "block") {
      const note = body?.note ? String(body.note) : null;
      await odooCall(env, settings, "sarang.membership", "action_block", [[Number(id)]], note ? { note } : {});
    } else {
      return problem2(405, "method_not_allowed", "Aksi tidak dikenal.");
    }
  } catch (e) {
    return problem2(500, "odoo_error", String(e));
  }
  const updated = await odooCall(env, settings, "sarang.membership", "read", [[Number(id)], ["id", "employee_id", "user_id", "department_id", "kind", "status", "role_code", "approval_mode", "valid_until", "decision_note"]]);
  return jsonBody({ record: Array.isArray(updated) ? updated[0] : updated });
}
async function handleSarangDonations(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  if (session.role !== "ratu" && session.role !== "admin") return problem2(403, "forbidden", "Hanya ratu/admin.");
  const settings = await loadSettings(env);
  const loginRes = await odooLogin(env, settings);
  if (!loginRes.ok) return problem2(503, "odoo_unavailable", loginRes.message);
  const myColony = await colonyCodeForSession(env, settings, session);
  if (session.role === "ratu" && !myColony) return problem2(403, "forbidden", "Koloni ratu tidak ditemukan.");
  if (request.method === "POST") {
    let body = {};
    try {
      body = await request.json();
    } catch {
      body = {};
    }
    try {
      const result2 = await sarangApiCall(env, settings, "/v1/donations", "POST", body);
      return jsonBody(result2);
    } catch (error) {
      return problem2(error.status || 502, "sarang_api_error", String(error.message || error), error.retryAfter ? { "retry-after": String(error.retryAfter) } : {});
    }
  }
  const stateParam = String(url.searchParams.get("state") || "").trim();
  const projectParam = String(url.searchParams.get("project_id") || "").trim();
  const query = [];
  if (stateParam) query.push(`state=${encodeURIComponent(stateParam)}`);
  if (projectParam) query.push(`project_id=${encodeURIComponent(projectParam)}`);
  const path = query.length ? `/v1/donations?${query.join("&")}` : "/v1/donations";
  let result;
  try {
    result = await sarangApiCall(env, settings, path, "GET");
  } catch (error) {
    return problem2(error.status || 502, "sarang_api_error", String(error.message || error), error.retryAfter ? { "retry-after": String(error.retryAfter) } : {});
  }
  const items = Array.isArray(result?.items) ? result.items : Array.isArray(result) ? result : [];
  const filtered = session.role === "ratu" && myColony ? items.filter((item) => String(item.colony || "").toUpperCase() === myColony) : items;
  return jsonBody({ items: filtered, next_cursor: result?.next_cursor || null });
}
async function handleSarangDonationItem(request, env, id, action) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  if (session.role !== "ratu" && session.role !== "admin") return problem2(403, "forbidden", "Hanya ratu/admin.");
  const settings = await loadSettings(env);
  const loginRes = await odooLogin(env, settings);
  if (!loginRes.ok) return problem2(503, "odoo_unavailable", loginRes.message);
  const myColony = await colonyCodeForSession(env, settings, session);
  if (session.role === "ratu" && !myColony) return problem2(403, "forbidden", "Koloni ratu tidak ditemukan.");
  if (session.role === "ratu") {
    let detail;
    try {
      detail = await sarangApiCall(env, settings, `/v1/donations/${encodeURIComponent(id)}`, "GET");
    } catch (error) {
      return problem2(error.status || 502, "sarang_api_error", String(error.message || error), error.retryAfter ? { "retry-after": String(error.retryAfter) } : {});
    }
    if (String(detail?.colony || "").toUpperCase() !== myColony) {
      return problem2(403, "forbidden", "Donasi bukan dari koloni Anda.");
    }
  }
  let body = null;
  if (request.method !== "GET" && request.method !== "DELETE") {
    try {
      body = await request.json();
    } catch {
      body = {};
    }
  }
  const method = action === "detail" ? "GET" : "POST";
  const path = action === "detail" ? `/v1/donations/${encodeURIComponent(id)}` : `/v1/donations/${encodeURIComponent(id)}/${action}`;
  try {
    const result = await sarangApiCall(env, settings, path, method, body);
    return jsonBody(result);
  } catch (error) {
    return problem2(error.status || 502, "sarang_api_error", String(error.message || error), error.retryAfter ? { "retry-after": String(error.retryAfter) } : {});
  }
}
async function handleSarangProjectTemplates(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  if (session.role !== "ratu" && session.role !== "admin") return problem2(403, "forbidden", "Hanya ratu/admin.");
  const settings = await loadSettings(env);
  const loginRes = await odooLogin(env, settings);
  if (!loginRes.ok) return problem2(503, "odoo_unavailable", loginRes.message);
  let templates = [];
  try {
    templates = await odooCall(env, settings, "project.project", "search_read", [[["is_template", "=", true]], ["id", "name", "description", "date_start", "date", "account_id"]], { limit: 100, order: "name" });
  } catch (e) {
    return problem2(500, "odoo_error", String(e));
  }
  const items = [];
  for (const tpl of templates || []) {
    const tasks = await odooCall(env, settings, "project.task", "search_read", [[["project_id", "=", tpl.id]], ["id", "name", "allocated_hours", "date_deadline", "milestone_id"]], { order: "sequence, id" });
    const milestones = await odooCall(env, settings, "project.milestone", "search_read", [[["project_id", "=", tpl.id]], ["id", "name", "deadline", "sequence"]], { order: "sequence, id" });
    let rabTotal = 0;
    let budgetName = null;
    let rabLines = [];
    const accountId = Array.isArray(tpl.account_id) ? tpl.account_id[0] : tpl.account_id;
    if (accountId) {
      const budgets = await odooCall(env, settings, "budget.budget", "search_read", [[["budget_line.analytic_account_id", "=", accountId]], ["name"]], { limit: 1 });
      if (Array.isArray(budgets) && budgets.length) {
        budgetName = budgets[0].name;
        const lines = await odooCall(env, settings, "budget.lines", "search_read", [[["budget_id", "=", budgets[0].id], ["analytic_account_id", "=", accountId]], ["general_budget_id", "planned_amount"]]);
        rabLines = (lines || []).map((line) => {
          const post = Array.isArray(line.general_budget_id) ? line.general_budget_id[1] : line.general_budget_id;
          return { name: post || "Lain-lain", planned_amount: Number(line.planned_amount || 0) };
        });
        rabTotal = rabLines.reduce((sum, line) => sum + line.planned_amount, 0);
      }
    }
    items.push({
      ...tpl,
      tasks: Array.isArray(tasks) ? tasks : [],
      milestones: Array.isArray(milestones) ? milestones : [],
      task_count: Array.isArray(tasks) ? tasks.length : 0,
      milestone_count: Array.isArray(milestones) ? milestones.length : 0,
      budget_name: budgetName,
      rab_total: rabTotal,
      rab_lines: rabLines
    });
  }
  return jsonBody({ items });
}
async function handleSarangProjectTemplateCreate(request, env, templateId) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  if (session.role !== "ratu" && session.role !== "admin") return problem2(403, "forbidden", "Hanya ratu/admin.");
  const settings = await loadSettings(env);
  const loginRes = await odooLogin(env, settings);
  if (!loginRes.ok) return problem2(503, "odoo_unavailable", loginRes.message);
  let body = {};
  try {
    body = await request.json();
  } catch {
    body = {};
  }
  const name = String(body?.name || "").trim();
  if (!name) return problem2(422, "validation_failed", "name wajib.");
  if (session.role === "ratu") {
    const myColony = await colonyCodeForSession(env, settings, session);
    if (!myColony) return problem2(403, "forbidden", "Koloni ratu tidak ditemukan.");
    const depts = await odooCall(env, settings, "hr.department", "search", [[["sarang_code", "=", myColony.toLowerCase()]], { limit: 1 }]);
    if (!Array.isArray(depts) || !depts.length) return problem2(404, "colony_not_found", "Koloni tidak ditemukan.");
  }
  let tpl;
  try {
    const rows2 = await odooCall(env, settings, "project.project", "read", [[Number(templateId)], ["id", "name", "is_template", "account_id", "company_id"]]);
    tpl = Array.isArray(rows2) && rows2.length ? rows2[0] : null;
  } catch (e) {
    return problem2(500, "odoo_error", String(e));
  }
  if (!tpl || !tpl.is_template) return problem2(404, "not_found", "Template project tidak ditemukan.");
  const values = { name, is_template: false };
  if (body?.date_start) values.date_start = String(body.date_start);
  if (body?.date) values.date = String(body.date);
  let projectId;
  try {
    projectId = await odooCall(env, settings, "project.project", "action_create_from_template", [[Number(templateId)], values]);
  } catch (e) {
    return problem2(500, "create_failed", String(e));
  }
  let analyticAccountId = null;
  let budgetId = null;
  let rabTotal = 0;
  const tplAccount = Array.isArray(tpl.account_id) ? tpl.account_id[0] : tpl.account_id;
  if (tplAccount) {
    try {
      const accounts = await odooCall(env, settings, "account.analytic.account", "read", [[tplAccount], ["name", "plan_id", "company_id"]]);
      const src = Array.isArray(accounts) && accounts.length ? accounts[0] : {};
      const planId = Array.isArray(src.plan_id) ? src.plan_id[0] : src.plan_id;
      const companyId = Array.isArray(src.company_id) ? src.company_id[0] : src.company_id;
      analyticAccountId = await odooCall(env, settings, "account.analytic.account", "create", [{
        name: `${name}`,
        plan_id: planId,
        company_id: companyId
      }]);
      await odooCall(env, settings, "project.project", "write", [[projectId], { account_id: analyticAccountId }]);
      const budgets = await odooCall(env, settings, "budget.budget", "search_read", [[["budget_line.analytic_account_id", "=", tplAccount]], ["name", "date_from", "date_to", "company_id"]], { limit: 1 });
      if (Array.isArray(budgets) && budgets.length) {
        const srcBudget = budgets[0];
        const lines = await odooCall(env, settings, "budget.lines", "search_read", [[["budget_id", "=", srcBudget.id], ["analytic_account_id", "=", tplAccount]], ["general_budget_id", "planned_amount", "date_from", "date_to"]]);
        const budgetCompany = Array.isArray(srcBudget.company_id) ? srcBudget.company_id[0] : srcBudget.company_id;
        budgetId = await odooCall(env, settings, "budget.budget", "create", [{
          name: `RAB \u2014 ${name}`,
          company_id: budgetCompany || (Array.isArray(tpl.company_id) ? tpl.company_id[0] : tpl.company_id),
          date_from: srcBudget.date_from,
          date_to: srcBudget.date_to
        }]);
        for (const line of lines || []) {
          const postId = Array.isArray(line.general_budget_id) ? line.general_budget_id[0] : line.general_budget_id;
          const amount = Number(line.planned_amount || 0);
          await odooCall(env, settings, "budget.lines", "create", [{
            budget_id: budgetId,
            analytic_account_id: analyticAccountId,
            general_budget_id: postId,
            planned_amount: amount,
            date_from: line.date_from || srcBudget.date_from,
            date_to: line.date_to || srcBudget.date_to
          }]);
          rabTotal += amount;
        }
      }
    } catch (e) {
      return problem2(500, "budget_copy_failed", String(e));
    }
  }
  try {
    const tplMilestones = await odooCall(env, settings, "project.milestone", "search_read", [[["project_id", "=", Number(templateId)]], ["name", "deadline", "sequence"]], { order: "sequence, id" });
    for (const m of Array.isArray(tplMilestones) ? tplMilestones : []) {
      const msVals = { project_id: projectId, name: m.name };
      if (m.deadline) msVals.deadline = String(m.deadline);
      if (m.sequence !== void 0) msVals.sequence = Number(m.sequence || 0);
      await odooCall(env, settings, "project.milestone", "create", [msVals]);
    }
  } catch (e) {
    return problem2(500, "structure_copy_failed", String(e));
  }
  const rows = await odooCall(env, settings, "project.project", "read", [[projectId], ["id", "name", "is_template", "date_start", "date", "account_id"]]);
  const project = Array.isArray(rows) && rows.length ? rows[0] : { id: projectId, name };
  return jsonBody({ project, analytic_account_id: analyticAccountId, budget_id: budgetId, rab_total: rabTotal });
}
async function handlePustakaBooks(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  if (request.method === "GET") {
    const rows = await env.DB.prepare("SELECT * FROM records WHERE collection = 'pustaka_book' AND deleted = 0 ORDER BY updated_at DESC").all();
    let items = (rows?.results || []).map(recordFromRow);
    const libraryId = String(url.searchParams.get("library_id") || "").trim();
    const query = String(url.searchParams.get("q") || "").trim().toLowerCase();
    if (libraryId) items = items.filter((r) => String(r.data?.library_id || "") === libraryId);
    if (query) {
      items = items.filter((r) => {
        const hay = [r.data?.title, r.data?.author, r.data?.category, r.data?.isbn].join(" ").toLowerCase();
        return hay.includes(query);
      });
    }
    return jsonBody({ items });
  }
  if (request.method === "POST") {
    if (!canUseCollection(session.role, "pustaka_book", "write")) {
      return problem2(403, "forbidden", "Peran Anda tidak boleh mengelola katalog pustaka.");
    }
    let body;
    try {
      body = await request.json();
    } catch {
      return problem2(400, "invalid_json", "Isi permintaan bukan JSON.");
    }
    const data = body?.data;
    if (!data || typeof data !== "object" || Array.isArray(data)) return problem2(400, "invalid_data", "Data harus berupa objek.");
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem2(413, "payload_too_large", "Data melebihi 48 KB.");
    const row = await writeRecord(env, { id: body?.id, collection: "pustaka_book", data });
    return jsonBody({ record: recordFromRow(row) });
  }
  return problem2(405, "method_not_allowed", "Metode tidak didukung.");
}
async function handlePustakaBookItem(request, env, id) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  const record = await env.DB.prepare("SELECT * FROM records WHERE id = ?").bind(id).first();
  if (!record || record.collection !== "pustaka_book") return problem2(404, "not_found", "Buku tidak ditemukan.");
  if (request.method === "GET") return jsonBody({ record: recordFromRow(record) });
  if (request.method === "PUT") {
    if (!canUseCollection(session.role, "pustaka_book", "write")) return problem2(403, "forbidden", "Peran Anda tidak boleh mengubah katalog pustaka.");
    let body;
    try {
      body = await request.json();
    } catch {
      return problem2(400, "invalid_json", "Isi permintaan bukan JSON.");
    }
    const data = body?.data;
    if (!data || typeof data !== "object" || Array.isArray(data)) return problem2(400, "invalid_data", "Data harus berupa objek.");
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem2(413, "payload_too_large", "Data melebihi 48 KB.");
    const row = await writeRecord(env, { id, collection: "pustaka_book", data });
    return jsonBody({ record: recordFromRow(row) });
  }
  if (request.method === "DELETE") {
    if (!canUseCollection(session.role, "pustaka_book", "write")) return problem2(403, "forbidden", "Peran Anda tidak boleh menghapus buku.");
    await removeRecord(env, record);
    return jsonBody({ ok: true });
  }
  return problem2(405, "method_not_allowed", "Metode tidak didukung.");
}
async function handlePustakaLoans(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  if (request.method === "GET") {
    const rows = await env.DB.prepare("SELECT * FROM records WHERE collection = 'pustaka_loan' AND deleted = 0 ORDER BY updated_at DESC").all();
    let items = (rows?.results || []).map(recordFromRow);
    const status = String(url.searchParams.get("status") || "").trim().toLowerCase();
    if (status) items = items.filter((r) => String(r.data?.status || "").toLowerCase() === status);
    return jsonBody({ items });
  }
  if (request.method === "POST") {
    if (!canUseCollection(session.role, "pustaka_loan", "write")) {
      return problem2(403, "forbidden", "Peran Anda tidak boleh membuat peminjaman.");
    }
    let body;
    try {
      body = await request.json();
    } catch {
      return problem2(400, "invalid_json", "Isi permintaan bukan JSON.");
    }
    const data = body?.data;
    if (!data || typeof data !== "object" || Array.isArray(data)) return problem2(400, "invalid_data", "Data harus berupa objek.");
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem2(413, "payload_too_large", "Data melebihi 48 KB.");
    const row = await writeRecord(env, { id: body?.id, collection: "pustaka_loan", data });
    return jsonBody({ record: recordFromRow(row) });
  }
  return problem2(405, "method_not_allowed", "Metode tidak didukung.");
}
async function handlePustakaLoanItem(request, env, id) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  const record = await env.DB.prepare("SELECT * FROM records WHERE id = ?").bind(id).first();
  if (!record || record.collection !== "pustaka_loan") return problem2(404, "not_found", "Peminjaman tidak ditemukan.");
  if (request.method === "GET") return jsonBody({ record: recordFromRow(record) });
  if (request.method === "PUT") {
    if (!canUseCollection(session.role, "pustaka_loan", "write")) return problem2(403, "forbidden", "Peran Anda tidak boleh mengubah peminjaman.");
    let body;
    try {
      body = await request.json();
    } catch {
      return problem2(400, "invalid_json", "Isi permintaan bukan JSON.");
    }
    const data = body?.data;
    if (!data || typeof data !== "object" || Array.isArray(data)) return problem2(400, "invalid_data", "Data harus berupa objek.");
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem2(413, "payload_too_large", "Data melebihi 48 KB.");
    const row = await writeRecord(env, { id, collection: "pustaka_loan", data });
    return jsonBody({ record: recordFromRow(row) });
  }
  if (request.method === "DELETE") {
    if (!canUseCollection(session.role, "pustaka_loan", "write")) return problem2(403, "forbidden", "Peran Anda tidak boleh menghapus peminjaman.");
    await removeRecord(env, record);
    return jsonBody({ ok: true });
  }
  return problem2(405, "method_not_allowed", "Metode tidak didukung.");
}
var PUSTAKA_GENERIC_ENTITIES = {
  libraries: "pustaka_library",
  authors: "pustaka_author",
  publishers: "pustaka_publisher",
  categories: "pustaka_category",
  copies: "pustaka_copy",
  ebooks: "pustaka_ebook",
  members: "pustaka_member",
  reservations: "pustaka_reservation",
  fines: "pustaka_fine"
};
async function handlePustakaGeneric(request, env, url, collection) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  if (request.method === "GET") {
    const rows = await env.DB.prepare(`SELECT * FROM records WHERE collection = ? AND deleted = 0 ORDER BY updated_at DESC`).bind(collection).all();
    let items = (rows?.results || []).map(recordFromRow);
    const query = String(url.searchParams.get("q") || "").trim().toLowerCase();
    if (query) {
      items = items.filter((r) => JSON.stringify(r.data || {}).toLowerCase().includes(query));
    }
    return jsonBody({ items });
  }
  if (request.method === "POST") {
    if (!canUseCollection(session.role, collection, "write")) {
      return problem2(403, "forbidden", "Peran Anda tidak boleh mengelola data pustaka ini.");
    }
    let body;
    try {
      body = await request.json();
    } catch {
      return problem2(400, "invalid_json", "Isi permintaan bukan JSON.");
    }
    const data = body?.data;
    if (!data || typeof data !== "object" || Array.isArray(data)) return problem2(400, "invalid_data", "Data harus berupa objek.");
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem2(413, "payload_too_large", "Data melebihi 48 KB.");
    const row = await writeRecord(env, { id: body?.id, collection, data });
    return jsonBody({ record: recordFromRow(row) });
  }
  return problem2(405, "method_not_allowed", "Metode tidak didukung.");
}
async function handlePustakaGenericItem(request, env, id, collection) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  const record = await env.DB.prepare("SELECT * FROM records WHERE id = ?").bind(id).first();
  if (!record || record.collection !== collection) return problem2(404, "not_found", "Data tidak ditemukan.");
  if (request.method === "GET") return jsonBody({ record: recordFromRow(record) });
  if (request.method === "PUT") {
    if (!canUseCollection(session.role, collection, "write")) return problem2(403, "forbidden", "Peran Anda tidak boleh mengubah data pustaka ini.");
    let body;
    try {
      body = await request.json();
    } catch {
      return problem2(400, "invalid_json", "Isi permintaan bukan JSON.");
    }
    const data = body?.data;
    if (!data || typeof data !== "object" || Array.isArray(data)) return problem2(400, "invalid_data", "Data harus berupa objek.");
    const serialized = JSON.stringify(data);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem2(413, "payload_too_large", "Data melebihi 48 KB.");
    const row = await writeRecord(env, { id, collection, data });
    return jsonBody({ record: recordFromRow(row) });
  }
  if (request.method === "DELETE") {
    if (!canUseCollection(session.role, collection, "write")) return problem2(403, "forbidden", "Peran Anda tidak boleh menghapus data pustaka ini.");
    await removeRecord(env, record);
    return jsonBody({ ok: true });
  }
  return problem2(405, "method_not_allowed", "Metode tidak didukung.");
}
async function handleTheaterQuote(request, env, url) {
  const session = await currentSession(request, env);
  if (request.method === "GET") {
    const rows = await env.DB.prepare("SELECT * FROM records WHERE collection = 'theater_quote' AND deleted = 0 ORDER BY updated_at DESC").all();
    const items = (rows?.results || []).map(recordFromRow);
    return jsonBody({ items });
  }
  if (request.method === "POST") {
    let body;
    try {
      body = await request.json();
    } catch {
      return problem2(400, "invalid_json", "Isi permintaan bukan JSON.");
    }
    const product = body && typeof body === "object" ? body : {};
    const id = `Q-${Date.now().toString(36).toUpperCase()}-${Math.random().toString(36).slice(2, 6).toUpperCase()}`;
    const quote = {
      id,
      productId: product.productId ?? product.id ?? null,
      product: product.name ?? product.product ?? "Quotation",
      name: product.name ?? "Quotation",
      variant: product.variant ?? "EDT",
      family: product.family ?? null,
      notes: product.notes ?? null,
      price: Object.prototype.hasOwnProperty.call(product, "price") ? product.price : null,
      priceNote: Object.prototype.hasOwnProperty.call(product, "price") && product.price != null ? "Harga eceran referensi katalog \u2014 wajib diverifikasi sebelum transaksi." : "Harga belum tersedia di katalog; silakan DM kak untuk harga resmi.",
      cta: product.cta ?? "QUOTE",
      userId: product.userId ?? "guest",
      brand: product.brand ?? "lokal",
      createdAt: (/* @__PURE__ */ new Date()).toISOString(),
      url: `/quote/${id}?brand=${product.brand ?? "lokal"}`,
      description: product.description ?? "",
      bottle: product.bottle ?? null,
      qrUrl: product.qrUrl ?? null,
      orderUrl: product.orderUrl ?? null
    };
    const serialized = JSON.stringify(quote);
    if (new TextEncoder().encode(serialized).length > MAX_PAYLOAD_BYTES) return problem2(413, "payload_too_large", "Data melebihi 48 KB.");
    await writeRecord(env, { id, collection: "theater_quote", data: quote });
    return jsonBody(quote);
  }
  return problem2(405, "method_not_allowed", "Metode tidak didukung.");
}
async function handleTheaterQuoteItem(request, env, id) {
  const record = await env.DB.prepare("SELECT * FROM records WHERE id = ?").bind(id).first();
  if (!record || record.collection !== "theater_quote") return problem2(404, "not_found", "Quotation tidak ditemukan.");
  if (request.method === "GET") {
    const data = recordData(record);
    return jsonBody(data && typeof data === "object" ? data : recordFromRow(record));
  }
  if (request.method === "DELETE") {
    const session = await currentSession(request, env);
    if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
    await removeRecord(env, record);
    return jsonBody({ ok: true });
  }
  return problem2(405, "method_not_allowed", "Metode tidak didukung.");
}
async function handleDelete(request, env, id) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  const record = await env.DB.prepare("SELECT * FROM records WHERE id = ?").bind(id).first();
  if (!record) return problem2(404, "not_found", "Catatan tidak ditemukan.");
  if (!canUseCollection(session.role, record.collection, "write")) {
    return problem2(403, "forbidden", "Peran Anda tidak boleh menghapus catatan ini.");
  }
  const url = new URL(request.url);
  const expectedVersion = url.searchParams.get("expected_version");
  if (expectedVersion !== null && Number(expectedVersion) !== Number(record.version || 1)) {
    return new Response(
      JSON.stringify({ status: 409, code: "conflict", detail: "Versi catatan berubah; muat ulang sebelum menghapus.", record: recordFromRow(record) }),
      { status: 409, headers: { "content-type": "application/json; charset=utf-8", "cache-control": "no-store" } }
    );
  }
  if (record.collection === "survey") {
    const queue = await surveyQueueRecord(env, record.id);
    if (queue) await removeRecord(env, queue);
  }
  await removeRecord(env, record);
  return jsonBody({ ok: true });
}
async function handleSync(request, env) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  const report = await syncNow(env);
  return jsonBody({ ...report, sync: publicSync(await loadSettings(env)) });
}
async function handleSettings(request, env) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  if (session.role !== "admin") return problem2(403, "forbidden", "Hanya admin yang boleh mengubah pengaturan.");
  if (request.method === "GET") {
    return jsonBody({ settings: publicSettings(await loadSettings(env)) });
  }
  if (request.method !== "PUT" && request.method !== "POST") {
    return problem2(405, "method_not_allowed", "Metode tidak didukung.");
  }
  let body;
  try {
    body = await request.json();
  } catch {
    return problem2(400, "invalid_json", "Isi permintaan bukan JSON.");
  }
  const settings = await loadSettings(env);
  if (body?.odoo_url !== void 0) await setSetting(env, "odoo.url", String(body.odoo_url).trim());
  if (body?.odoo_db !== void 0) await setSetting(env, "odoo.db", String(body.odoo_db).trim());
  if (body?.odoo_user !== void 0) await setSetting(env, "odoo.user", String(body.odoo_user).trim() || "admin");
  if (body?.odoo_password) await setSetting(env, "odoo.password", String(body.odoo_password));
  if (body?.auto_sync !== void 0) await setSetting(env, "sync.auto", body.auto_sync ? "1" : "0");
  await setSetting(env, "odoo.session", "");
  await setSetting(env, "odoo.connected", "0");
  const fresh = await loadSettings(env);
  const probe = await odooLogin(env, fresh);
  if (probe.ok) {
    await setSetting(env, "odoo.connected", "1");
  }
  const report = await syncNow(env);
  return jsonBody({
    ok: probe.ok,
    connected: probe.ok,
    message: probe.ok ? "Odoo tersambung." : probe.message,
    settings: publicSettings(await loadSettings(env)),
    sync: publicSync(await loadSettings(env)),
    report
  });
}
async function proxy(request, env, url) {
  const origin = normalizeOrigin(env.SARANG_API_ORIGIN || env.SARANG_ODOO_URL || DEFAULT_ODOO_URL);
  let target;
  try {
    target = new URL(url.pathname + url.search, `${origin}/`);
  } catch (error) {
    return problem2(500, "bad_origin", `SARANG_API_ORIGIN tidak valid: ${error}`);
  }
  const headers = new Headers(request.headers);
  headers.delete("host");
  const init = { method: request.method, headers, redirect: "manual" };
  if (request.method !== "GET" && request.method !== "HEAD") init.body = request.body;
  let upstream;
  try {
    upstream = await fetch(target, init);
  } catch (error) {
    return problem2(502, "upstream_unreachable", `${error}`);
  }
  const responseHeaders = new Headers(upstream.headers);
  responseHeaders.delete("content-encoding");
  responseHeaders.delete("content-length");
  responseHeaders.delete("transfer-encoding");
  responseHeaders.delete("connection");
  rewriteSetCookie(responseHeaders);
  const location = responseHeaders.get("location");
  if (location) {
    try {
      const resolved = new URL(location, target);
      if (resolved.origin === new URL(origin).origin) {
        responseHeaders.set("location", `${url.origin}${resolved.pathname}${resolved.search}`);
      }
    } catch {
    }
  }
  return new Response(upstream.body, { status: upstream.status, headers: responseHeaders });
}
function theaterParseJson(raw, fallback) {
  if (!raw) return fallback;
  try {
    const parsed = JSON.parse(raw);
    return parsed && typeof parsed === "object" ? parsed : fallback;
  } catch {
    return fallback;
  }
}
var THEATER_RETENTION = {
  commandsMs: 30 * 60 * 1e3,
  servedGiftsMs: 6 * 60 * 60 * 1e3,
  liveEventsMs: 24 * 60 * 60 * 1e3,
  pruneEveryMs: 5 * 60 * 1e3
};
var theaterPrunedAt = 0;
async function pruneTheaterData(env, now = Date.now()) {
  if (now - theaterPrunedAt < THEATER_RETENTION.pruneEveryMs) return;
  theaterPrunedAt = now;
  try {
    await env.DB.batch([
      env.DB.prepare("DELETE FROM theater_commands WHERE created_at < ?").bind(now - THEATER_RETENTION.commandsMs),
      env.DB.prepare("DELETE FROM theater_gift_queue WHERE served = 1 AND created_at < ?").bind(now - THEATER_RETENTION.servedGiftsMs),
      env.DB.prepare("DELETE FROM theater_live_events WHERE created_at < ?").bind(now - THEATER_RETENTION.liveEventsMs)
    ]);
  } catch {
  }
}
var THEATER_SERVER_ONLY = [
  "/api/namlah-qr",
  "/api/coin-drive/prompt"
];
function isTheaterServerOnly(path) {
  return THEATER_SERVER_ONLY.some((route) => path === route || path.startsWith(`${route}/`));
}
async function pushTheaterCommand(env, channel, command, payload, source) {
  const now = Date.now();
  const result = await env.DB.prepare("INSERT INTO theater_commands (channel, command, payload, source, created_at) VALUES (?, ?, ?, ?, ?)").bind(channel, command, JSON.stringify(payload ?? {}), source || "sarang", now).run();
  return {
    id: Number(result.meta.last_row_id),
    command,
    payload: payload ?? {},
    source: source || "sarang",
    ts: now
  };
}
async function theaterCoinDrive(env, channel) {
  const row = await env.DB.prepare("SELECT coins, prompts, updated_at FROM theater_coin_drive WHERE channel = ?").bind(channel).first();
  if (!row) return { coins: 0, prompts: 0, updatedAt: Date.now() };
  return {
    coins: Number(row.coins || 0),
    prompts: Number(row.prompts || 0),
    updatedAt: Number(row.updated_at || 0)
  };
}
async function addTheaterCoins(env, channel, coins) {
  const now = Date.now();
  await env.DB.prepare(
    `INSERT INTO theater_coin_drive (channel, coins, prompts, updated_at) VALUES (?, ?, 0, ?)
       ON CONFLICT(channel) DO UPDATE SET coins = coins + excluded.coins, updated_at = excluded.updated_at`
  ).bind(channel, Math.max(0, Number(coins) || 0), now).run();
}
async function theaterGiftQueue(env, channel) {
  const { results } = await env.DB.prepare(
    "SELECT id, username, nickname, avatar, gift_name, diamonds, tier, created_at FROM theater_gift_queue WHERE channel = ? AND served = 0 ORDER BY id LIMIT 100"
  ).bind(channel).all();
  return (results || []).map((row) => ({
    id: Number(row.id),
    username: row.username,
    nickname: row.nickname,
    avatar: row.avatar,
    giftName: row.gift_name,
    diamonds: Number(row.diamonds || 0),
    tier: Number(row.tier || 1),
    served: false,
    ts: Number(row.created_at || 0)
  }));
}
async function enqueueTheaterGift(env, channel, body) {
  const now = Date.now();
  const diamonds = Math.max(1, Number(body.diamonds ?? 1));
  const tier = Math.max(1, Number(body.tier ?? (diamonds >= 10 ? 3 : diamonds >= 5 ? 2 : 1)));
  const username = body.username ?? "viewer_demo";
  const nickname = body.nickname ?? "";
  const avatar = body.avatar ?? "";
  const giftName = body.giftName ?? "Simulasi";
  const result = await env.DB.prepare(
    "INSERT INTO theater_gift_queue (channel, username, nickname, avatar, gift_name, diamonds, tier, served, created_at) VALUES (?, ?, ?, ?, ?, ?, ?, 0, ?)"
  ).bind(channel, username, nickname, avatar, giftName, diamonds, tier, now).run();
  const item = {
    id: Number(result.meta.last_row_id),
    username,
    nickname,
    avatar,
    giftName,
    diamonds,
    tier,
    served: false,
    ts: now
  };
  await pushTheaterCommand(
    env,
    channel,
    "gift",
    { tier: item.tier, username, nickname, avatar, giftName, diamonds, queueId: item.id },
    "sarang"
  );
  await addTheaterCoins(env, channel, diamonds);
  return item;
}
async function serveTheaterGift(env, channel, id) {
  const row = await env.DB.prepare(
    "SELECT id, username, nickname, avatar, gift_name, diamonds, tier, created_at FROM theater_gift_queue WHERE channel = ? AND id = ? AND served = 0"
  ).bind(channel, Number(id)).first();
  if (!row) return null;
  await env.DB.prepare("UPDATE theater_gift_queue SET served = 1 WHERE id = ? AND channel = ?").bind(row.id, channel).run();
  const served = {
    id: Number(row.id),
    username: row.username,
    nickname: row.nickname,
    avatar: row.avatar,
    giftName: row.gift_name,
    diamonds: Number(row.diamonds || 0),
    tier: Number(row.tier || 1),
    served: true,
    ts: Number(row.created_at || 0)
  };
  await pushTheaterCommand(
    env,
    channel,
    "serveGift",
    { id: served.id, tier: served.tier, username: served.username },
    "sarang"
  );
  return served;
}
async function recordTheaterEvent(env, channel, type, subject, data) {
  const now = Date.now();
  const result = await env.DB.prepare("INSERT INTO theater_live_events (channel, type, subject, data, created_at) VALUES (?, ?, ?, ?, ?)").bind(channel, type, subject || "", JSON.stringify(data ?? {}), now).run();
  return { seq: Number(result.meta.last_row_id), type, subject: subject || "", data: data ?? {}, ts: now };
}
async function readTheaterState(env, channel) {
  const row = await env.DB.prepare("SELECT state, updated_at FROM theater_state WHERE channel = ?").bind(channel).first();
  if (!row) return { updatedAt: Date.now() };
  const state = theaterParseJson(row.state, {});
  return { ...state, updatedAt: Number(row.updated_at || 0) };
}
async function mergeTheaterState(env, channel, body) {
  const incoming = (body && body.state) ?? body ?? {};
  const current = await readTheaterState(env, channel);
  const now = Date.now();
  const next = { ...current, ...incoming, updatedAt: now };
  delete next.channel;
  await env.DB.prepare(
    `INSERT INTO theater_state (channel, state, updated_at) VALUES (?, ?, ?)
       ON CONFLICT(channel) DO UPDATE SET state = excluded.state, updated_at = excluded.updated_at`
  ).bind(channel, JSON.stringify(next), now).run();
  return next;
}
async function readTheaterBody(request) {
  try {
    return await request.json();
  } catch {
    return {};
  }
}
async function handleTheater(request, url, env) {
  const path = url.pathname;
  const method = request.method;
  if (path === "/api/live/start" && method === "POST") {
    const settings = await loadSettings(env);
    let body = {};
    try {
      body = await request.json();
    } catch {
      body = {};
    }
    const slug = String(body.slug || url.searchParams.get("slug") || "").trim();
    if (slug && settings["sarang.api.token"]) {
      try {
        const result = await sarangApiCall(env, settings, `/v1/theaters/${encodeURIComponent(slug)}/live`, "POST", body);
        return jsonBody(result);
      } catch (error) {
        return problem2(error.status || 502, "sarang_api_error", String(error.message || error), error.retryAfter ? { "retry-after": String(error.retryAfter) } : {});
      }
    }
    return problem2(404, "theater_server_only", "Rute ini hanya ada di theater/server (Node) di venue.");
  }
  if (path === "/api/live/stop" && method === "POST") {
    const settings = await loadSettings(env);
    let body = {};
    try {
      body = await request.json();
    } catch {
      body = {};
    }
    const slug = String(body.slug || url.searchParams.get("slug") || "").trim();
    if (slug && settings["sarang.api.token"]) {
      try {
        const result = await sarangApiCall(env, settings, `/v1/theaters/${encodeURIComponent(slug)}/live`, "POST", { ...body, live: false });
        return jsonBody(result);
      } catch (error) {
        return problem2(error.status || 502, "sarang_api_error", String(error.message || error), error.retryAfter ? { "retry-after": String(error.retryAfter) } : {});
      }
    }
    return problem2(404, "theater_server_only", "Rute ini hanya ada di theater/server (Node) di venue.");
  }
  if (isTheaterServerOnly(path)) {
    return problem2(
      404,
      "theater_server_only",
      "Rute ini hanya ada di theater/server (Node) di venue."
    );
  }
  if (path === "/api/quote" && (method === "POST" || method === "GET")) {
    if (method === "POST") return await handleTheaterQuote(request, env, url);
    return await handleTheaterQuote(request, env, url);
  }
  const quoteMatch = path.match(/^\/api\/quote\/([A-Za-z0-9-]+)$/);
  if (quoteMatch && method === "GET") {
    return await handleTheaterQuoteItem(request, env, quoteMatch[1]);
  }
  if (path === "/api/health" && method === "GET") {
    return jsonBody({
      ok: true,
      service: "sarang-theater",
      brand: "lokal",
      products: 0,
      themes: 0,
      uptimeMs: 0,
      live: { enabled: false, connected: false }
    });
  }
  if (path === "/api/capabilities" && method === "GET") {
    return jsonBody({ ok: true, theater: true });
  }
  if (path === "/api/live/status" && method === "GET") {
    return jsonBody({
      ok: true,
      supported: false,
      live: {
        enabled: false,
        connected: false,
        reason: "Connector TikTok tidak aktif di Worker; mode simulasi konsol."
      }
    });
  }
  const theaterPath = path === "/control" || path === "/control/state" || path === "/api/control/state" || path.startsWith("/api/gift-queue") || path === "/api/coin-drive/state" || path === "/api/live-events" || path === "/api/live/simulate";
  if (!theaterPath) return null;
  try {
    await ensureSchema(env);
    await pruneTheaterData(env);
  } catch (error) {
    return problem2(503, "database_unavailable", `D1 belum siap: ${error}`);
  }
  try {
    if (path === "/control" && method === "POST") {
      const body = await readTheaterBody(request);
      const command = await pushTheaterCommand(
        env,
        body.channel ?? "live",
        body.command ?? "chat",
        body.payload ?? {},
        body.source ?? "sarang"
      );
      return jsonBody({ ok: true, command });
    }
    if (path === "/control" && method === "GET") {
      const channel = url.searchParams.get("channel") ?? "live";
      const since = Number(url.searchParams.get("since") ?? 0);
      const { results } = await env.DB.prepare(
        "SELECT id, command, payload, source, created_at FROM theater_commands WHERE channel = ? AND id > ? ORDER BY id LIMIT 200"
      ).bind(channel, since).all();
      const commands = (results || []).map((row) => ({
        id: Number(row.id),
        command: row.command,
        payload: theaterParseJson(row.payload, {}),
        source: row.source,
        ts: Number(row.created_at || 0)
      }));
      return jsonBody({
        commands,
        cursor: commands.length ? commands[commands.length - 1].id : since
      });
    }
    if ((path === "/control/state" || path === "/api/control/state") && method === "POST") {
      const body = await readTheaterBody(request);
      const state = await mergeTheaterState(env, body.channel ?? "live", body);
      return jsonBody({ ok: true, state });
    }
    if ((path === "/control/state" || path === "/api/control/state") && method === "GET") {
      return jsonBody(await readTheaterState(env, url.searchParams.get("channel") ?? "live"));
    }
    if (path === "/api/gift-queue" && method === "GET") {
      const channel = url.searchParams.get("channel") ?? "live";
      return jsonBody({ ok: true, channel, items: await theaterGiftQueue(env, channel) });
    }
    if (path === "/api/gift-queue" && method === "POST") {
      const body = await readTheaterBody(request);
      const item = await enqueueTheaterGift(env, body.channel ?? "live", body);
      return jsonBody({ ok: true, item });
    }
    if (path === "/api/gift-queue/serve" && method === "POST") {
      const body = await readTheaterBody(request);
      const served = await serveTheaterGift(env, body.channel ?? "live", body.id);
      if (!served) return jsonBody({ error: "Antrian tidak ditemukan" }, 404);
      return jsonBody({ ok: true, served });
    }
    if (path === "/api/coin-drive/state" && method === "GET") {
      const channel = url.searchParams.get("channel") ?? "live";
      return jsonBody({ ok: true, ...await theaterCoinDrive(env, channel) });
    }
    if (path === "/api/live-events" && method === "GET") {
      const channel = url.searchParams.get("channel") ?? "live";
      const since = Number(url.searchParams.get("since") ?? 0);
      const { results } = await env.DB.prepare(
        "SELECT seq, type, subject, data, created_at FROM theater_live_events WHERE channel = ? AND seq > ? ORDER BY seq LIMIT 200"
      ).bind(channel, since).all();
      const items = (results || []).map((row) => ({
        seq: Number(row.seq),
        type: row.type,
        subject: row.subject,
        data: theaterParseJson(row.data, {}),
        ts: Number(row.created_at || 0)
      }));
      return jsonBody({
        ok: true,
        channel,
        items,
        cursor: items.length ? items[items.length - 1].seq : since
      });
    }
    if (path === "/api/live/simulate" && method === "POST") {
      const body = await readTheaterBody(request);
      const channel = body.channel ?? "live";
      const count = Math.max(1, Math.min(10, Number(body.count ?? 5)));
      const comments = ["kopi dingin", "marbella", "2", "QUOTE COFFEE", "1", "parfum rose", "EDP", "QUOTE MARBELLA"];
      const users = ["viewer_demo", "sari_live", "budi_99", "nina_parfum", "raka_kopi"];
      const generated = [];
      for (let index = 0; index < count; index += 1) {
        const roll = Math.random();
        const username = users[Math.floor(Math.random() * users.length)];
        if (roll < 0.55) {
          const comment = comments[Math.floor(Math.random() * comments.length)];
          const event = await recordTheaterEvent(env, channel, "comment", username, { comment, avatar: "" });
          await pushTheaterCommand(env, channel, "chat", { username, comment, avatar: "" }, "tiktok-mock");
          generated.push(event);
        } else if (roll < 0.8) {
          const giftName = ["Rose", "Coffee", "Diamond"][Math.floor(Math.random() * 3)];
          const diamonds = [1, 5, 10][Math.floor(Math.random() * 3)];
          const item = await enqueueTheaterGift(env, channel, {
            username,
            nickname: username,
            giftName,
            diamonds,
            tier: diamonds >= 10 ? 3 : diamonds >= 5 ? 2 : 1
          });
          const event = await recordTheaterEvent(env, channel, "gift", username, {
            giftName,
            diamonds,
            tier: item.tier
          });
          generated.push(event);
        } else {
          const event = await recordTheaterEvent(env, channel, "join", username, { message: "bergabung ke LIVE" });
          await pushTheaterCommand(env, channel, "chat", { username, comment: "halo semua", avatar: "" }, "tiktok-mock");
          generated.push(event);
        }
      }
      return jsonBody({ ok: true, channel, count: generated.length, items: generated });
    }
    return null;
  } catch (error) {
    return problem2(500, "theater_error", String(error));
  }
}
async function handleRequest(request, env, ctx) {
  const url = new URL(request.url);
  const theaterResponse = await handleTheater(request, url, env);
  if (theaterResponse) return theaterResponse;
  if (url.pathname === "/healthz") {
    let db = false;
    try {
      await ensureSchema(env);
      db = true;
    } catch {
      db = false;
    }
    return jsonBody({
      ok: true,
      app: "sarang-webapp",
      db,
      default_odoo: DEFAULT_ODOO_URL,
      at: (/* @__PURE__ */ new Date()).toISOString()
    });
  }
  if (url.pathname.startsWith("/api/public/websites/") && url.pathname.endsWith("/articles")) {
    const rest = url.pathname.slice("/api/public/websites/".length, -"/articles".length);
    return handlePublicWebsiteArticles(request, env, decodeURIComponent(rest));
  }
  if (url.pathname.startsWith("/api/public/websites/") && url.pathname.endsWith("/gallery")) {
    const rest = url.pathname.slice("/api/public/websites/".length, -"/gallery".length);
    return handlePublicWebsiteGallery(request, env, decodeURIComponent(rest));
  }
  if (url.pathname.startsWith("/api/public/websites/") && url.pathname.endsWith("/projects")) {
    const rest = url.pathname.slice("/api/public/websites/".length, -"/projects".length);
    return handlePublicWebsiteProjects(request, env, decodeURIComponent(rest));
  }
  if (url.pathname.startsWith("/api/public/websites/") && url.pathname.endsWith("/donations")) {
    if (request.method === "OPTIONS") return corsPreflight();
    if (request.method === "POST") {
      const rest = url.pathname.slice("/api/public/websites/".length, -"/donations".length);
      return handlePublicDonation(request, env, decodeURIComponent(rest));
    }
    return corsJsonBody({ detail: "Metode tidak didukung." }, 405, "no-store");
  }
  if (url.pathname.startsWith("/api/public/websites/") && url.pathname.endsWith("/map")) {
    const rest = url.pathname.slice("/api/public/websites/".length, -"/map".length);
    return handlePublicWebsiteMap(request, env, decodeURIComponent(rest));
  }
  if (url.pathname.startsWith("/api/")) {
    try {
      await ensureSchema(env);
    } catch (error) {
      return problem2(503, "database_unavailable", `D1 belum siap: ${error}`);
    }
    try {
      if (url.pathname === "/api/auth/login" && request.method === "POST") return handleLogin(request, env);
      if (url.pathname === "/api/auth/logout" && request.method === "POST") {
        const token = /^Bearer\s+(.+)$/i.exec((request.headers.get("authorization") || "").trim())?.[1];
        if (token) await env.DB.prepare("DELETE FROM sessions WHERE token = ?").bind(token.trim()).run();
        return jsonBody({ ok: true });
      }
      if (url.pathname === "/api/freebuff/session" && request.method === "GET") return handleFreebuffSession(request, env);
      if (url.pathname === "/api/freebuff/register" && request.method === "POST") return handleFreebuffRegister(request, env);
      if (url.pathname === "/api/freebuff/wallet") {
        if (request.method === "OPTIONS") return corsPreflight();
        if (request.method === "GET") return handleFreebuffWallet(request, env);
      }
      if (url.pathname === "/api/freebuff/wallet/debit") {
        if (request.method === "OPTIONS") return corsPreflight();
        if (request.method === "POST") return handleFreebuffWalletDebit(request, env);
      }
      if (url.pathname === "/api/state" && request.method === "GET") return handleState(request, env, ctx);
      if (url.pathname === "/api/records") return handleRecords(request, env, url);
      if (url.pathname.startsWith("/api/records/") && request.method === "GET") {
        const collection = decodeURIComponent(url.pathname.slice("/api/records/".length));
        const patched = new URL(url);
        patched.searchParams.set("collection", collection);
        return handleRecords(request, env, patched);
      }
      if (url.pathname.startsWith("/api/records/") && request.method === "DELETE") {
        return handleDelete(request, env, decodeURIComponent(url.pathname.slice("/api/records/".length)));
      }
      if (url.pathname === "/api/audit") return handleAudit(request, env, url);
      if (url.pathname === "/api/conflicts") return handleConflicts(request, env, url);
      if (url.pathname === "/api/sync" && (request.method === "POST" || request.method === "GET")) {
        return handleSync(request, env);
      }
      if (url.pathname === "/api/settings") return handleSettings(request, env);
      if (url.pathname === "/api/sarang/token" && request.method === "POST") return handleSarangToken(request, env);
      if (url.pathname === "/api/website/websites") return handleWebsites(request, env, url);
      if (url.pathname.startsWith("/api/website/websites/")) {
        return handleWebsiteItem(request, env, decodeURIComponent(url.pathname.slice("/api/website/websites/".length)));
      }
      if (url.pathname === "/api/website/pages") return handleWebPages(request, env, url);
      if (url.pathname.startsWith("/api/website/pages/")) {
        const rest = decodeURIComponent(url.pathname.slice("/api/website/pages/".length));
        const parts = rest.split("/");
        const id = parts[0];
        const action = parts[1] || "";
        if (action === "publish" || action === "unpublish") {
          return handleWebPageItem(request, env, id, action);
        }
        if (request.method === "GET" || request.method === "PUT" || request.method === "DELETE") {
          return handleWebPageItem(request, env, id, "");
        }
      }
      if (url.pathname === "/api/website/posts") return handleBlogPosts(request, env, url);
      if (url.pathname.startsWith("/api/website/posts/")) {
        const rest = decodeURIComponent(url.pathname.slice("/api/website/posts/".length));
        const parts = rest.split("/");
        const id = parts[0];
        const action = parts[1] || "";
        if (action === "publish" || action === "unpublish") {
          return handleBlogPostItem(request, env, id, action);
        }
        if (request.method === "GET" || request.method === "PUT" || request.method === "DELETE") {
          return handleBlogPostItem(request, env, id, "");
        }
      }
      if (url.pathname === "/api/website/galleries") return handleWebGalleries(request, env, url);
      if (url.pathname.startsWith("/api/website/galleries/")) {
        const rest = decodeURIComponent(url.pathname.slice("/api/website/galleries/".length));
        const parts = rest.split("/");
        const id = parts[0];
        const action = parts[1] || "";
        if (action === "publish" || action === "unpublish") {
          return handleWebGalleryItem(request, env, id, action);
        }
        if (request.method === "GET" || request.method === "PUT" || request.method === "DELETE") {
          return handleWebGalleryItem(request, env, id, "");
        }
      }
      if (url.pathname === "/api/website/projects") return handleProjectActivities(request, env, url);
      if (url.pathname.startsWith("/api/website/projects/")) {
        const rest = decodeURIComponent(url.pathname.slice("/api/website/projects/".length));
        const parts = rest.split("/");
        const id = parts[0];
        const action = parts[1] || "";
        if (action === "publish" || action === "unpublish") {
          return handleProjectActivityItem(request, env, id, action);
        }
        if (request.method === "GET" || request.method === "PUT" || request.method === "DELETE") {
          return handleProjectActivityItem(request, env, id, "");
        }
      }
      if (url.pathname === "/api/sarang/project-templates") return handleSarangProjectTemplates(request, env, url);
      if (url.pathname.startsWith("/api/sarang/project-templates/")) {
        const rest = decodeURIComponent(url.pathname.slice("/api/sarang/project-templates/".length));
        const parts = rest.split("/");
        if (parts[1] === "create") return handleSarangProjectTemplateCreate(request, env, parts[0]);
        if (parts[1] === "update" && request.method === "PUT") return handleSarangProjectTemplateUpdate(request, env, parts[0]);
      }
      if (url.pathname === "/api/sarang/memberships") return handleSarangMemberships(request, env, url);
      if (url.pathname.startsWith("/api/sarang/memberships/")) {
        const rest = decodeURIComponent(url.pathname.slice("/api/sarang/memberships/".length));
        const parts = rest.split("/");
        const id = parts[0];
        const action = parts[1] || "";
        if (action === "approve" || action === "reject" || action === "block") {
          return handleSarangMembershipItem(request, env, id, action);
        }
      }
      if (url.pathname === "/api/sarang/donations/summary") return handleSarangDonationSummary(request, env, url);
      if (url.pathname === "/api/sarang/donations/reconcile" && request.method === "POST") return handleSarangDonationReconcile(request, env, url);
      if (url.pathname === "/api/sarang/donations") return handleSarangDonations(request, env, url);
      if (url.pathname.startsWith("/api/sarang/donations/")) {
        const rest = decodeURIComponent(url.pathname.slice("/api/sarang/donations/".length));
        const parts = rest.split("/");
        const id = parts[0];
        const action = parts[1] || "detail";
        if (action === "detail" || action === "verify" || action === "reject" || action === "post" || action === "reverse") {
          return handleSarangDonationItem(request, env, id, action);
        }
      }
      if (url.pathname === "/api/notifications" || url.pathname.startsWith("/api/notifications/")) return handleSarangNotifications(request, env, url);
      if (url.pathname.startsWith("/api/sarang/")) return handleSarangProxy(request, env, url);
      if (url.pathname === "/api/pustaka/books") return handlePustakaBooks(request, env, url);
      if (url.pathname.startsWith("/api/pustaka/books/")) {
        return handlePustakaBookItem(request, env, decodeURIComponent(url.pathname.slice("/api/pustaka/books/".length)));
      }
      if (url.pathname === "/api/pustaka/loans") return handlePustakaLoans(request, env, url);
      if (url.pathname.startsWith("/api/pustaka/loans/")) {
        return handlePustakaLoanItem(request, env, decodeURIComponent(url.pathname.slice("/api/pustaka/loans/".length)));
      }
      const pustakaGenericMatch = url.pathname.match(/^\/api\/pustaka\/([a-z_]+)(?:\/(.+))?$/);
      if (pustakaGenericMatch) {
        const entity = pustakaGenericMatch[1];
        const entityKey = entity === "library" ? "libraries" : entity === "author" ? "authors" : entity === "publisher" ? "publishers" : entity === "category" ? "categories" : entity === "copy" ? "copies" : entity === "ebook" ? "ebooks" : entity === "member" ? "members" : entity === "reservation" ? "reservations" : entity === "fine" ? "fines" : entity;
        const coll = PUSTAKA_GENERIC_ENTITIES[entityKey];
        if (coll) {
          const rest = pustakaGenericMatch[2] ? decodeURIComponent(pustakaGenericMatch[2]) : "";
          if (!rest) return handlePustakaGeneric(request, env, url, coll);
          return handlePustakaGenericItem(request, env, rest, coll);
        }
      }
      return problem2(404, "not_found", "Rute API tidak dikenal.");
    } catch (error) {
      return problem2(500, "internal_error", String(error));
    }
  }
  if (isProxyPath(url.pathname)) return proxy(request, env, url);
  return env.ASSETS.fetch(request);
}
var __auth;
var __app;
function __setup(env) {
  if (!env || !env.FREEBUFF_CLIENT_ID || !env.APP_ORIGIN) return null;
  __auth ??= createFreebuffAuth({ clientId: env.FREEBUFF_CLIENT_ID, issuer: env.FREEBUFF_ISSUER, baseUrl: env.APP_ORIGIN });
  const signedIn = __auth;
  __app ??= signedIn.wrap(async (request, env2, ctx) => handleRequest(request, env2, ctx));
  return __app;
}
var worker_default = {
  fetch(request, env, ctx) {
    const app = __setup(env);
    if (!app) return handleRequest(request, env, ctx);
    return app(request, env, ctx);
  }
};
function getFreebuffAuth(env) {
  if (!env || !env.FREEBUFF_CLIENT_ID || !env.APP_ORIGIN) return null;
  if (!__auth) {
    __auth = createFreebuffAuth({ clientId: env.FREEBUFF_CLIENT_ID, issuer: env.FREEBUFF_ISSUER, baseUrl: env.APP_ORIGIN });
  }
  return __auth;
}
async function handleFreebuffSession(request, env) {
  const auth = getFreebuffAuth(env);
  if (!auth) return problem2(503, "auth_not_configured", "Freebuff auth belum dikonfigurasi.");
  const user = await auth.getUser(request);
  if (!user) return problem2(401, "unauthorized", "Belum sign in.");
  const row = await env.DB.prepare("SELECT sub, colony_code, semut_id, odoo_login FROM freebuff_users WHERE sub = ?").bind(user.sub).first();
  return jsonBody(
    { user, registered: !!row, colony_code: row?.colony_code || null, semut_id: row?.semut_id || null }
  );
}
async function handleFreebuffWallet(request, env) {
  const serviceToken = String(request.headers.get("x-canapena-service-token") || "").trim();
  const serviceSub = String(request.headers.get("x-user-sub") || "").trim();
  let user = null;
  if (serviceToken && env.CANAPENA_SERVICE_TOKEN && serviceToken === env.CANAPENA_SERVICE_TOKEN && serviceSub) {
    user = { sub: serviceSub, name: request.headers.get("x-user-name") || "", email: request.headers.get("x-user-email") || "" };
  } else {
    const auth = getFreebuffAuth(env);
    if (!auth) return corsJsonBody({ detail: "Freebuff auth belum dikonfigurasi." }, 503, "no-store");
    user = await auth.getUser(request);
    if (!user) return corsJsonBody({ detail: "Belum sign in." }, 401, "no-store");
  }
  const rows = await env.DB.prepare("SELECT * FROM records WHERE collection = 'ewallet' AND deleted = 0 AND json_extract(data, '$.owner_sub') = ? LIMIT 1").bind(user.sub).all();
  const row = (rows.results || [])[0];
  const data = row ? recordData(row) : null;
  const balance = Number(data?.amount || data?.balance || 0);
  return corsJsonBody({ ok: true, balance, wallet: data, wallet_id: row?.id || null }, 200, "no-store");
}
async function handleFreebuffWalletDebit(request, env) {
  const serviceToken = String(request.headers.get("x-canapena-service-token") || "").trim();
  const serviceSub = String(request.headers.get("x-user-sub") || "").trim();
  let user = null;
  if (serviceToken && env.CANAPENA_SERVICE_TOKEN && serviceToken === env.CANAPENA_SERVICE_TOKEN && serviceSub) {
    user = { sub: serviceSub, name: request.headers.get("x-user-name") || "", email: request.headers.get("x-user-email") || "" };
  } else {
    const auth = getFreebuffAuth(env);
    if (!auth) return corsJsonBody({ detail: "Freebuff auth belum dikonfigurasi." }, 503, "no-store");
    user = await auth.getUser(request);
    if (!user) return corsJsonBody({ detail: "Belum sign in." }, 401, "no-store");
  }
  let body;
  try {
    body = await request.json();
  } catch {
    body = {};
  }
  const amount = Number(body?.amount);
  const projectId = String(body?.project_id || "").trim();
  const donorName = String(body?.donor_name || user.name || user.email || "Semut").trim();
  if (!Number.isFinite(amount) || amount <= 0) return corsJsonBody({ detail: "Nominal tidak sah." }, 422, "no-store");
  if (!projectId) return corsJsonBody({ detail: "Proyek wajib dipilih." }, 422, "no-store");
  let project = null;
  try {
    project = await env.DB.prepare("SELECT * FROM records WHERE collection = 'project_activity' AND deleted = 0 AND (id = ? OR json_extract(data, '$.odoo_project_id') = ?) AND json_extract(data, '$.is_published') = 1 LIMIT 1").bind(projectId, projectId).first();
  } catch {
    project = null;
  }
  if (!project) return corsJsonBody({ detail: "Proyek tidak ditemukan." }, 404, "no-store");
  const pdata = recordData(project);
  const odooProjectId = Number(pdata.odoo_project_id || 0);
  if (!Number.isInteger(odooProjectId) || odooProjectId <= 0) return corsJsonBody({ detail: "Proyek belum terhubung ke Odoo." }, 409, "no-store");
  const rows = await env.DB.prepare("SELECT * FROM records WHERE collection = 'ewallet' AND deleted = 0 AND json_extract(data, '$.owner_sub') = ? LIMIT 1").bind(user.sub).all();
  const row = (rows.results || [])[0];
  if (!row) return corsJsonBody({ detail: "Saldo tidak ditemukan." }, 404, "no-store");
  const data = recordData(row);
  const balance = Number(data?.amount || data?.balance || 0);
  if (balance < amount) return corsJsonBody({ detail: "Saldo tidak cukup." }, 409, "no-store");
  const newBalance = balance - amount;
  const updated = { ...data, amount: newBalance, balance: newBalance, updated_at: (/* @__PURE__ */ new Date()).toISOString() };
  await writeRecord(env, { id: row.id, collection: "ewallet", data: updated });
  const settings = await loadSettings(env);
  const origin = normalizeOrigin(settings["odoo.url"]);
  if (!origin) return corsJsonBody({ detail: "Odoo belum terhubung." }, 503, "no-store");
  const colony = String(pdata.colony_code || "").toLowerCase();
  const payload = {
    colony,
    project_id: odooProjectId,
    amount,
    donor_name: donorName,
    donor_email: String(user.email || ""),
    donor_phone: "",
    is_anonymous: false,
    message: "Donasi dari saldo e-wallet",
    transfer_ref: `wallet-${user.sub}-${Date.now()}`,
    proof: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==",
    proof_name: "wallet-proof.png",
    proof_type: "",
    external_ref: `wallet-${Date.now()}-${Math.random().toString(36).slice(2)}`
  };
  try {
    const response = await fetchWithTimeout(`${origin}/v1/public/donations`, { method: "POST", headers: { "content-type": "application/json", accept: "application/json", "Idempotency-Key": `wallet-${Date.now()}-${Math.random().toString(36).slice(2)}` }, body: JSON.stringify(payload) }, 3e4);
    let result = {};
    try {
      result = await response.json();
    } catch {
      result = {};
    }
    if (!response.ok) {
      await writeRecord(env, { id: row.id, collection: "ewallet", data: { ...data, amount: balance, balance } });
      return corsJsonBody({ detail: result.detail || result.title || "Donasi gagal." }, response.status >= 400 ? response.status : 422, "no-store");
    }
    return corsJsonBody({ ok: true, donation: result.donation || result, balance: newBalance }, 201, "no-store");
  } catch (error) {
    await writeRecord(env, { id: row.id, collection: "ewallet", data: { ...data, amount: balance, balance } });
    return corsJsonBody({ detail: `Odoo tidak dapat dihubungi: ${error.message}` }, 502, "no-store");
  }
}
async function handleFreebuffRegister(request, env) {
  let body;
  try {
    body = await request.json();
  } catch {
    body = {};
  }
  const serviceToken = String(request.headers.get("x-canapena-service-token") || "").trim();
  const isService = !!(serviceToken && env.CANAPENA_SERVICE_TOKEN && serviceToken === env.CANAPENA_SERVICE_TOKEN && body?.sub);
  let user = null;
  if (isService) {
    user = { sub: String(body.sub).trim(), name: String(body.name || "").trim(), email: String(body.email || "").trim(), picture: "" };
  } else {
    const auth = getFreebuffAuth(env);
    if (!auth) return problem2(503, "auth_not_configured", "Freebuff auth belum dikonfigurasi.");
    user = await auth.getUser(request);
    if (!user) return problem2(401, "unauthorized", "Belum sign in.");
    if (!isSameOriginRequest(request, env.APP_ORIGIN)) return new Response(null, { status: 403 });
  }
  const colonyCode = String(body?.colony_code || (isService ? "CANAPENA" : "")).trim().toUpperCase();
  if (!colonyCode) return problem2(422, "validation_failed", "colony_code wajib.");
  const existing = await env.DB.prepare("SELECT * FROM freebuff_users WHERE sub = ?").bind(user.sub).first();
  if (existing && existing.odoo_token) {
    return jsonBody({ registered: true, colony_code: existing.colony_code, semut_id: existing.semut_id, token: existing.odoo_token });
  }
  const settings = await loadSettings(env);
  const loginRes = await odooLogin(env, settings);
  if (!loginRes.ok) return problem2(503, "odoo_unavailable", loginRes.message);
  let depts;
  try {
    depts = await odooCall(env, settings, "hr.department", "search_read", [[["sarang_code", "=", colonyCode.toLowerCase()]], ["id", "name"]], { limit: 1 });
  } catch (e) {
    return problem2(500, "odoo_error", String(e));
  }
  if (!Array.isArray(depts) || !depts.length) return problem2(404, "colony_not_found", "Koloni tidak ditemukan.");
  const deptId = depts[0].id;
  let groupId = null;
  try {
    const groups = await odooCall(env, settings, "res.groups", "search", [[["name", "=", "Semut (member)"], ["privilege_id.name", "=", "Sarang Semut"]]], { limit: 1 });
    if (Array.isArray(groups) && groups.length) groupId = groups[0];
  } catch {
  }
  const odooLoginName = user.email || `fb_${String(user.sub).slice(0, 12)}@sarang.local`;
  const odooPassword = randomToken2();
  const sarangCode = `fb${String(user.sub).replace(/[^a-zA-Z0-9]/g, "").slice(0, 8)}`.toLowerCase();
  let userId = null;
  try {
    const existingUsers = await odooCall(env, settings, "res.users", "search_read", [[["login", "=", odooLoginName]], ["id"]], { limit: 1 });
    if (Array.isArray(existingUsers) && existingUsers.length) {
      userId = existingUsers[0].id;
      await odooCall(env, settings, "res.users", "write", [[userId], { password: odooPassword }]);
    } else {
      const userData = { name: user.name || user.email || "Semut Baru", login: odooLoginName, password: odooPassword };
      if (groupId) userData.group_ids = [[6, 0, [groupId]]];
      userId = await odooCall(env, settings, "res.users", "create", [userData]);
    }
  } catch (e) {
    return problem2(500, "user_create_failed", String(e));
  }
  let empId = null;
  try {
    const existingEmployees = await odooCall(env, settings, "hr.employee", "search_read", [[["user_id", "=", userId]], ["id"]], { limit: 1 });
    if (Array.isArray(existingEmployees) && existingEmployees.length) {
      empId = existingEmployees[0].id;
    } else {
      empId = await odooCall(env, settings, "hr.employee", "create", [{
        name: user.name || "Semut Baru",
        department_id: deptId,
        user_id: userId,
        sarang_code: sarangCode,
        sarang_role_code: "member"
      }]);
    }
  } catch (e) {
    return problem2(500, "employee_create_failed", String(e));
  }
  try {
    const existingMemberships = await odooCall(env, settings, "sarang.membership", "search_read", [[["employee_id", "=", empId], ["department_id", "=", deptId]], ["id"]], { limit: 1 });
    if (!Array.isArray(existingMemberships) || !existingMemberships.length) {
      await odooCall(env, settings, "sarang.membership", "create", [{
        employee_id: empId,
        department_id: deptId,
        kind: "member",
        status: "pending",
        role_code: "member",
        approval_mode: "steward",
        fee_mode: "free"
      }]);
    }
  } catch (e) {
  }
  const origin = normalizeOrigin(settings["odoo.url"] || settings["sarang.api.url"]);
  let tokenJson = null;
  try {
    const resp = await fetchWithTimeout(`${origin}/v1/auth/token`, {
      method: "POST",
      headers: { "content-type": "application/json", "Idempotency-Key": `freebuff-${Date.now()}-${Math.random().toString(36).slice(2)}` },
      body: JSON.stringify({ identifier: odooLoginName, password: odooPassword, device_name: "freebuff-web" })
    });
    const text = await resp.text();
    try {
      tokenJson = JSON.parse(text);
    } catch {
      tokenJson = null;
    }
    if (!resp.ok) return problem2(502, "token_failed", tokenJson && (tokenJson.detail || tokenJson.title) || text || "Gagal menerbitkan token.");
  } catch (e) {
    return problem2(502, "token_failed", String(e));
  }
  const semutId = `worker:${sarangCode}@${colonyCode.toLowerCase()}`;
  await env.DB.prepare(
    "INSERT OR REPLACE INTO freebuff_users (sub,email,name,picture,colony_code,semut_id,odoo_login,odoo_token,created_at,updated_at) VALUES (?,?,?,?,?,?,?,?,?,?)"
  ).bind(user.sub, user.email || null, user.name || null, user.picture || null, colonyCode, semutId, odooLoginName, tokenJson.token, Date.now(), Date.now()).run();
  return jsonBody({ registered: true, colony_code: colonyCode, semut_id: semutId, token: tokenJson.token });
}
async function syncMissionDomain(env, settings, report) {
  const watermarkKey = "sync.mission_watermark";
  let watermark = String(settings[watermarkKey] || SYNC_WATERMARK_START);
  try {
    const pending = await env.DB.prepare("SELECT * FROM outbox WHERE status = 'pending' ORDER BY id LIMIT 40").all();
    for (const row of pending.results || []) {
      if (row.collection !== "misi") continue;
      try {
        if (row.op === "delete") {
          if (row.odoo_id) await odooCall(env, settings, "sarang.mission", "unlink", [[row.odoo_id]]);
          await env.DB.prepare("DELETE FROM outbox WHERE id = ?").bind(row.id).run();
          await env.DB.prepare("DELETE FROM records WHERE id = ? AND deleted = 1").bind(row.record_id).run();
          report.pushed += 1;
          continue;
        }
        const record = await env.DB.prepare("SELECT * FROM records WHERE id = ? AND deleted = 0").bind(row.record_id).first();
        if (!record) {
          await env.DB.prepare("DELETE FROM outbox WHERE id = ?").bind(row.id).run();
          continue;
        }
        const data = recordData(record);
        const payload = {
          title: String(data.title || "Misi").trim(),
          description: data.description ? String(data.description).trim() : false
        };
        if (data.department_id) payload.department_id = Number(data.department_id);
        if (data.template_id) payload.template_id = Number(data.template_id);
        if (data.due) payload.due = String(data.due);
        let odooId = row.odoo_id || record.odoo_id;
        if (odooId) {
          await odooCall(env, settings, "sarang.mission", "write", [[odooId], payload]);
        } else {
          odooId = await odooCall(env, settings, "sarang.mission", "create", [payload]);
        }
        await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'upsert' AND id <= ?").bind(record.id, row.id).run();
        const newer = await env.DB.prepare("SELECT COUNT(*) AS total FROM outbox WHERE record_id = ?").bind(record.id).first();
        const remaining = Number(newer?.total || 0);
        await env.DB.prepare("UPDATE records SET odoo_id = ?, dirty = ? WHERE id = ?").bind(odooId, remaining > 0 ? 1 : 0, record.id).run();
        report.pushed += 1;
      } catch (error) {
        const attempts = Number(row.attempts || 0) + 1;
        const message2 = String(error).split("\n")[0];
        await env.DB.prepare("UPDATE outbox SET attempts = ?, last_error = ?, status = CASE WHEN ? >= 6 THEN 'blocked' ELSE 'pending' END WHERE id = ?").bind(attempts, message2, attempts, row.id).run();
        if (/session|access denied/i.test(message2)) throw error;
      }
    }
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
  }
  try {
    const rows = await odooCall(env, settings, "sarang.mission", "search_read", [[["write_date", ">", watermark]]], {
      fields: ["id", "title", "description", "department_id", "template_id", "assigned_to_id", "state", "due", "version", "protocol_id", "write_date"],
      limit: 200,
      order: "write_date asc"
    });
    for (const r of rows || []) {
      const dept = Array.isArray(r.department_id) ? r.department_id : [r.department_id, ""];
      const tpl = Array.isArray(r.template_id) ? r.template_id : [r.template_id, ""];
      const assignee = Array.isArray(r.assigned_to_id) ? r.assigned_to_id : [r.assigned_to_id, ""];
      await upsertOdooRecord(env, "misi", r.id, {
        title: r.title,
        description: r.description || "",
        department_id: dept[0] || null,
        department_name: dept[1] || "",
        template_id: tpl[0] || null,
        template_name: tpl[1] || "",
        assigned_to_id: assignee[0] || null,
        assigned_to_name: assignee[1] || "",
        state: r.state || "proposed",
        due: r.due || "",
        version: r.version || 1,
        protocol_id: r.protocol_id || "",
        updated_at: r.write_date
      }, r.write_date, watermark);
      if (String(r.write_date || "") > watermark) watermark = String(r.write_date);
    }
    await setSetting(env, watermarkKey, watermark);
    settings[watermarkKey] = watermark;
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
  }
}
async function syncMembershipDomain(env, settings, report) {
  const watermarkKey = "sync.membership_watermark";
  let watermark = String(settings[watermarkKey] || SYNC_WATERMARK_START);
  try {
    const pending = await env.DB.prepare("SELECT * FROM outbox WHERE status = 'pending' ORDER BY id LIMIT 40").all();
    for (const row of pending.results || []) {
      if (row.collection !== "sarang_membership") continue;
      try {
        if (row.op === "delete") {
          if (row.odoo_id) await odooCall(env, settings, "sarang.membership", "unlink", [[row.odoo_id]]);
          await env.DB.prepare("DELETE FROM outbox WHERE id = ?").bind(row.id).run();
          await env.DB.prepare("DELETE FROM records WHERE id = ? AND deleted = 1").bind(row.record_id).run();
          report.pushed += 1;
          continue;
        }
        const record = await env.DB.prepare("SELECT * FROM records WHERE id = ? AND deleted = 0").bind(row.record_id).first();
        if (!record) {
          await env.DB.prepare("DELETE FROM outbox WHERE id = ?").bind(row.id).run();
          continue;
        }
        const data = recordData(record);
        const payload = {
          kind: data.kind === "colony" ? "colony" : "member",
          status: data.status || "pending",
          role_code: data.role_code || "member",
          fee_mode: data.fee_mode === "paid" ? "paid" : "free",
          approval_mode: data.approval_mode || "steward",
          active: data.active !== false
        };
        if (data.employee_id) payload.employee_id = Number(data.employee_id);
        if (data.department_id) payload.department_id = Number(data.department_id);
        if (data.fee_amount !== void 0) payload.fee_amount = Number(data.fee_amount || 0);
        if (data.valid_until) payload.valid_until = String(data.valid_until);
        if (data.decision_note) payload.decision_note = String(data.decision_note);
        let odooId = row.odoo_id || record.odoo_id;
        if (odooId) {
          await odooCall(env, settings, "sarang.membership", "write", [[odooId], payload]);
        } else {
          odooId = await odooCall(env, settings, "sarang.membership", "create", [payload]);
        }
        await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'upsert' AND id <= ?").bind(record.id, row.id).run();
        const newer = await env.DB.prepare("SELECT COUNT(*) AS total FROM outbox WHERE record_id = ?").bind(record.id).first();
        const remaining = Number(newer?.total || 0);
        await env.DB.prepare("UPDATE records SET odoo_id = ?, dirty = ? WHERE id = ?").bind(odooId, remaining > 0 ? 1 : 0, record.id).run();
        report.pushed += 1;
      } catch (error) {
        const attempts = Number(row.attempts || 0) + 1;
        const message2 = String(error).split("\n")[0];
        await env.DB.prepare("UPDATE outbox SET attempts = ?, last_error = ?, status = CASE WHEN ? >= 6 THEN 'blocked' ELSE 'pending' END WHERE id = ?").bind(attempts, message2, attempts, row.id).run();
        if (/session|access denied/i.test(message2)) throw error;
      }
    }
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
  }
  try {
    const rows = await odooCall(env, settings, "sarang.membership", "search_read", [[["write_date", ">", watermark]]], {
      fields: ["id", "employee_id", "department_id", "kind", "status", "role_code", "fee_mode", "fee_amount", "approval_mode", "valid_until", "decision_note", "active", "write_date"],
      limit: 200,
      order: "write_date asc"
    });
    for (const r of rows || []) {
      const emp = Array.isArray(r.employee_id) ? r.employee_id : [r.employee_id, ""];
      const dept = Array.isArray(r.department_id) ? r.department_id : [r.department_id, ""];
      await upsertOdooRecord(env, "sarang_membership", r.id, {
        employee_id: emp[0] || null,
        employee_name: emp[1] || "",
        department_id: dept[0] || null,
        department_name: dept[1] || "",
        kind: r.kind || "member",
        status: r.status || "pending",
        role_code: r.role_code || "member",
        fee_mode: r.fee_mode || "free",
        fee_amount: r.fee_amount || 0,
        approval_mode: r.approval_mode || "steward",
        valid_until: r.valid_until || "",
        decision_note: r.decision_note || "",
        active: !!r.active,
        updated_at: r.write_date
      }, r.write_date, watermark);
      if (String(r.write_date || "") > watermark) watermark = String(r.write_date);
    }
    await setSetting(env, watermarkKey, watermark);
    settings[watermarkKey] = watermark;
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
  }
}
async function syncProductDomain(env, settings, report) {
  const watermarkKey = "sync.product_watermark";
  let watermark = String(settings[watermarkKey] || SYNC_WATERMARK_START);
  try {
    const pending = await env.DB.prepare("SELECT * FROM outbox WHERE status = 'pending' ORDER BY id LIMIT 40").all();
    for (const row of pending.results || []) {
      if (row.collection !== "sarang_products") continue;
      try {
        if (row.op === "delete") {
          if (row.odoo_id) await odooCall(env, settings, "product.product", "unlink", [[row.odoo_id]]);
          await env.DB.prepare("DELETE FROM outbox WHERE id = ?").bind(row.id).run();
          await env.DB.prepare("DELETE FROM records WHERE id = ? AND deleted = 1").bind(row.record_id).run();
          report.pushed += 1;
          continue;
        }
        const record = await env.DB.prepare("SELECT * FROM records WHERE id = ? AND deleted = 0").bind(row.record_id).first();
        if (!record) {
          await env.DB.prepare("DELETE FROM outbox WHERE id = ?").bind(row.id).run();
          continue;
        }
        const data = recordData(record);
        const payload = {
          name: String(data.name || "Produk").trim(),
          default_code: data.default_code ? String(data.default_code).trim() : false,
          list_price: Number(data.list_price || 0),
          active: data.active !== false
        };
        let odooId = row.odoo_id || record.odoo_id;
        if (odooId) {
          await odooCall(env, settings, "product.product", "write", [[odooId], payload]);
        } else {
          odooId = await odooCall(env, settings, "product.product", "create", [payload]);
        }
        await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'upsert' AND id <= ?").bind(record.id, row.id).run();
        const newer = await env.DB.prepare("SELECT COUNT(*) AS total FROM outbox WHERE record_id = ?").bind(record.id).first();
        const remaining = Number(newer?.total || 0);
        await env.DB.prepare("UPDATE records SET odoo_id = ?, dirty = ? WHERE id = ?").bind(odooId, remaining > 0 ? 1 : 0, record.id).run();
        report.pushed += 1;
      } catch (error) {
        const attempts = Number(row.attempts || 0) + 1;
        const message2 = String(error).split("\n")[0];
        await env.DB.prepare("UPDATE outbox SET attempts = ?, last_error = ?, status = CASE WHEN ? >= 6 THEN 'blocked' ELSE 'pending' END WHERE id = ?").bind(attempts, message2, attempts, row.id).run();
        if (/session|access denied/i.test(message2)) throw error;
      }
    }
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
  }
  try {
    const rows = await odooCall(env, settings, "product.product", "search_read", [[["write_date", ">", watermark]]], {
      fields: ["id", "name", "default_code", "list_price", "active", "write_date"],
      limit: 200,
      order: "write_date asc"
    });
    for (const r of rows || []) {
      await upsertOdooRecord(env, "sarang_products", r.id, {
        name: r.name,
        default_code: r.default_code || "",
        list_price: r.list_price || 0,
        active: !!r.active,
        updated_at: r.write_date
      }, r.write_date, watermark);
      if (String(r.write_date || "") > watermark) watermark = String(r.write_date);
    }
    await setSetting(env, watermarkKey, watermark);
    settings[watermarkKey] = watermark;
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
  }
}
async function syncTheaterDomain(env, settings, report) {
  const watermarkKey = "sync.theater_watermark";
  let watermark = String(settings[watermarkKey] || SYNC_WATERMARK_START);
  try {
    const pending = await env.DB.prepare("SELECT * FROM outbox WHERE status = 'pending' ORDER BY id LIMIT 40").all();
    for (const row of pending.results || []) {
      if (row.collection !== "teater") continue;
      try {
        if (row.op === "delete") {
          if (row.odoo_id) await odooCall(env, settings, "sarang.theater", "unlink", [[row.odoo_id]]);
          await env.DB.prepare("DELETE FROM outbox WHERE id = ?").bind(row.id).run();
          await env.DB.prepare("DELETE FROM records WHERE id = ? AND deleted = 1").bind(row.record_id).run();
          report.pushed += 1;
          continue;
        }
        const record = await env.DB.prepare("SELECT * FROM records WHERE id = ? AND deleted = 0").bind(row.record_id).first();
        if (!record) {
          await env.DB.prepare("DELETE FROM outbox WHERE id = ?").bind(row.id).run();
          continue;
        }
        const data = recordData(record);
        const payload = {
          name: String(data.name || "Teater").trim(),
          state: data.state || "draft",
          channel: data.channel || false,
          tiktok_username: data.tiktok_username || false
        };
        if (!record.odoo_id) payload.slug = String(data.slug || "").trim();
        let odooId = row.odoo_id || record.odoo_id;
        if (odooId) {
          await odooCall(env, settings, "sarang.theater", "write", [[odooId], payload]);
        } else {
          odooId = await odooCall(env, settings, "sarang.theater", "create", [payload]);
        }
        await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'upsert' AND id <= ?").bind(record.id, row.id).run();
        const newer = await env.DB.prepare("SELECT COUNT(*) AS total FROM outbox WHERE record_id = ?").bind(record.id).first();
        const remaining = Number(newer?.total || 0);
        await env.DB.prepare("UPDATE records SET odoo_id = ?, dirty = ? WHERE id = ?").bind(odooId, remaining > 0 ? 1 : 0, record.id).run();
        report.pushed += 1;
      } catch (error) {
        const attempts = Number(row.attempts || 0) + 1;
        const message2 = String(error).split("\n")[0];
        await env.DB.prepare("UPDATE outbox SET attempts = ?, last_error = ?, status = CASE WHEN ? >= 6 THEN 'blocked' ELSE 'pending' END WHERE id = ?").bind(attempts, message2, attempts, row.id).run();
        if (/session|access denied/i.test(message2)) throw error;
      }
    }
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
  }
  try {
    const rows = await odooCall(env, settings, "sarang.theater", "search_read", [[["write_date", ">", watermark]]], {
      fields: ["id", "name", "slug", "state", "channel", "tiktok_username", "write_date"],
      limit: 200,
      order: "write_date asc"
    });
    for (const r of rows || []) {
      await upsertOdooRecord(env, "teater", r.id, {
        name: r.name,
        slug: r.slug,
        state: r.state,
        channel: r.channel || "",
        tiktok_username: r.tiktok_username || "",
        updated_at: r.write_date
      }, r.write_date, watermark);
      if (String(r.write_date || "") > watermark) watermark = String(r.write_date);
    }
    await setSetting(env, watermarkKey, watermark);
    settings[watermarkKey] = watermark;
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
  }
}
async function syncColonyDomain(env, settings, report) {
  const watermarkKey = "sync.colony_watermark";
  let watermark = String(settings[watermarkKey] || SYNC_WATERMARK_START);
  try {
    const pending = await env.DB.prepare("SELECT * FROM outbox WHERE status = 'pending' ORDER BY id LIMIT 40").all();
    for (const row of pending.results || []) {
      if (row.collection !== "koloni") continue;
      try {
        const record = await env.DB.prepare("SELECT * FROM records WHERE id = ? AND deleted = 0").bind(row.record_id).first();
        if (!record) {
          await env.DB.prepare("DELETE FROM outbox WHERE id = ?").bind(row.id).run();
          continue;
        }
        const data = recordData(record);
        const odooId = row.odoo_id || record.odoo_id;
        if (!odooId) {
          await env.DB.prepare("DELETE FROM outbox WHERE id = ?").bind(row.id).run();
          continue;
        }
        const payload = {};
        if (data.name !== void 0) payload.name = String(data.name || "").trim();
        if (data.code !== void 0) payload.sarang_code = String(data.code || "").trim() || false;
        if (data.status !== void 0) payload.sarang_status = String(data.status || "").trim();
        if (data.host !== void 0) payload.sarang_host = String(data.host || "").trim() || false;
        await odooCall(env, settings, "hr.department", "write", [[odooId], payload]);
        await env.DB.prepare("DELETE FROM outbox WHERE record_id = ? AND op = 'upsert' AND id <= ?").bind(record.id, row.id).run();
        const newer = await env.DB.prepare("SELECT COUNT(*) AS total FROM outbox WHERE record_id = ?").bind(record.id).first();
        const remaining = Number(newer?.total || 0);
        await env.DB.prepare("UPDATE records SET dirty = ? WHERE id = ?").bind(remaining > 0 ? 1 : 0, record.id).run();
        report.pushed += 1;
      } catch (error) {
        const attempts = Number(row.attempts || 0) + 1;
        const message2 = String(error).split("\n")[0];
        await env.DB.prepare("UPDATE outbox SET attempts = ?, last_error = ?, status = CASE WHEN ? >= 6 THEN 'blocked' ELSE 'pending' END WHERE id = ?").bind(attempts, message2, attempts, row.id).run();
        if (/session|access denied/i.test(message2)) throw error;
      }
    }
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
  }
  try {
    const rows = await odooCall(env, settings, "hr.department", "search_read", [[["sarang_code", "!=", false]]], {
      fields: ["id", "name", "sarang_code", "sarang_status", "sarang_host", "sarang_protocol_id", "write_date"],
      limit: 200,
      order: "write_date asc"
    });
    for (const r of rows || []) {
      await upsertOdooRecord(env, "koloni", r.id, {
        name: r.name,
        code: r.sarang_code || "",
        status: r.sarang_status || "draft",
        host: r.sarang_host || "",
        protocol_id: r.sarang_protocol_id || "",
        updated_at: r.write_date
      }, r.write_date, watermark);
      if (String(r.write_date || "") > watermark) watermark = String(r.write_date);
    }
    await setSetting(env, watermarkKey, watermark);
    settings[watermarkKey] = watermark;
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
  }
}
async function syncDonationDomain(env, settings, report) {
  const watermarkKey = "sync.donation_watermark";
  let watermark = String(settings[watermarkKey] || SYNC_WATERMARK_START);
  try {
    const rows = await odooCall(env, settings, "sarang.donation", "search_read", [[["write_date", ">", watermark]]], {
      fields: ["id", "name", "state", "amount", "donor_name", "project_id", "write_date"],
      limit: 200,
      order: "write_date asc"
    });
    for (const r of rows || []) {
      const proj = Array.isArray(r.project_id) ? r.project_id : [r.project_id, ""];
      await upsertOdooRecord(env, "donasi", r.id, {
        name: r.name,
        state: r.state,
        amount: r.amount || 0,
        donor_name: r.donor_name || "",
        project_id: proj[0] || null,
        project_name: proj[1] || "",
        updated_at: r.write_date
      }, r.write_date, watermark);
      if (String(r.write_date || "") > watermark) watermark = String(r.write_date);
    }
    await setSetting(env, watermarkKey, watermark);
    settings[watermarkKey] = watermark;
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
  }
}
async function syncEventDomain(env, settings, report) {
  const watermarkKey = "sync.event_watermark";
  let watermark = String(settings[watermarkKey] || SYNC_WATERMARK_START);
  try {
    const rows = await odooCall(env, settings, "sarang.event", "search_read", [[["write_date", ">", watermark]]], {
      fields: ["id", "seq", "event_type", "subject", "data", "actor_employee_id", "department_id", "create_date", "write_date"],
      limit: 500,
      order: "write_date asc"
    });
    for (const r of rows || []) {
      const actor = Array.isArray(r.actor_employee_id) ? r.actor_employee_id : [r.actor_employee_id, ""];
      const dept = Array.isArray(r.department_id) ? r.department_id : [r.department_id, ""];
      await upsertOdooRecord(env, "sarang_event", r.id, {
        seq: r.seq || 0,
        type: r.event_type || "",
        subject: r.subject || "",
        data: r.data || {},
        actor: actor[0] || null,
        department_id: dept[0] || null,
        at: r.create_date ? String(r.create_date).endsWith("Z") ? r.create_date : r.create_date + "Z" : null,
        updated_at: r.write_date
      }, r.write_date, watermark);
      if (String(r.write_date || "") > watermark) watermark = String(r.write_date);
    }
    await setSetting(env, watermarkKey, watermark);
    settings[watermarkKey] = watermark;
  } catch (error) {
    if (/session|access denied/i.test(String(error))) throw error;
    if (!/not found|404/i.test(String(error || ""))) report.message = report.message || String(error);
  }
}
async function handleSarangDonationSummary(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  if (session.role !== "ratu" && session.role !== "admin") return problem2(403, "forbidden", "Hanya ratu/admin.");
  const settings = await loadSettings(env);
  const loginRes = await odooLogin(env, settings);
  if (!loginRes.ok) return problem2(503, "odoo_unavailable", loginRes.message);
  const myColony = await colonyCodeForSession(env, settings, session);
  if (session.role === "ratu" && !myColony) return problem2(403, "forbidden", "Koloni ratu tidak ditemukan.");
  let result;
  try {
    result = await sarangApiCall(env, settings, "/v1/donations?limit=200", "GET");
  } catch (error) {
    return problem2(error.status || 502, "sarang_api_error", String(error.message || error), error.retryAfter ? { "retry-after": String(error.retryAfter) } : {});
  }
  const items = Array.isArray(result?.items) ? result.items : [];
  const filtered = session.role === "ratu" && myColony ? items.filter((item) => String(item.colony || "").toUpperCase() === myColony) : items;
  const totals = /* @__PURE__ */ new Map();
  let verifiedMoveCount = 0;
  for (const donation of filtered) {
    const state = String(donation.state || "").toLowerCase();
    if (!["verified", "posted"].includes(state)) continue;
    const allocations = Array.isArray(donation.allocations) ? donation.allocations : [];
    const hasMove = state === "posted" && Number(donation.account_move_id || 0) > 0;
    if (hasMove) verifiedMoveCount += 1;
    if (allocations.length) {
      for (const allocation of allocations) {
        const pid = allocation.project_id || "unknown";
        const amount = Number(allocation.amount || 0);
        const pname = allocation.project || "";
        if (!totals.has(pid)) totals.set(pid, { project_id: pid, project_name: pname, total: 0, count: 0, posted_moves: 0 });
        const entry = totals.get(pid);
        entry.total += amount;
        entry.count += 1;
        if (hasMove) entry.posted_moves += 1;
        if (!entry.project_name && pname) entry.project_name = pname;
      }
    } else {
      const pid = "unknown";
      const amount = Number(donation.amount || 0);
      if (!totals.has(pid)) totals.set(pid, { project_id: pid, project_name: "", total: 0, count: 0, posted_moves: 0 });
      const entry = totals.get(pid);
      entry.total += amount;
      entry.count += 1;
      if (hasMove) entry.posted_moves += 1;
    }
  }
  return jsonBody({ items: [...totals.values()], authoritative: true, verified_move_count: verifiedMoveCount });
}
async function handleSarangDonationReconcile(request, env, url) {
  const session = await currentSession(request, env);
  if (!session) return problem2(401, "unauthenticated", "Sesi berakhir. Masuk lagi.");
  if (session.role !== "ratu" && session.role !== "admin") return problem2(403, "forbidden", "Hanya ratu/admin.");
  const settings = await loadSettings(env);
  const loginRes = await odooLogin(env, settings);
  if (!loginRes.ok) return problem2(503, "odoo_unavailable", loginRes.message);
  const myColony = await colonyCodeForSession(env, settings, session);
  if (session.role === "ratu" && !myColony) return problem2(403, "forbidden", "Koloni ratu tidak ditemukan.");
  let donationResult;
  let projectResult = { items: [] };
  try {
    donationResult = await sarangApiCall(env, settings, "/v1/donations?limit=200", "GET");
    projectResult = await sarangApiCall(env, settings, "/v1/public/projects", "GET");
  } catch (error) {
    return problem2(error.status || 502, "sarang_api_error", String(error.message || error), error.retryAfter ? { "retry-after": String(error.retryAfter) } : {});
  }
  const donations = Array.isArray(donationResult?.items) ? donationResult.items : [];
  const filteredDonations = session.role === "ratu" && myColony ? donations.filter((item) => String(item.colony || "").toUpperCase() === myColony) : donations;
  const authoritativeRaised = /* @__PURE__ */ new Map();
  for (const project of Array.isArray(projectResult?.items) ? projectResult.items : []) {
    authoritativeRaised.set(String(project.id), Number(project.raised || 0));
  }
  const totals = /* @__PURE__ */ new Map();
  let verifiedMoveCount = 0;
  for (const donation of filteredDonations) {
    const state = String(donation.state || "").toLowerCase();
    if (!["verified", "posted"].includes(state)) continue;
    const hasMove = state === "posted" && Number(donation.account_move_id || 0) > 0;
    if (hasMove) verifiedMoveCount += 1;
    const allocations = Array.isArray(donation.allocations) ? donation.allocations : [];
    if (allocations.length) {
      for (const allocation of allocations) {
        const pid = String(allocation.project_id || "");
        if (!pid) continue;
        const amount = Number(allocation.amount || 0);
        totals.set(pid, (totals.get(pid) || 0) + amount);
      }
    }
  }
  const projects = await env.DB.prepare("SELECT id, data FROM records WHERE collection = 'project_activity' AND deleted = 0").all();
  let updated = 0;
  for (const [pid, total] of totals.entries()) {
    for (const p of projects.results || []) {
      let pdata = {};
      try {
        pdata = JSON.parse(p.data || "{}");
      } catch {
        pdata = {};
      }
      if (String(pdata.odoo_project_id || pdata.id || "") !== pid && String(p.id) !== pid) continue;
      const raised = authoritativeRaised.has(pid) ? authoritativeRaised.get(pid) : total;
      pdata.funding_raised = raised;
      pdata.funding_reconciled_at = (/* @__PURE__ */ new Date()).toISOString();
      pdata.funding_reconcile_source = authoritativeRaised.has(pid) ? "odoo_journal" : "odoo_donation";
      await env.DB.prepare("UPDATE records SET data = ?, dirty = 1 WHERE id = ?").bind(JSON.stringify(pdata), p.id).run();
      updated += 1;
    }
  }
  return jsonBody({
    ok: true,
    updated,
    authoritative: true,
    verified_move_count: verifiedMoveCount,
    totals: [...totals.entries()].map(([k, v]) => ({ project_id: k, total: v, raised: authoritativeRaised.get(k) ?? v }))
  });
}
export {
  COLLECTIONS,
  COLLECTION_ROLES,
  MENUS,
  canUseCollection,
  worker_default as default,
  handleBlogPostItem,
  handleBlogPosts,
  handleDelete,
  handleProjectActivities,
  handleProjectActivityItem,
  handlePustakaBookItem,
  handlePustakaBooks,
  handlePustakaGeneric,
  handlePustakaGenericItem,
  handlePustakaLoanItem,
  handlePustakaLoans,
  handleRecords,
  handleSarangMembershipItem,
  handleSarangMemberships,
  handleSarangProjectTemplateCreate,
  handleSarangProjectTemplateUpdate,
  handleSarangProjectTemplates,
  handleSarangProxy,
  handleSarangToken,
  handleTheaterQuote,
  handleTheaterQuoteItem,
  handleWebGalleries,
  handleWebGalleryItem,
  handleWebPageItem,
  handleWebPages,
  handleWebsiteItem,
  handleWebsites,
  isDedicatedSyncCollection,
  menusForRole,
  sarangApiCall,
  syncPustakaDomain,
  syncResourceDomain,
  syncWebsiteDomain
};
