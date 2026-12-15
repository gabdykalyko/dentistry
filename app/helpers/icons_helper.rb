# frozen_string_literal: true

# Small line icons for the home page's problem chips and trust block. Inline
# SVG in the ink colour: no icon font, no request, and they follow the text.
module IconsHelper
  TOOTH = 'M7 3c-2.2 0-4 1.8-4 4.2 0 2.3 1 3.6 1.6 5.4.6 1.9.8 4.4 1.6 6.6.4 1.1 1.7 1.1 2 0l1.2-4.4c.3-1 1.7-1 2 ' \
          '0l1.2 4.4c.3 1.1 1.6 1.1 2 0 .8-2.2 1-4.7 1.6-6.6.6-1.8 1.6-3.1 1.6-5.4C21 4.8 19.2 3 17 3c-1.9 0-3 1-5 1S8.9 3 7 3z'

  ICONS = {
    toothache: [TOOTH, 'M12 7.5l-1.5 2.5h3L12 12.5'],
    extraction: [TOOTH, 'M12 13V7.5', 'M9.8 9.6L12 7.4l2.2 2.2'],
    implant: ['M8 3h8l-1 4H9z', 'M9.5 9.5h5', 'M9.8 12.5h4.4', 'M10.2 15.5h3.6', 'M10.8 18.5h2.4', 'M12 7v14'],
    bite: ['M3 10c2.5 4 15.5 4 18 0', 'M3 10c2.5-1 15.5-1 18 0', 'M7 10.6v1.8', 'M12 10.8v2', 'M17 10.6v1.8',
           'M5 11.2h14'],
    gums: ['M12 3.5c3.3 4.1 5.5 7.3 5.5 10a5.5 5.5 0 0 1-11 0c0-2.7 2.2-5.9 5.5-10z'],
    cleaning: ['M12 3v4', 'M12 17v4', 'M3 12h4', 'M17 12h4', 'M6 6l2.5 2.5', 'M15.5 15.5L18 18',
               'M18 6l-2.5 2.5', 'M8.5 15.5L6 18'],
    child: ['M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18z', 'M8.5 14.5c1.9 2 5.1 2 7 0', 'M9 9.5h.01', 'M15 9.5h.01'],
    crown: ['M4 18h16', 'M4 18L3 7l5 4 4-6 4 6 5-4-1 11'],
    camera: ['M4 8h3l2-3h6l2 3h3v11H4z', 'M12 16.5a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7z'],
    chat: ['M4 5h16v11H9l-5 4z', 'M8 9.5h8', 'M8 12.5h5'],
    clock: ['M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18z', 'M12 7v5l3 2'],
    pin: ['M12 21s-6.5-5.6-6.5-11a6.5 6.5 0 0 1 13 0c0 5.4-6.5 11-6.5 11z', 'M12 12.3a2.3 2.3 0 1 0 0-4.6 2.3 2.3 0 0 0 0 4.6z'],
    # A speech bubble with a handset: reads as "WhatsApp" without the logo.
    whatsapp: ['M4 20l1.2-3.8A8.5 8.5 0 1 1 7.9 19z',
               'M9 8.3c0 3.3 3.4 6.7 6.7 6.7l1-1.7-2-1-1 .8c-1-.5-1.9-1.4-2.4-2.4l.8-1-1-2z'],
    check: ['M5 12.5l4.5 4.5L19 7.5'],
    cross: ['M7 7l10 10', 'M17 7L7 17'],
    plus: ['M12 5v14', 'M5 12h14'],
    # A plain tooth, for the journal's drawn covers.
    crown_tooth: [TOOTH],
    education: ['M2.5 9L12 4.5 21.5 9 12 13.5z', 'M6.5 11v4.5c3 2.5 8 2.5 11 0V11', 'M21.5 9v5'],
    award: ['M12 14.5a5 5 0 1 0 0-10 5 5 0 0 0 0 10z', 'M8.8 13.5L7.5 21l4.5-2.5 4.5 2.5-1.3-7.5'],
    language: ['M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18z', 'M3 12h18',
               'M12 3c2.5 2.6 3.7 5.6 3.7 9s-1.2 6.4-3.7 9c-2.5-2.6-3.7-5.6-3.7-9S9.5 5.6 12 3z'],
    calendar: ['M4 6h16v14H4z', 'M4 10h16', 'M8 3.5v4', 'M16 3.5v4'],
    wallet: ['M4 7h16v12H4z', 'M4 7l2-3h12l2 3', 'M15.5 13h.01'],
    # The cabinet's menu and tab bar.
    search: ['M10.5 17a6.5 6.5 0 1 0 0-13 6.5 6.5 0 0 0 0 13z', 'M15.5 15.5L20 20'],
    person: ['M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8z', 'M4.5 20c1.2-3.5 4-5 7.5-5s6.3 1.5 7.5 5'],
    inbox: ['M4 13l2.5-8h11l2.5 8v6H4z', 'M4 13h4.5l1 2h5l1-2H20'],
    building: ['M5 20V5h9v15', 'M14 9h5v11', 'M3 20h18', 'M8 8.5h3', 'M8 12h3', 'M8 15.5h3'],
    photo: ['M4 5h16v14H4z', 'M4 16l4.5-4.5 3.5 3.5 2.5-2.5L20 18', 'M15 9.5h.01'],
    list: ['M9 6h11', 'M9 12h11', 'M9 18h11', 'M4.5 6h.01', 'M4.5 12h.01', 'M4.5 18h.01'],
    door: ['M14 4H5v16h9', 'M10 12h10', 'M17 9l3 3-3 3']
  }.freeze

  def line_icon(name, classes: 'h-5 w-5')
    paths = ICONS.fetch(name.to_sym).map { |d| tag.path(d:) }
    tag.svg(safe_join(paths), viewBox: '0 0 24 24', class: classes, fill: 'none', stroke: 'currentColor',
                              'stroke-width': 1.7, 'stroke-linecap': 'round', 'stroke-linejoin': 'round',
                              'aria-hidden': 'true')
  end
end
