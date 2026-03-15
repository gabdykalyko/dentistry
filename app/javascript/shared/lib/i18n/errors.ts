import { AuthErrorCode } from '@shared/api/generated/types'

type Locale = 'ru' | 'kk' | 'en'

const authErrorMessages: Record<Locale, Record<AuthErrorCode, string>> = {
  ru: {
    [AuthErrorCode.USER_NOT_FOUND]: 'Пользователь с таким телефоном не найден',
    [AuthErrorCode.INVALID_PASSWORD]: 'Неверный пароль',
    [AuthErrorCode.PHONE_TAKEN]: 'Телефон уже зарегистрирован',
    [AuthErrorCode.INVALID_PHONE_FORMAT]: 'Неверный формат телефона',
    [AuthErrorCode.EMAIL_TAKEN]: 'Email уже зарегистрирован',
    [AuthErrorCode.INVALID_EMAIL]: 'Неверный формат email',
    [AuthErrorCode.PASSWORD_TOO_SHORT]: 'Пароль слишком короткий (минимум 6 символов)',
    [AuthErrorCode.PASSWORDS_MISMATCH]: 'Пароли не совпадают',
    [AuthErrorCode.FIRST_NAME_BLANK]: 'Введите имя',
    [AuthErrorCode.VALIDATION_ERROR]: 'Ошибка валидации',
  },
  kk: {
    [AuthErrorCode.USER_NOT_FOUND]: 'Осы телефонмен қолданушы табылмады',
    [AuthErrorCode.INVALID_PASSWORD]: 'Құпия сөз дұрыс емес',
    [AuthErrorCode.PHONE_TAKEN]: 'Телефон нөмірі тіркелген',
    [AuthErrorCode.INVALID_PHONE_FORMAT]: 'Телефон форматы дұрыс емес',
    [AuthErrorCode.EMAIL_TAKEN]: 'Email тіркелген',
    [AuthErrorCode.INVALID_EMAIL]: 'Email форматы дұрыс емес',
    [AuthErrorCode.PASSWORD_TOO_SHORT]: 'Құпия сөз тым қысқа (кемінде 6 таңба)',
    [AuthErrorCode.PASSWORDS_MISMATCH]: 'Құпия сөздер сәйкес келмейді',
    [AuthErrorCode.FIRST_NAME_BLANK]: 'Атыңызды енгізіңіз',
    [AuthErrorCode.VALIDATION_ERROR]: 'Валидация қатесі',
  },
  en: {
    [AuthErrorCode.USER_NOT_FOUND]: 'User with this phone not found',
    [AuthErrorCode.INVALID_PASSWORD]: 'Invalid password',
    [AuthErrorCode.PHONE_TAKEN]: 'Phone number already registered',
    [AuthErrorCode.INVALID_PHONE_FORMAT]: 'Invalid phone format',
    [AuthErrorCode.EMAIL_TAKEN]: 'Email already registered',
    [AuthErrorCode.INVALID_EMAIL]: 'Invalid email format',
    [AuthErrorCode.PASSWORD_TOO_SHORT]: 'Password is too short (minimum 6 characters)',
    [AuthErrorCode.PASSWORDS_MISMATCH]: 'Passwords do not match',
    [AuthErrorCode.FIRST_NAME_BLANK]: 'First name is required',
    [AuthErrorCode.VALIDATION_ERROR]: 'Validation error',
  },
}

// TODO: Get from user settings or browser
const currentLocale: Locale = 'ru'

export function getAuthErrorMessage(code: AuthErrorCode): string {
  return authErrorMessages[currentLocale][code] || authErrorMessages.en[code] || code
}

export function getAuthErrorMessages(errors: Array<{ code: AuthErrorCode; field?: string | null }>): string {
  return errors.map(e => getAuthErrorMessage(e.code)).join(', ')
}
