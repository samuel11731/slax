defmodule SlaxWeb.ChatRoomLive do
  use SlaxWeb, :live_view
  alias Slax.Chat.Room
  alias Slax.Chat

  alias Slax.Accounts.User
  alias Slax.Chat.Message
  alias SlaxWeb.OnlineUsers

  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <div class="flex flex-row h-screen">
        <div class="flex flex-col shrink-0 w-64 bg-[#556B2F]">
          <div class="flex justify-between items-center shrink-0 h-16 border-b border-slate-300 px-4">
            <div class="flex flex-col gap-1.5">
              <h1 class="text-lg font-bold text-white">
                Slax
              </h1>
            </div>
          </div>
          <div class="mt-4 overflow-auto flex flex-col gap-2">

          <.toggler on_click={toggle_rooms()} dom_id="rooms-toggler" text="Rooms"/>
            <div class="text-white font-bold" id="rooms-list">
              <.room_link
              :for={{room, unread_count} <- @rooms}
              room={room}
              active={room.id == @room.id}
              unread_count={unread_count}
            />

              <div class="relative">
                <button
                  class="flex items-center peer h-8 text-sm pl-8 pr-3 hover:bg-white/10 cursor-pointer w-full text-white"
                  phx-click={JS.toggle(to: "#sidebar-rooms-menu")}
                >
                  <.icon name="hero-plus" class="h-4 w-4 relative top-px" />
                  <span class="ml-2 leading-none">Add rooms</span>
                </button>

                <div
                  id="sidebar-rooms-menu"
                  class="hidden cursor-default absolute top-8 right-2 bg-white border-slate-200 border py-3 rounded-lg"
                  phx-click-away={JS.hide()}
                >
                  <div class="w-full text-left">
                    <.link
                      class="block select-none cursor-pointer whitespace-nowrap text-gray-800 hover:text-white px-6 py-1 block hover:bg-gray-600"
                      navigate={~p"/rooms"}
                    >
                      Browse rooms
                    </.link>

                    <button
                      class="block select-none cursor-pointer whitespace-nowrap text-gray-800 hover:text-white px-6 py-1 block hover:bg-gray-600"
                      phx-click="create-room"
                    >
                      Create room
                    </button>
                  </div>
                </div>
              </div>
            </div>

            <div class="mt-4">
              <div class="flex items-center h-8 px-3">
                <.toggler on_click={toggle_users()} dom_id="users-toggler" text="Users" />
              </div>
              <div id="users-list">
                <.user
                  :for={user <- @users}
                  user={user}
                  online={OnlineUsers.online?(@online_users, user.id)}
                />
              </div>
            </div>
          </div>
        </div>

        <div class="flex flex-col grow shadow-lg">
          <div :if={!@room} class="flex items-center justify-center grow bg-gray-50">
            <div class="text-center">
              <h2 class="text-2xl font-bold text-gray-700">Welcome to Slax!</h2>
               <p class="mt-2 text-gray-500">Please select a room from the sidebar to start chatting.</p>
              <button phx-click="create-room" class="mt-4 px-4 py-2 bg-blue-600 text-white rounded hover:bg-blue-700">
                 Create a Room
              </button>
            </div>
           </div>

           <div :if={@room} class="flex flex-col grow h-full">
             <div class="flex justify-start items-center shrink-0 h-16 bg-[#556B2F] border-b border-slate-300 px-4 mb-8 ">
              <img class="w-10 h-10 rounded-full bg-black" src="https://api.dicebear.com/7.x/avataaars/svg?seed=Aneka" alt=""  />
            <div class="flex flex-col items-center gap-1.5">
              <h1 class="text-sm ml-2 font-bold leading-none text-white">
                #{@room.name}

                <.link
                  :if={@joined?}
                  class="bg-white/40 px-2 py-1 rounded text-black font-normal ml-4 text-xs text-white hover:text-slate-300"
                  navigate={~p"/rooms/#{@room}/edit"}
                >
                  Edit room
                </.link>


              </h1>
              <div
                class={["text-xs ml-2 leading-none h-3.5", @hide_topic? && "text-white"]}
                phx-click="toggle-topic"
              >
                <%= if @hide_topic? do %>
                  <span class="text-white">[Topic hidden]</span>
                <% else %>
                 <span class="text-white"> {@room.topic}</span>
                <% end %>
              </div>
            </div>
            <ul class="ml-auto relative z-10 flex items-center gap-4 justify-between">
              <li class="text-sm text-white">{username(@current_scope.user)}</li>
              <li>
                <.link href={~p"/users/settings"} class="text-sm font-semibold text-white">Settings</.link>
              </li>
              <li>
                <.link href={~p"/users/log-out"} method="delete" class="text-sm font-semibold text-white">
                  Log out
                </.link>
              </li>
            </ul>
          </div>
          <div
            id="room-messages"
            class="flex flex-col grow overflow-auto"
            phx-update="stream"
            phx-hook="RoomMessages"
          >
           <%= for {dom_id, message} <- @streams.messages do %>
          <%= if message == :unread_marker do %>
            <div id={dom_id} class="w-full flex text-red-500 items-center gap-3 pr-5">
              <div class="h-px grow bg-red-500"></div>
              <div class="text-sm">New</div>
              <div class="h-px grow bg-red-500"></div>
            </div>
          <% else %>
            <.message
              current_user={@current_scope.user}
              dom_id={dom_id}
              joined?={@joined?}
              message={message}
              timezone={@timezone}
            />
          <% end %>
        <% end %>
          </div>

          <div :if={@joined?} class="shrink-0 p-4 bg-white border-t border-slate-300">
            <.form
              id="new-message-form"
              for={@new_message_form}
              phx-change="validate-message"
              phx-submit="submit-message"
              class="flex items-center gap-2 border-2 border-slate-300 rounded-lg p-2"
            >
              <textarea
                class="flex-1 text-sm resize-none border-0 focus:outline-none focus:ring-0"
                id="chat-message-textarea"
                name={@new_message_form[:body].name}
                placeholder={"Message ##{@room.name}"}
                phx-hook="ChatMessageTextarea"
                phx-debounce="300"
                rows="1"
              >{Phoenix.HTML.Form.normalize_value("textarea", @new_message_form[:body].value)}</textarea>

              <button
                type="submit"
                class="shrink-0 flex items-center justify-center h-8 w-8 rounded-full hover:bg-slate-100 text-blue-600"
              >
                <.icon name="hero-paper-airplane" class="h-5 w-5" />
              </button>
            </.form>
          </div>
          <div
            :if={!@joined?}
            class="flex justify-around w-full mb-2 p-2 bg-slate-100 border-slate-300 border rounded-lg"
          >
            <div class="max-w-3-xl text-center">
              <div class="mb-4">
                <h1  class="text-sm font-semibold">name&topic: <br/>
                <span class="text-sm mt-1 text-gray-600">#{@room.name}</span>
                </h1>

                <p :if={@room.topic} class="text-sm mt-1 text-gray-600">{@room.topic}</p>
              </div>
              <div class="flex items-center justify-around">
                <button
                  phx-click="join-room"
                  class="px-4 py-2 bg-green-600 text-white rounded-lg hover:bg-green-700 focus:outline-none focus:ring-2 focus:ring-green-500"
                >
                  Join Room
                </button>
              </div>
              <div class="mt-4">
                <.link
                  navigate={~p"/rooms"}
                  href="#"
                  class="text-sm text-slate-500 underline hover:text-slate-600"
                >
                  Back to All Rooms
                </.link>
              </div>
            </div>
            </div>
          </div>
           </div>
        </div>

    <!-- Create Room Modal -->
      <div
        :if={@show_create_room_modal}
        class="fixed inset-0 bg-black/20 flex items-center justify-center z-50 backdrop-blur-sm"
        phx-click="close-create-room-modal"
      >
        <div
          class="bg-white rounded-lg p-6 max-w-md w-full shadow-2xl"
          phx-click={JS.exec("phx-remove", to: "#")}
        >
          <h2 class="text-xl font-semibold mb-4">Create a new room</h2>

          <.form
            for={@room_form}
            phx-change="validate-room"
            phx-submit="submit-room"
          >
            <div class="space-y-4">
              <div>
                <label for="room_name" class="block text-sm font-medium mb-1">Room name</label>
                <.input
                  field={@room_form[:name]}
                  type="text"
                  placeholder="e.g., general, random, announcements"
                  required
                />
              </div>

              <div>
                <label for="room_topic" class="block text-sm font-medium mb-1">
                  Topic (optional)
                </label>
                <.input
                  field={@room_form[:topic]}
                  type="text"
                  placeholder="What's this room about?"
                />
              </div>

              <div class="flex gap-2 justify-end">
                <button
                  type="button"
                  phx-click="close-create-room-modal"
                  class="px-2 py-1 bg-white hover:bg-gray-300 rounded text-red-600 font-semibold"
                >
                  Cancel
                </button>

                <.button type="submit">
                  Create Room
                </.button>
              </div>
            </div>
          </.form>
        </div>
      </div>
    </Layouts.app>
    """
  end

  attr :dom_id, :string, required: true
  attr :text, :string, required: true
  attr :on_click, JS, required: true

  defp toggler(assigns) do
    ~H"""
    <div class="flex items-center h-8 px-3 text-white">
      <button id={@dom_id} phx-click={@on_click} class="flex items-center grow hover:bg-white/10 rounded px-2 py-1">
        <.icon
          id={@dom_id <> "-chevron-down"}
          name="hero-chevron-down"
          class="h-4 w-4"
        />

        <.icon
          id={@dom_id <> "-chevron-right"}
          name="hero-chevron-right"
          class="h-4 w-4"
          style="display:none;"
        />
        <span class="ml-2 leading-none font-medium text-sm">
          {@text}
        </span>
      </button>
    </div>
    """
  end

  defp toggle_rooms do
    JS.toggle(to: "#rooms-toggler-chevron-down")
    |> JS.toggle(to: "#rooms-toggler-chevron-right")
    |> JS.toggle(to: "#rooms-list")
  end

  defp toggle_users do
    JS.toggle(to: "#users-toggler-chevron-down")
    |> JS.toggle(to: "#users-toggler-chevron-right")
    |> JS.toggle(to: "#users-list")
  end

  attr :dom_id, :string, required: true
  attr :message, Message, required: true
  attr :timezone, :string, required: true
  attr :current_user, Slax.Accounts.User, required: true
  attr :joined?, :boolean, required: true

  defp message(assigns) do
    ~H"""
    <div id={@dom_id} class={"relative flex px-3 py-0.5 group mx-4 mb-2 " <> if(@current_user.id == @message.user_id, do: "flex-row-reverse", else: "")}>
      <button
        :if={@joined? and @current_user.id == @message.user_id}
        class={"absolute top-2 opacity-0 group-hover:opacity-100 transition-opacity text-red-400 hover:text-red-500 cursor-pointer " <> if(@current_user.id == @message.user_id, do: "left-4", else: "right-4")}
        data-confirm="Are you sure?"
        phx-click="delete-message"
        phx-value-id={@message.id}
      >
        <.icon name="hero-trash" class="h-4 w-4" />
      </button>
      <img class="h-8 w-8 rounded-full shrink-0 self-start mt-1" src={~p"/images/image.png"} />
      <div class={"max-w-[80%] " <> if(@current_user.id == @message.user_id, do: "mr-2", else: "ml-2")}>
        <div class={"flex items-baseline gap-2 mb-0.5 " <> if(@current_user.id == @message.user_id, do: "flex-row-reverse", else: "")}>
          <.link class="text-sm font-semibold hover:underline text-black">
            <span>
              <%= if @current_user.id == @message.user_id do %>
                You
              <% else %>
                {username(@message.user)}
              <% end %>
            </span>
          </.link>
          <span :if={@timezone} class="text-xs text-gray-500">
            {format_time(@message.inserted_at, @timezone)}
          </span>
        </div>
        <p class={"text-sm px-3 py-2 rounded-2xl shadow-sm " <> if(@current_user.id == @message.user_id, do: "bg-[#556B2F] text-white rounded-tr-none", else: "bg-white text-black rounded-tl-none")}>
          {@message.body}
        </p>
      </div>
    </div>
    """
  end
   attr :count, :integer, required: true

  defp unread_message_counter(assigns) do
    ~H"""
    <span
      :if={@count > 0}
      class="flex items-center justify-center bg-blue-500 rounded-full font-medium h-5 px-2 ml-auto text-xs text-white"
    >
      {@count}
    </span>
    """
  end


  attr :user, User, required: true
  attr :online, :boolean, default: false

  defp user(assigns) do
    ~H"""
    <.link class="flex items-center h-8 hover:bg-white/10 text-sm pl-8 pr-3 text-white" href="#">
      <div class="flex justify-center w-4">
        <%= if @online do %>
          <span class="w-4 h-4 rounded-full bg-green-400 border border-white"></span>

        <% else %>
          <span class="w-4 h-4 rounded-full border-2 border-gray-400"></span>
        <% end %>
      </div>
      <span class="ml-2 leading-none">{username(@user)}</span>
    </.link>
    """
  end

  defp username(user) do
    user.email |> String.split("@") |> List.first() |> String.capitalize()
  end

  defp format_time(datetime, timezone) do
    user_now = DateTime.now!(timezone)
    user_datetime = DateTime.shift_zone!(datetime, timezone)

    diff_seconds = DateTime.diff(user_now, user_datetime, :second)

    cond do
      diff_seconds < 60 -> "just now"
      diff_seconds < 3600 -> "#{div(diff_seconds, 60)}m ago"
      diff_seconds < 86400 -> "#{div(diff_seconds, 3600)}h ago"
      diff_seconds < 604_800 -> "#{div(diff_seconds, 86400)}d ago"
      diff_seconds < 2_592_000 -> "#{div(diff_seconds, 604_800)}w ago"
      diff_seconds < 31_536_000 -> "#{div(diff_seconds, 2_592_000)}mo ago"
      diff_seconds < 63_072_000 -> "#{div(diff_seconds, 31_536_000)}y ago"
      true -> Calendar.strftime(user_datetime, "%b %d")
    end
  end

  attr :active, :boolean, required: true
  attr :room, Room, required: true
  attr :unread_count, :integer, required: true

  defp room_link(assigns) do
    ~H"""
    <.link
      class={[
        "flex items-center h-8 text-sm pl-8 pr-3 text-white",
        (@active && "bg-white/20 font-bold") || "hover:bg-white/10"
      ]}
      patch={~p"/rooms/#{@room}"}
    >
      <.icon name="hero-hashtag" class="h-2 w-2" />
      <span class={["ml-2 leading-none", @active && "font-bold"]}>
        {@room.name}
      </span>
      <.unread_message_counter count={@unread_count} />

    </.link>
    """
  end

  def mount(_params, _session, socket) do
    rooms = Chat.list_joined_rooms_with_unread_counts(socket.assigns.current_scope.user)
    users = []
    changeset = Chat.change_message(%Message{}, socket.assigns.current_scope)
    timezone = get_connect_params(socket)["timezone"]

    if connected?(socket) do
      OnlineUsers.track(self(), socket.assigns.current_scope.user)
    end

    OnlineUsers.subscribe()

    Enum.each(rooms, fn {chat, _} -> Chat.subscribe_to_room(chat) end)


    socket =
      socket
      |> assign(rooms: rooms, timezone: timezone, users: users)
      |> assign(online_users: OnlineUsers.list())
      |> stream_configure(:messages,
        dom_id: fn
          %Message{id: id} -> "messages-#{id}"
          :unread_marker -> "messages-unread-marker"
        end
      )
      |> assign(show_create_room_modal: false)
      |> assign(room_form: to_form(Chat.change_room(%Room{})))
      |> assign_message_form(changeset)

    {:ok, socket}
  end

  def handle_params(params, _uri, socket) do
    room =
      case Map.fetch(params, "id") do
        {:ok, id} ->
          Chat.get_room!(id)

        :error ->
          case List.first(socket.assigns.rooms) do
            {room, _count} -> room
            nil -> nil
          end
      end

    {room, messages, users} =
      if room do
        last_read_at = Chat.get_last_read_at(room, socket.assigns.current_scope.user)

        IO.inspect(last_read_at, label: "last_read_at")
        messages =
          room
          |> Chat.list_messages_in_room()
          |> maybe_insert_unread_marker(last_read_at)
        users = Chat.list_users_in_room(room)
        Chat.update_last_read_at(room, socket.assigns.current_scope.user)
        {room, messages, users}
      else
        {nil, [], []}
      end

    {:noreply,
     socket
     |> assign(
       hide_topic?: false,
       joined?: room && Chat.joined?(room, socket.assigns.current_scope.user),
       page_title: if(room, do: "#" <> room.name, else: "Home"),
       room: room,
       users: users
     )
     |> stream(:messages, messages, reset: true)
     |> assign_message_form(Chat.change_message(%Message{}, %{}, socket.assigns.current_scope))
     |> push_event("scroll_messages_to_bottom", %{})
     |> update(:rooms, fn rooms ->
       if room do
         room_id = room.id
         Enum.map(rooms, fn
           {%Room{id: ^room_id} = r, _} -> {r, 0}
           other -> other
         end)
       else
          rooms
       end
     end)}
  end

 defp maybe_insert_unread_marker(messages, nil), do: messages

  defp maybe_insert_unread_marker(messages, last_read_at) do
    {read, unread} =
      Enum.split_while(messages, &(DateTime.compare(&1.inserted_at, last_read_at) != :gt))

    if unread == [] do
      read
    else
      read ++ [:unread_marker | unread]
    end
  end



  defp assign_message_form(socket, changeset) do
    assign(socket, :new_message_form, to_form(changeset))
  end


def handle_event("join-room", _, socket) do
    current_user = socket.assigns.current_scope.user
    Chat.join_room(socket.assigns.room, current_user)
    Chat.subscribe_to_room(socket.assigns.room)
     socket =
      assign(socket,
        joined?: true,
        rooms: Chat.list_joined_rooms_with_unread_counts(current_user)
      )
    {:noreply, socket}
  end

  def handle_event("submit-message", %{"message" => message_params}, socket) do
    %{current_scope: current_scope, room: room} = socket.assigns

    socket =
      if Chat.joined?(room, current_scope.user) do
        case Chat.create_message(room, message_params, current_scope) do
          {:ok, _message} ->
            assign_message_form(socket, Chat.change_message(%Message{}, %{}, current_scope))

          {:error, changeset} ->
            assign_message_form(socket, changeset)
        end
      else
        socket
      end

    {:noreply, socket}
  end

  def handle_event("delete-message", %{"id" => id}, socket) do
    if Chat.joined?(socket.assigns.room, socket.assigns.current_scope.user) do
      Chat.delete_message_by_id(id, socket.assigns.current_scope)
    end

    {:noreply, socket}
  end

  def handle_event("create-room", _params, socket) do
    socket =
      socket
      |> assign(show_create_room_modal: true)
      |> assign(room_form: to_form(Chat.change_room(%Room{})))

    {:noreply, socket}
  end

  def handle_event("validate-room", %{"room" => room_params}, socket) do
    changeset =
      %Room{}
      |> Chat.change_room(room_params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, room_form: to_form(changeset))}
  end

  def handle_event("submit-room", %{"room" => room_params}, socket) do
    case Chat.create_room(room_params) do
      {:ok, room} ->
        Chat.join_room(room, socket.assigns.current_scope.user)

        socket =
          socket
          |> assign(show_create_room_modal: false)
          |> push_navigate(to: ~p"/rooms/#{room}")

        {:noreply, socket}

      {:error, changeset} ->
        {:noreply, assign(socket, room_form: to_form(changeset))}
    end
  end

  def handle_event("close-create-room-modal", _params, socket) do
    {:noreply, assign(socket, show_create_room_modal: false)}
  end

  def handle_event("toggle-topic", _params, socket) do
    {:noreply, assign(socket, hide_topic?: !socket.assigns.hide_topic?)}
  end

  def handle_event("validate-message", %{"message" => message_params}, socket) do
    changeset = Chat.change_message(%Message{}, message_params, socket.assigns.current_scope)

    {:noreply, assign_message_form(socket, changeset)}
  end

 def handle_info({:new_message, message}, socket) do
  room = socket.assigns.room

  socket =
    cond do
      message.room_id == room.id ->
        Chat.update_last_read_at(room, socket.assigns.current_scope.user)

        socket
        |> stream_insert(:messages, message)
        |> push_event("scroll_messages_to_bottom", %{})

      message.user_id != socket.assigns.current_scope.user.id ->
        update(socket, :rooms, fn rooms ->
          # credo:disable-for-next-line Credo.Check.Refactor.Nesting
          Enum.map(rooms, fn
            {%Room{id: id} = room, count} when id == message.room_id -> {room, count + 1}
            other -> other
          end)
        end)

      true ->
        socket
    end

   {:noreply, socket}
end

  def handle_info({:message_deleted, message}, socket) do
    {:noreply, stream_delete(socket, :messages, message)}
  end

  def handle_info(%{event: "presence_diff", payload: diff}, socket) do
    online_users = OnlineUsers.update(socket.assigns.online_users, diff)

    {:noreply, assign(socket, online_users: online_users)}
  end
end
