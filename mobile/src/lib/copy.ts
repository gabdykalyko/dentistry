import { getLocales } from 'expo-localization'

// Russian and Kazakh, like the site. The device language picks the default;
// anything that is not Kazakh gets Russian.
export type Locale = 'ru' | 'kk'

export const deviceLocale = (): Locale => (getLocales()[0]?.languageCode === 'kk' ? 'kk' : 'ru')

const COPY = {
  ru: {
    appName: 'Dentistry',
    signIn: 'Вход для врачей и клиник',
    phone: 'Телефон',
    password: 'Пароль',
    submit: 'Войти',
    signingIn: 'Входим…',
    byCode: 'По коду',
    byPassword: 'По паролю',
    getCode: 'Получить код',
    sendingCode: 'Отправляем…',
    code: 'Код',
    codeSentTelegram: 'Код отправлен в Telegram',
    codeSentSms: 'Код отправлен по SMS',
    changePhone: 'Другой номер',
    signOut: 'Выйти',
    inbox: 'Заявки',
    empty: 'Новых заявок нет. Они появятся здесь, как только пациент запишется.',
    loadFailed: 'Не удалось загрузить заявки',
    retry: 'Повторить',
    patient: 'Пациент',
    clinic: 'Клиника',
    dentist: 'Врач',
    when: 'Когда',
    comment: 'Комментарий',
    call: 'Позвонить',
    statuses: {
      pending: 'Ждёт ответа',
      confirmed: 'Подтверждена',
      rejected: 'Отклонена',
      cancelled: 'Отменена',
      completed: 'Приём состоялся',
    } as Record<string, string>,
    actions: {
      confirmed: 'Подтвердить',
      rejected: 'Отклонить',
      cancelled: 'Отменить',
      completed: 'Приём состоялся',
    } as Record<string, string>,
    updateFailed: 'Не удалось изменить статус',
    errors: {
      USER_NOT_FOUND: 'Пользователь с таким телефоном не найден',
      INVALID_PASSWORD: 'Неверный пароль',
      INVALID_PHONE_FORMAT: 'Неверный формат телефона',
      INVALID_CODE: 'Неверный код',
      VERIFICATION_NOT_FOUND: 'Код истёк, запросите новый',
      TOO_MANY_ATTEMPTS: 'Слишком много попыток, запросите новый код',
      TOO_MANY_CODE_REQUESTS: 'Слишком много запросов кода, попробуйте позже',
      CODE_DELIVERY_FAILED: 'Не удалось отправить код. Код приходит в Telegram: проверьте, что на номере есть Telegram',
      network: 'Нет связи с сервером. Проверьте интернет.',
      generic: 'Что-то пошло не так',
    } as Record<string, string>,
  },
  kk: {
    appName: 'Dentistry',
    signIn: 'Дәрігерлер мен клиникаларға кіру',
    phone: 'Телефон',
    password: 'Құпия сөз',
    submit: 'Кіру',
    signingIn: 'Кіріп жатырмыз…',
    byCode: 'Кодпен',
    byPassword: 'Құпия сөзбен',
    getCode: 'Кодты алу',
    sendingCode: 'Жіберілуде…',
    code: 'Код',
    codeSentTelegram: 'Код Telegram-ға жіберілді',
    codeSentSms: 'Код SMS арқылы жіберілді',
    changePhone: 'Басқа нөмір',
    signOut: 'Шығу',
    inbox: 'Өтінімдер',
    empty: 'Жаңа өтінім жоқ. Пациент жазылғанда олар осында пайда болады.',
    loadFailed: 'Өтінімдерді жүктеу мүмкін болмады',
    retry: 'Қайталау',
    patient: 'Пациент',
    clinic: 'Клиника',
    dentist: 'Дәрігер',
    when: 'Қашан',
    comment: 'Пікір',
    call: 'Қоңырау шалу',
    statuses: {
      pending: 'Жауап күтуде',
      confirmed: 'Расталды',
      rejected: 'Қабылданбады',
      cancelled: 'Болдырылмады',
      completed: 'Қабылдау өтті',
    } as Record<string, string>,
    actions: {
      confirmed: 'Растау',
      rejected: 'Қабылдамау',
      cancelled: 'Болдырмау',
      completed: 'Қабылдау өтті',
    } as Record<string, string>,
    updateFailed: 'Мәртебені өзгерту мүмкін болмады',
    errors: {
      USER_NOT_FOUND: 'Осы телефонмен қолданушы табылмады',
      INVALID_PASSWORD: 'Құпия сөз дұрыс емес',
      INVALID_PHONE_FORMAT: 'Телефон форматы дұрыс емес',
      INVALID_CODE: 'Код дұрыс емес',
      VERIFICATION_NOT_FOUND: 'Кодтың мерзімі өтті, жаңасын сұраңыз',
      TOO_MANY_ATTEMPTS: 'Тым көп әрекет, жаңа код сұраңыз',
      TOO_MANY_CODE_REQUESTS: 'Код сұрауы тым көп, кейінірек қайталаңыз',
      CODE_DELIVERY_FAILED: 'Кодты жіберу мүмкін болмады. Код Telegram-ға келеді: нөмірде Telegram бар екенін тексеріңіз',
      network: 'Сервермен байланыс жоқ. Интернетті тексеріңіз.',
      generic: 'Бір нәрсе дұрыс болмады',
    } as Record<string, string>,
  },
} as const

export type Copy = (typeof COPY)['ru']

export const copyFor = (locale: Locale): Copy => COPY[locale] as Copy

// What a manager may do next with a request; the server enforces the same
// table (UpdateStatusMutation), this only decides which buttons to draw.
export const NEXT_STATUSES: Record<string, string[]> = {
  pending: ['confirmed', 'rejected'],
  confirmed: ['completed', 'cancelled'],
}
