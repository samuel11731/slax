defmodule Slax.Chat do
  alias Slax.Chat.Message
  alias Slax.Chat.Room
  alias Slax.Repo
  alias Slax.Accounts.Scope
  alias Slax.Accounts.User
  alias Slax.Chat.RoomMembership

  import Ecto.Changeset
import Ecto.Query




  def list_rooms do
    Repo.all(from Room, order_by: [asc: :name])
  end

def list_joined_rooms(%User{} = user) do
    user
    |> Repo.preload(:rooms)
    |> Map.fetch!(:rooms)
    |> Enum.sort_by(& &1.name)
  end

def list_joined_rooms_with_unread_counts(%User{} = user) do
    from(room in Room,
      join: membership in assoc(room, :memberships),
      where: membership.user_id == ^user.id,
      left_join: message in assoc(room, :messages),
      on: message.inserted_at > membership.last_read_at,
      group_by: room.id,
      select: {room, count(message.id)},
      order_by: [asc: room.name]
    )
    |> Repo.all()
  end



  def joined?(%Room{} = room, %User{} = user) do
    Repo.exists?(
      from rm in RoomMembership, where: rm.room_id == ^room.id and rm.user_id == ^user.id
    )
  end




  def get_room!(id) do
    Repo.get!(Room, id)
  end

def create_room(attrs) do
    %Room{}
    |> Room.changeset(attrs)
    |> Repo.insert()
  end
 def update_room(%Room{} = room, attrs) do
    room
    |> Room.changeset(attrs)
    |> Repo.update()
  end

     def join_room(room, user) do

     Repo.insert!(%RoomMembership{room: room, user: user})
     end


def toggle_room_membership(room, user) do
    case get_membership(room, user) do
      %RoomMembership{} = membership ->
        Repo.delete(membership)
        {room, false}

      nil ->
        join_room(room, user)
        {room, true}
    end
  end

 defp get_membership(room, user) do
    Repo.get_by(RoomMembership, room_id: room.id, user_id: user.id)
  end

def update_last_read_at(room, user) do
    case get_membership(room, user) do
      %RoomMembership{} = membership ->
        timestamp =
          from(m in Message, where: m.room_id == ^room.id, select: max(m.inserted_at))
          |> Repo.one()

        membership
        |> change(%{last_read_at: timestamp})
        |> Repo.update()

      nil ->
        nil
    end
  end

  def get_last_read_at(%Room{} = room, user) do
    IO.inspect("get_last_read_at")
    case get_membership(room, user) do
      %RoomMembership{} = membership ->
        membership.last_read_at

      nil ->
        nil
    end
  end

  def change_message(message, attrs \\ %{}, scope) do
    Message.changeset(message, attrs, scope)
  end


  @pubsub Slax.PubSub

defp topic(room_id) do
  "room:#{room_id}"
end



def subscribe_to_room(room) do
  Phoenix.PubSub.subscribe(@pubsub, topic(room.id))
end

def unsubscribe_from_room(room) do
  Phoenix.PubSub.unsubscribe(@pubsub, topic(room.id))
end

  def create_message(room, attrs, scope) do
    with {:ok, message} <-
           %Message{room: room}
           |> Message.changeset(attrs, scope)
           |> Repo.insert() do
      message = Repo.preload(message, :user)
      Phoenix.PubSub.broadcast!(@pubsub, topic(room.id), {:new_message, message})
      {:ok, message}
    end
  end


def delete_message_by_id(id, %Scope{user: user}) do
 message = Repo.get_by!(Message, id: id, user_id: user.id)
 Repo.delete(message)
 Phoenix.PubSub.broadcast!(@pubsub, topic(message.room_id), {:message_deleted, message})
end

  def change_room(room, attrs \\ %{}) do
    Room.changeset(room, attrs)
  end
  def delete_room(room) do
    Repo.delete(room)
  end

  def list_messages_in_room(%Room{id: room_id}) do
    Message
    |> where([m], m.room_id == ^room_id)
    |> order_by([m], asc: :inserted_at, asc: :id)

    |> Repo.all()
    |> Repo.preload(:user)
  end

  def list_users_in_room(%Room{id: room_id}) do
    User
    |> join(:inner, [u], rm in RoomMembership, on: rm.user_id == u.id)
    |> where([u, rm], rm.room_id == ^room_id)
    |> order_by([u], asc: u.email)
    |> Repo.all()
  end
end
