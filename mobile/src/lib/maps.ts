// The clinic in 2GIS, where people in Almaty already look places up: a search
// by name and address finds the building with its card, and the coordinates,
// when the clinic has them, centre the map (2GIS takes longitude first). Same
// link as the site's (MapsHelper#clinic_map_url).
export type MappableClinic = {
  name: string
  address: string
  citySlug: string
  latitude?: number | null
  longitude?: number | null
}

export const clinicMapUrl = (clinic: MappableClinic) => {
  const url = `https://2gis.kz/${clinic.citySlug}/search/${encodeURIComponent(`${clinic.name}, ${clinic.address}`)}`
  return clinic.latitude != null && clinic.longitude != null
    ? `${url}?m=${clinic.longitude}%2C${clinic.latitude}%2F17`
    : url
}
