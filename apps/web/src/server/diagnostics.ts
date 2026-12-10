import "server-only";
import {AsyncLocalStorage} from "node:async_hooks";

const requestId = new AsyncLocalStorage<string>();

export function withDiagnostics<T>(action: () => Promise<T>): Promise<T> {
  if (requestId.getStore()) return action();
  return requestId.run(crypto.randomUUID(), action);
}


// Call sites supply internal literal codes only. Provider exceptions and request
// objects are deliberately not part of this interface.
export function logFailure(operation: string, code: string) {
  console.error({operation, outcome: "failed", code, correlationId: requestId.getStore() ?? crypto.randomUUID()});
}
