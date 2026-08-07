import * as instrumentRepository from "./instrument.repository"
import { EXSError, EXSErrorCode, HTTP_STATUS } from "@errors/errorTaxonomy"

export async function listInstruments() {
  return instrumentRepository.findAllActive()
}

export async function getInstrumentBySymbol(symbol: string) {
  const instrument = await instrumentRepository.findBySymbol(symbol.toUpperCase())

  if (!instrument) {
    throw new EXSError(
      EXSErrorCode.INSTRUMENT_NOT_FOUND,
      `Instrument ${symbol} not found`,
      { symbol },
      HTTP_STATUS[EXSErrorCode.INSTRUMENT_NOT_FOUND],
    )
  }

  return instrument
}