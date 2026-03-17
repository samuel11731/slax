defmodule Slax.Chat.Message do
  use Ecto.Schema
  import Ecto.Changeset

  schema "messages" do
    field :body, :string
    belongs_to :room, Slax.Chat.Room
    belongs_to :user, Slax.Accounts.User

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(message, attrs, user_scope) do
    message
    |> cast(attrs, [:body])
    |> validate_required([:body])
    |> put_change(:user_id, user_scope.user.id)
    |> validate_length(:body, min: 1, max: 10_000)
  |> put_change(:user_id, user_scope.user.id)


end
end
