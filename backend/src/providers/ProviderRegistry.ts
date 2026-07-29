import type { IBrokerProvider } from "./IBrokerProvider"
import { EXSError, EXSErrorCode } from "@errors/errorTaxonomy"

class ProviderRegistry {
  private providers: Map<string, IBrokerProvider> = new Map()
  private activeProviderName: string | null = null

  register(name: string, adapter: IBrokerProvider): void {
    this.providers.set(name, adapter)
  }

  setActive(name: string): void {
    if (!this.providers.has(name)) {
      throw new EXSError(
        EXSErrorCode.PROVIDER_UNAVAILABLE,
        `Provider "${name}" is not registered.`,
        { registered: Array.from(this.providers.keys()) },
        503,
      )
    }
    this.activeProviderName = name
  }

  getProvider(name?: string): IBrokerProvider {
    const target = name ?? this.activeProviderName

    if (!target) {
      throw new EXSError(
        EXSErrorCode.PROVIDER_UNAVAILABLE,
        "No active broker provider configured.",
        {},
        503,
      )
    }

    const provider = this.providers.get(target)

    if (!provider) {
      throw new EXSError(
        EXSErrorCode.PROVIDER_UNAVAILABLE,
        `Provider "${target}" is not registered.`,
        { registered: Array.from(this.providers.keys()) },
        503,
      )
    }

    return provider
  }

  getActiveCapabilities() {
    return this.getProvider().getProviderInfo()
  }

  listRegistered(): string[] {
    return Array.from(this.providers.keys())
  }
}

export const providerRegistry = new ProviderRegistry()