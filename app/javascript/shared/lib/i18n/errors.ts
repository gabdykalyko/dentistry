import { AuthErrorCode } from '@shared/api/generated/types'
import { currentLocale as pageLocale } from '@shared/lib/i18n/copy'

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
    TELEGRAM_UNAVAILABLE: 'Вход через Telegram сейчас недоступен',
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
    TELEGRAM_UNAVAILABLE: 'Telegram арқылы кіру қазір қолжетімсіз',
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
    TELEGRAM_UNAVAILABLE: 'Telegram sign-in is unavailable right now',
  },
}

const mutationErrorMessages: Record<Locale, Record<string, string>> = {
  ru: {
    VALIDATION_ERROR: 'Проверьте заполнение формы',
    INVALID_WHATSAPP: 'Номер WhatsApp должен быть казахстанским: +7 и 10 цифр',
    SPECIALIZATIONS_NOT_FOUND: 'Некоторые специализации не найдены',
    CLINIC_NOT_FOUND: 'Клиника не найдена',
    DENTIST_PROFILE_NOT_FOUND: 'Профиль врача не найден',
    DENTIST_PROFILE_REQUIRED: 'Сначала создайте профиль врача',
    CLINIC_ACCESS_DENIED: 'У вас нет доступа к этой клинике',
    CLINIC_SERVICE_NOT_FOUND: 'Услуга клиники не найдена',
    CLINIC_MEMBERSHIP_ALREADY_EXISTS: 'Этот врач уже в команде клиники',
    CLINIC_MEMBERSHIP_NOT_FOUND: 'Связь врача и клиники не найдена',
    CLINIC_MEMBERSHIP_ACCESS_DENIED: 'У вас нет доступа к этой заявке',
    CLINIC_MEMBERSHIP_DENTIST_RESPONSE_NOT_PENDING: 'Эта заявка не ожидает ответа врача',
    CLINIC_MEMBERSHIP_CLINIC_RESPONSE_NOT_PENDING: 'Эта заявка не ожидает ответа клиники',
    SERVICE_VARIANT_NOT_FOUND: 'Вариант услуги не найден',
    BIO_BLANK: 'Добавьте описание профиля',
    INVALID_YEARS_OF_EXPERIENCE: 'Укажите корректный опыт работы',
    DENTIST_NOT_FOUND: 'Врач не найден',
    DENTIST_CLINIC_MISMATCH: 'Этот врач больше не принимает в этой клинике',
    TOO_MANY_APPOINTMENT_REQUESTS: 'Слишком много заявок за час. Попробуйте позже.',
    SLOT_UNAVAILABLE: 'Это время только что заняли или оно уже прошло. Выберите другое.',
    APPOINTMENT_NOT_YET_HAPPENED: 'Приём ещё не прошёл',
    APPOINTMENT_NOT_FOUND: 'Заявка на прием не найдена',
    APPOINTMENT_ACCESS_DENIED: 'У вас нет доступа к этой заявке',
    INVALID_APPOINTMENT_STATUS: 'Некорректный статус заявки',
    INVALID_APPOINTMENT_STATUS_TRANSITION: 'Такой переход статуса недоступен',
  },
  kk: {
    VALIDATION_ERROR: 'Форманы дұрыс толтырыңыз',
    INVALID_WHATSAPP: 'WhatsApp нөмірі қазақстандық болуы керек: +7 және 10 цифр',
    SPECIALIZATIONS_NOT_FOUND: 'Кейбір мамандықтар табылмады',
    CLINIC_NOT_FOUND: 'Клиника табылмады',
    DENTIST_PROFILE_NOT_FOUND: 'Дәрігер профилі табылмады',
    DENTIST_PROFILE_REQUIRED: 'Алдымен дәрігер профилін жасаңыз',
    CLINIC_ACCESS_DENIED: 'Бұл клиникаға қол жеткізе алмайсыз',
    CLINIC_SERVICE_NOT_FOUND: 'Клиника қызметі табылмады',
    CLINIC_MEMBERSHIP_ALREADY_EXISTS: 'Бұл дәрігер клиника командасында бар',
    CLINIC_MEMBERSHIP_NOT_FOUND: 'Дәрігер мен клиника байланысы табылмады',
    CLINIC_MEMBERSHIP_ACCESS_DENIED: 'Бұл сұранымға қол жеткізе алмайсыз',
    CLINIC_MEMBERSHIP_DENTIST_RESPONSE_NOT_PENDING: 'Бұл сұраным дәрігердің жауабын күтпейді',
    CLINIC_MEMBERSHIP_CLINIC_RESPONSE_NOT_PENDING: 'Бұл сұраным клиниканың жауабын күтпейді',
    SERVICE_VARIANT_NOT_FOUND: 'Қызмет нұсқасы табылмады',
    BIO_BLANK: 'Профиль сипаттамасын қосыңыз',
    INVALID_YEARS_OF_EXPERIENCE: 'Дұрыс еңбек өтілін көрсетіңіз',
    DENTIST_NOT_FOUND: 'Дәрігер табылмады',
    DENTIST_CLINIC_MISMATCH: 'Бұл дәрігер енді бұл клиникада қабылдамайды',
    TOO_MANY_APPOINTMENT_REQUESTS: 'Бір сағатта өтінім тым көп. Кейінірек қайталаңыз.',
    SLOT_UNAVAILABLE: 'Бұл уақыт жаңа ғана алынды немесе өтіп кетті. Басқасын таңдаңыз.',
    APPOINTMENT_NOT_YET_HAPPENED: 'Қабылдау әлі өткен жоқ',
    APPOINTMENT_NOT_FOUND: 'Қабылдау сұранымы табылмады',
    APPOINTMENT_ACCESS_DENIED: 'Бұл сұранымға қол жеткізе алмайсыз',
    INVALID_APPOINTMENT_STATUS: 'Сұраным мәртебесі дұрыс емес',
    INVALID_APPOINTMENT_STATUS_TRANSITION: 'Бұл мәртебе ауысуы қолжетімсіз',
  },
  en: {
    VALIDATION_ERROR: 'Please check the form fields',
    INVALID_WHATSAPP: 'The WhatsApp number must be a Kazakhstan one: +7 and 10 digits',
    SPECIALIZATIONS_NOT_FOUND: 'Some specializations were not found',
    CLINIC_NOT_FOUND: 'Clinic not found',
    DENTIST_PROFILE_NOT_FOUND: 'Dentist profile not found',
    DENTIST_PROFILE_REQUIRED: 'Create a dentist profile first',
    CLINIC_ACCESS_DENIED: 'You do not have access to this clinic',
    CLINIC_SERVICE_NOT_FOUND: 'Clinic service not found',
    CLINIC_MEMBERSHIP_ALREADY_EXISTS: 'This dentist is already on the clinic team',
    CLINIC_MEMBERSHIP_NOT_FOUND: 'Clinic membership not found',
    CLINIC_MEMBERSHIP_ACCESS_DENIED: 'You do not have access to this request',
    CLINIC_MEMBERSHIP_DENTIST_RESPONSE_NOT_PENDING: 'This request is not waiting for the dentist response',
    CLINIC_MEMBERSHIP_CLINIC_RESPONSE_NOT_PENDING: 'This request is not waiting for the clinic response',
    SERVICE_VARIANT_NOT_FOUND: 'Service variant not found',
    BIO_BLANK: 'Add a profile description',
    INVALID_YEARS_OF_EXPERIENCE: 'Enter a valid years of experience value',
    DENTIST_NOT_FOUND: 'Dentist not found',
    DENTIST_CLINIC_MISMATCH: 'This dentist no longer works at this clinic',
    TOO_MANY_APPOINTMENT_REQUESTS: 'Too many requests in an hour. Try again later.',
    SLOT_UNAVAILABLE: 'This time has just been taken or has passed. Choose another.',
    APPOINTMENT_NOT_YET_HAPPENED: 'The visit has not happened yet',
    APPOINTMENT_NOT_FOUND: 'Appointment request not found',
    APPOINTMENT_ACCESS_DENIED: 'You do not have access to this appointment',
    INVALID_APPOINTMENT_STATUS: 'Invalid appointment status',
    INVALID_APPOINTMENT_STATUS_TRANSITION: 'This appointment status transition is not allowed',
  },
}

// A plain "check the form" leaves the person guessing which field is wrong,
// so a validation error names its field when the field is known.
const fieldLabels: Record<'ru' | 'kk', Record<string, string>> = {
  ru: {
    name: 'Название',
    city: 'Город',
    address: 'Адрес',
    phone: 'Телефон',
    email: 'Email',
    whatsapp: 'WhatsApp',
    description: 'Описание',
    bio: 'Описание',
    years_of_experience: 'Опыт работы',
    first_name: 'Имя',
    comment: 'Комментарий',
  },
  kk: {
    name: 'Атауы',
    city: 'Қала',
    address: 'Мекенжай',
    phone: 'Телефон',
    email: 'Email',
    whatsapp: 'WhatsApp',
    description: 'Сипаттама',
    bio: 'Сипаттама',
    years_of_experience: 'Жұмыс тәжірибесі',
    first_name: 'Аты',
    comment: 'Пікір',
  },
}

const fieldValidationMessage = (locale: 'ru' | 'kk', label: string): string =>
  locale === 'kk' ? `«${label}» өрісін тексеріңіз` : `Проверьте поле «${label}»`

// The page's language (<html lang>), the same one the islands' copy uses.
const currentLocale = (): 'ru' | 'kk' => pageLocale()

export function getAuthErrorMessage(code: AuthErrorCode): string {
  return authErrorMessages[currentLocale()][code] || authErrorMessages.en[code] || code
}

export function getAuthErrorMessages(errors: Array<{ code: AuthErrorCode; field?: string | null }>): string {
  return errors.map(e => getAuthErrorMessage(e.code)).join(', ')
}

export function getMutationErrorMessage(error: MutationErrorLike): string {
  const locale = currentLocale()
  const label = error.code === 'VALIDATION_ERROR' && error.field ? fieldLabels[locale][error.field] : undefined
  if (label) return fieldValidationMessage(locale, label)

  return mutationErrorMessages[locale][error.code]
    || mutationErrorMessages.en[error.code]
    || error.message
    || error.code
}

export function getMutationErrorMessages(errors: MutationErrorLike[]): string {
  return [...new Set(errors.map((error) => getMutationErrorMessage(error)))].join(', ')
}
