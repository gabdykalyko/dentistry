import { AuthErrorCode } from '@shared/api/generated/types'

type Locale = 'ru' | 'kk' | 'en'
type MutationErrorLike = { code: string; field?: string | null; message?: string | null }

const authErrorMessages: Record<Locale, Record<AuthErrorCode, string>> = {
  ru: {
    USER_NOT_FOUND: 'Пользователь с таким телефоном не найден',
    INVALID_PASSWORD: 'Неверный пароль',
    PHONE_TAKEN: 'Телефон уже зарегистрирован',
    INVALID_PHONE_FORMAT: 'Неверный формат телефона',
    EMAIL_TAKEN: 'Email уже зарегистрирован',
    INVALID_EMAIL: 'Неверный формат email',
    PASSWORD_TOO_SHORT: 'Пароль слишком короткий (минимум 6 символов)',
    PASSWORDS_MISMATCH: 'Пароли не совпадают',
    FIRST_NAME_BLANK: 'Введите имя',
    VALIDATION_ERROR: 'Ошибка валидации',
    TOO_MANY_CODE_REQUESTS: 'Слишком много запросов кода, попробуйте позже',
    CODE_DELIVERY_FAILED: 'Не удалось отправить код. Код приходит в Telegram: проверьте, что на номере есть Telegram',
    VERIFICATION_NOT_FOUND: 'Код не найден или истёк, запросите новый',
    INVALID_CODE: 'Неверный код',
    TOO_MANY_ATTEMPTS: 'Слишком много попыток, запросите новый код',
  },
  kk: {
    USER_NOT_FOUND: 'Осы телефонмен қолданушы табылмады',
    INVALID_PASSWORD: 'Құпия сөз дұрыс емес',
    PHONE_TAKEN: 'Телефон нөмірі тіркелген',
    INVALID_PHONE_FORMAT: 'Телефон форматы дұрыс емес',
    EMAIL_TAKEN: 'Email тіркелген',
    INVALID_EMAIL: 'Email форматы дұрыс емес',
    PASSWORD_TOO_SHORT: 'Құпия сөз тым қысқа (кемінде 6 таңба)',
    PASSWORDS_MISMATCH: 'Құпия сөздер сәйкес келмейді',
    FIRST_NAME_BLANK: 'Атыңызды енгізіңіз',
    VALIDATION_ERROR: 'Валидация қатесі',
    TOO_MANY_CODE_REQUESTS: 'Код сұрауы тым көп, кейінірек қайталаңыз',
    CODE_DELIVERY_FAILED: 'Кодты жіберу мүмкін болмады. Код Telegram-ға келеді: нөмірде Telegram бар екенін тексеріңіз',
    VERIFICATION_NOT_FOUND: 'Код табылмады немесе мерзімі өтті, жаңасын сұраңыз',
    INVALID_CODE: 'Код дұрыс емес',
    TOO_MANY_ATTEMPTS: 'Тым көп әрекет, жаңа код сұраңыз',
  },
  en: {
    USER_NOT_FOUND: 'User with this phone not found',
    INVALID_PASSWORD: 'Invalid password',
    PHONE_TAKEN: 'Phone number already registered',
    INVALID_PHONE_FORMAT: 'Invalid phone format',
    EMAIL_TAKEN: 'Email already registered',
    INVALID_EMAIL: 'Invalid email format',
    PASSWORD_TOO_SHORT: 'Password is too short (minimum 6 characters)',
    PASSWORDS_MISMATCH: 'Passwords do not match',
    FIRST_NAME_BLANK: 'First name is required',
    VALIDATION_ERROR: 'Validation error',
    TOO_MANY_CODE_REQUESTS: 'Too many code requests, try again later',
    CODE_DELIVERY_FAILED: 'Could not send the code. It arrives in Telegram: check the number has Telegram',
    VERIFICATION_NOT_FOUND: 'Code not found or expired, request a new one',
    INVALID_CODE: 'Invalid code',
    TOO_MANY_ATTEMPTS: 'Too many attempts, request a new code',
  },
}

const mutationErrorMessages: Record<Locale, Record<string, string>> = {
  ru: {
    VALIDATION_ERROR: 'Проверьте заполнение формы',
    SPECIALIZATIONS_NOT_FOUND: 'Некоторые специализации не найдены',
    CLINIC_NOT_FOUND: 'Клиника не найдена',
    DENTIST_PROFILE_NOT_FOUND: 'Профиль врача не найден',
    DENTIST_PROFILE_REQUIRED: 'Сначала создайте профиль врача',
    CLINIC_ACCESS_DENIED: 'У вас нет доступа к этой клинике',
    CLINIC_SERVICE_NOT_FOUND: 'Услуга клиники не найдена',
    CLINIC_MEMBERSHIP_NOT_FOUND: 'Связь врача и клиники не найдена',
    CLINIC_MEMBERSHIP_ACCESS_DENIED: 'У вас нет доступа к этой заявке',
    CLINIC_MEMBERSHIP_DENTIST_RESPONSE_NOT_PENDING: 'Эта заявка не ожидает ответа врача',
    CLINIC_MEMBERSHIP_CLINIC_RESPONSE_NOT_PENDING: 'Эта заявка не ожидает ответа клиники',
    SERVICE_VARIANT_NOT_FOUND: 'Вариант услуги не найден',
    BIO_BLANK: 'Добавьте описание профиля',
    INVALID_YEARS_OF_EXPERIENCE: 'Укажите корректный опыт работы',
    APPOINTMENT_NOT_FOUND: 'Заявка на прием не найдена',
    APPOINTMENT_ACCESS_DENIED: 'У вас нет доступа к этой заявке',
    INVALID_APPOINTMENT_STATUS: 'Некорректный статус заявки',
    INVALID_APPOINTMENT_STATUS_TRANSITION: 'Такой переход статуса недоступен',
  },
  kk: {
    VALIDATION_ERROR: 'Форманы дұрыс толтырыңыз',
    SPECIALIZATIONS_NOT_FOUND: 'Кейбір мамандықтар табылмады',
    CLINIC_NOT_FOUND: 'Клиника табылмады',
    DENTIST_PROFILE_NOT_FOUND: 'Дәрігер профилі табылмады',
    DENTIST_PROFILE_REQUIRED: 'Алдымен дәрігер профилін жасаңыз',
    CLINIC_ACCESS_DENIED: 'Бұл клиникаға қол жеткізе алмайсыз',
    CLINIC_SERVICE_NOT_FOUND: 'Клиника қызметі табылмады',
    CLINIC_MEMBERSHIP_NOT_FOUND: 'Дәрігер мен клиника байланысы табылмады',
    CLINIC_MEMBERSHIP_ACCESS_DENIED: 'Бұл сұранымға қол жеткізе алмайсыз',
    CLINIC_MEMBERSHIP_DENTIST_RESPONSE_NOT_PENDING: 'Бұл сұраным дәрігердің жауабын күтпейді',
    CLINIC_MEMBERSHIP_CLINIC_RESPONSE_NOT_PENDING: 'Бұл сұраным клиниканың жауабын күтпейді',
    SERVICE_VARIANT_NOT_FOUND: 'Қызмет нұсқасы табылмады',
    BIO_BLANK: 'Профиль сипаттамасын қосыңыз',
    INVALID_YEARS_OF_EXPERIENCE: 'Дұрыс еңбек өтілін көрсетіңіз',
    APPOINTMENT_NOT_FOUND: 'Қабылдау сұранымы табылмады',
    APPOINTMENT_ACCESS_DENIED: 'Бұл сұранымға қол жеткізе алмайсыз',
    INVALID_APPOINTMENT_STATUS: 'Сұраным мәртебесі дұрыс емес',
    INVALID_APPOINTMENT_STATUS_TRANSITION: 'Бұл мәртебе ауысуы қолжетімсіз',
  },
  en: {
    VALIDATION_ERROR: 'Please check the form fields',
    SPECIALIZATIONS_NOT_FOUND: 'Some specializations were not found',
    CLINIC_NOT_FOUND: 'Clinic not found',
    DENTIST_PROFILE_NOT_FOUND: 'Dentist profile not found',
    DENTIST_PROFILE_REQUIRED: 'Create a dentist profile first',
    CLINIC_ACCESS_DENIED: 'You do not have access to this clinic',
    CLINIC_SERVICE_NOT_FOUND: 'Clinic service not found',
    CLINIC_MEMBERSHIP_NOT_FOUND: 'Clinic membership not found',
    CLINIC_MEMBERSHIP_ACCESS_DENIED: 'You do not have access to this request',
    CLINIC_MEMBERSHIP_DENTIST_RESPONSE_NOT_PENDING: 'This request is not waiting for the dentist response',
    CLINIC_MEMBERSHIP_CLINIC_RESPONSE_NOT_PENDING: 'This request is not waiting for the clinic response',
    SERVICE_VARIANT_NOT_FOUND: 'Service variant not found',
    BIO_BLANK: 'Add a profile description',
    INVALID_YEARS_OF_EXPERIENCE: 'Enter a valid years of experience value',
    APPOINTMENT_NOT_FOUND: 'Appointment request not found',
    APPOINTMENT_ACCESS_DENIED: 'You do not have access to this appointment',
    INVALID_APPOINTMENT_STATUS: 'Invalid appointment status',
    INVALID_APPOINTMENT_STATUS_TRANSITION: 'This appointment status transition is not allowed',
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

export function getMutationErrorMessage(error: MutationErrorLike): string {
  return mutationErrorMessages[currentLocale][error.code]
    || mutationErrorMessages.en[error.code]
    || error.message
    || error.code
}

export function getMutationErrorMessages(errors: MutationErrorLike[]): string {
  return errors.map((error) => getMutationErrorMessage(error)).join(', ')
}
