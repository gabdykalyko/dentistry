class Avo::Resources::Post < Avo::BaseResource
  self.title = :title
  self.icon = "tabler/outline/notebook"

  def fields
    field :id, as: :id
    field :kind, as: :select, enum: ::Post.kinds
    field :status, as: :select, enum: ::Post.statuses,
          help: "Статьи и факты публикуются только после проверки врачом: укажите его ниже."
    field :locale, as: :select, options: { "Русский" => "ru", "Қазақша" => "kk" }
    field :title, as: :text
    field :slug, as: :text, help: "Адрес. Задаётся при создании и потом не меняется."
    field :summary, as: :textarea
    field :body, as: :trix
    field :reviewed_by_dentist, as: :belongs_to
    field :specialization, as: :belongs_to, help: "Для статьи: врачи этой специальности появятся внизу."
    field :service, as: :belongs_to, help: "Или процедура."
    field :published_at, as: :date_time
  end
end
