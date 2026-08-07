export enum EXSErrorCode {
  // Order errors
  INSUFFICIENT_FUNDS          = "INSUFFICIENT_FUNDS",
  INSUFFICIENT_POSITION       = "INSUFFICIENT_POSITION",
  QUANTITY_BELOW_LOT_SIZE     = "QUANTITY_BELOW_LOT_SIZE",
  ORDER_NOT_FOUND             = "ORDER_NOT_FOUND",
  ORDER_ALREADY_CANCELLED     = "ORDER_ALREADY_CANCELLED",
  ORDER_NOT_CANCELLABLE       = "ORDER_NOT_CANCELLABLE",
  DUPLICATE_ORDER             = "DUPLICATE_ORDER",

  // Market errors
  MARKET_CLOSED               = "MARKET_CLOSED",
  INSTRUMENT_NOT_FOUND        = "INSTRUMENT_NOT_FOUND",
  INSTRUMENT_NOT_ACTIVE       = "INSTRUMENT_NOT_ACTIVE",
  INSUFFICIENT_LIQUIDITY      = "INSUFFICIENT_LIQUIDITY",

  // Account / KYC errors
  KYC_NOT_APPROVED            = "KYC_NOT_APPROVED",
  ACCOUNT_RESTRICTED          = "ACCOUNT_RESTRICTED",
  ACCOUNT_NOT_FOUND           = "ACCOUNT_NOT_FOUND",
  WALLET_NOT_FOUND            = "WALLET_NOT_FOUND",

  // Provider errors
  PROVIDER_UNAVAILABLE        = "PROVIDER_UNAVAILABLE",
  PROVIDER_NOT_SUPPORTED      = "PROVIDER_NOT_SUPPORTED",
  RATE_LIMITED                = "RATE_LIMITED",

  // Auth errors
  UNAUTHORIZED                = "UNAUTHORIZED",
  FORBIDDEN                   = "FORBIDDEN",
  INVALID_OTP                 = "INVALID_OTP",

  // Validation
  VALIDATION_ERROR            = "VALIDATION_ERROR",

  // Catch-all
  UNKNOWN                     = "UNKNOWN",
}

export class EXSError extends Error {
  public readonly code: EXSErrorCode
  public readonly details?: Record<string, unknown>
  public readonly httpStatus: number

  constructor(
    code: EXSErrorCode,
    message: string,
    details?: Record<string, unknown>,
    httpStatus: number = 400,
  ) {
    super(message)
    Object.setPrototypeOf(this, EXSError.prototype)
    this.name = "EXSError"
    this.code = code
    this.details = details
    this.httpStatus = httpStatus
  }

  toJSON() {
    return {
      error: {
        code: this.code,
        message: this.message,
        details: this.details,
      },
    }
  }
}

export const HTTP_STATUS: Partial<Record<EXSErrorCode, number>> = {
  [EXSErrorCode.INSUFFICIENT_FUNDS]:      400,
  [EXSErrorCode.INSUFFICIENT_POSITION]:   400,
  [EXSErrorCode.QUANTITY_BELOW_LOT_SIZE]: 400,
  [EXSErrorCode.DUPLICATE_ORDER]:         409,
  [EXSErrorCode.ORDER_NOT_FOUND]:         404,
  [EXSErrorCode.INSTRUMENT_NOT_FOUND]:    404,
  [EXSErrorCode.ACCOUNT_NOT_FOUND]:       404,
  [EXSErrorCode.WALLET_NOT_FOUND]:        404,
  [EXSErrorCode.MARKET_CLOSED]:           422,
  [EXSErrorCode.INSUFFICIENT_LIQUIDITY]:  422,
  [EXSErrorCode.KYC_NOT_APPROVED]:        403,
  [EXSErrorCode.ACCOUNT_RESTRICTED]:      403,
  [EXSErrorCode.UNAUTHORIZED]:            401,
  [EXSErrorCode.FORBIDDEN]:              403,
  [EXSErrorCode.PROVIDER_UNAVAILABLE]:    503,
  [EXSErrorCode.RATE_LIMITED]:            429,
  [EXSErrorCode.VALIDATION_ERROR]:        400,
  [EXSErrorCode.UNKNOWN]:                 500,
}