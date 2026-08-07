import bcrypt from "bcryptjs"
import * as authRepository from "./auth.repository"
import { EXSError, EXSErrorCode, HTTP_STATUS } from "@errors/errorTaxonomy"
import type { Language } from "@prisma/client"

const VALID_LANGUAGES: Language[] = ["FR", "EN"]

const SALT_ROUNDS = 10
const MINIMUM_AGE = 18

function calculateAge(dateOfBirth: Date): number {
  const today = new Date()
  let age = today.getFullYear() - dateOfBirth.getFullYear()
  const monthDiff = today.getMonth() - dateOfBirth.getMonth()
  if (monthDiff < 0 || (monthDiff === 0 && today.getDate() < dateOfBirth.getDate())) {
    age--
  }
  return age
}


export async function registerUser(input: {
  phoneNumber: string
  password: string
  email?: string
  firstName: string
  lastName: string
  dateOfBirth: string // ISO date string from request body
}) {
  const existing = await authRepository.findUserByPhone(input.phoneNumber)
  if (existing) {
    throw new EXSError(
      EXSErrorCode.VALIDATION_ERROR,
      "An account with this phone number already exists.",
      { phoneNumber: input.phoneNumber },
      HTTP_STATUS[EXSErrorCode.VALIDATION_ERROR],
    )
  }

  const dob = new Date(input.dateOfBirth)
  if (isNaN(dob.getTime())) {
    throw new EXSError(
      EXSErrorCode.VALIDATION_ERROR,
      "dateOfBirth must be a valid date.",
      {},
      HTTP_STATUS[EXSErrorCode.VALIDATION_ERROR],
    )
  }

  if (calculateAge(dob) < MINIMUM_AGE) {
    throw new EXSError(
      EXSErrorCode.VALIDATION_ERROR,
      `Must be at least ${MINIMUM_AGE} years old to register.`,
      {},
      HTTP_STATUS[EXSErrorCode.VALIDATION_ERROR],
    )
  }

  const passwordHash = await bcrypt.hash(input.password, SALT_ROUNDS)

  const { user, account } = await authRepository.createUserWithAccountAndWallet({
    phoneNumber: input.phoneNumber,
    passwordHash,
    email: input.email,
    firstName: input.firstName,
    lastName: input.lastName,
    dateOfBirth: dob,
  })

  return { userId: user.id, accountId: account.id }
}

export async function verifyLogin(input: { phoneNumber: string; password: string }) {
  const user = await authRepository.findUserByPhone(input.phoneNumber)

  // Same error for "no such user" and "wrong password" is deliberate,
  // it Prevents an attacker from using this endpoint
  // to discover which phone numbers are registered.
  const invalidCredentials = () =>
    new EXSError(
      EXSErrorCode.UNAUTHORIZED,
      "Invalid phone number or password.",
      {},
      HTTP_STATUS[EXSErrorCode.UNAUTHORIZED],
    )

  if (!user) throw invalidCredentials()

  const passwordValid = await bcrypt.compare(input.password, user.passwordHash)
  if (!passwordValid) throw invalidCredentials()

  const userWithAccounts = await authRepository.findUserById(user.id)
  const account = userWithAccounts?.accounts[0]

  if (!account) {
    throw new EXSError(
      EXSErrorCode.ACCOUNT_NOT_FOUND,
      "No account found for this user.",
      {},
      HTTP_STATUS[EXSErrorCode.ACCOUNT_NOT_FOUND],
    )
  }

  return { userId: user.id, accountId: account.id }
}

export async function updateProfile(userId: string, input: { preferredLanguage?: Language; email?: string }) {
  if (input.preferredLanguage && !VALID_LANGUAGES.includes(input.preferredLanguage)) {
    throw new EXSError(
      EXSErrorCode.VALIDATION_ERROR,
      `preferredLanguage must be one of: ${VALID_LANGUAGES.join(", ")}`,
      { received: input.preferredLanguage },
      HTTP_STATUS[EXSErrorCode.VALIDATION_ERROR],
    )
  }

  if (input.email) {
    const existing = await authRepository.findUserByEmail(input.email)
    if (existing && existing.id !== userId) {
      throw new EXSError(
        EXSErrorCode.VALIDATION_ERROR,
        "An account with this email already exists.",
        { email: input.email },
        HTTP_STATUS[EXSErrorCode.VALIDATION_ERROR],
      )
    }
  }

  const user = await authRepository.updateUserProfile(userId, input)
  return { userId: user.id, preferredLanguage: user.preferredLanguage, email: user.email }
}


export async function updatePhone(userId: string, phoneNumber: string) {
  const existing = await authRepository.findUserByPhone(phoneNumber)
  if (existing && existing.id !== userId) {
    throw new EXSError(
      EXSErrorCode.VALIDATION_ERROR,
      "An account with this phone number already exists.",
      { phoneNumber },
      HTTP_STATUS[EXSErrorCode.VALIDATION_ERROR],
    )
  }

  const user = await authRepository.updateUserPhone(userId, phoneNumber)
  return { userId: user.id, phoneNumber: user.phoneNumber }
}

export async function changePassword(
  userId: string,
  input: { currentPassword: string; newPassword: string },
) {
  const user = await authRepository.findUserById(userId)
  if (!user) {
    throw new EXSError(EXSErrorCode.ACCOUNT_NOT_FOUND, "User not found.", {}, HTTP_STATUS[EXSErrorCode.ACCOUNT_NOT_FOUND])
  }

  const currentValid = await bcrypt.compare(input.currentPassword, user.passwordHash)
  if (!currentValid) {
    throw new EXSError(
      EXSErrorCode.UNAUTHORIZED,
      "Current password is incorrect.",
      {},
      HTTP_STATUS[EXSErrorCode.UNAUTHORIZED],
    )
  }

  const newHash = await bcrypt.hash(input.newPassword, SALT_ROUNDS)
  await authRepository.updateUserPassword(userId, newHash)
  return { success: true }
}