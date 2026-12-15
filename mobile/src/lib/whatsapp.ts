// «Написать в WhatsApp»: a wa.me link with the first message already typed, so
// the clinic knows who is being asked about and where the patient came from.
// Same link as the site's (WhatsappHelper#whatsapp_url); no number, no link.
export const whatsappUrl = (number: string | null | undefined, message: string) =>
  number ? `https://wa.me/${number.replace('+', '')}?text=${encodeURIComponent(message)}` : null
