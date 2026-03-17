defmodule SlaxWeb.ChatRoomLive.Edit do
  use SlaxWeb, :live_view

  alias Slax.Chat

  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <div class="mx-auto w-96 mt-12">
        <.header>
          {@page_title}
          <:actions>
            <.link
              class="bg-[#556B2F] px-2 py-1 rounded font-normal text-xs text-white hover:text-white"
              navigate={~p"/rooms/#{@room}"}
            >
              Back
            </.link>
          </:actions>
        </.header>

        <.form for={@form} id="room-form" class="mt-10 space-y-8" phx-change="validate-room" phx-submit="save-room">
          <.input field={@form[:name]} type="text" label="Name" phx-debounce />
          <.input field={@form[:topic]} type="text" label="Topic" phx-debounce />
          <div class="mt-2 flex items-center justify-between gap-6">
            <.button phx-disable-with="Saving..." class="bg-[#556B2F] hover:bg-[#556B2F]/80 text-white w-full">Save</.button>
          </div>
        </.form>

      </div>


    </Layouts.app>
    """
  end

  def mount(%{"id" => id}, _session, socket) do
    room = Chat.get_room!(id)

    socket =
      if Chat.joined?(room, socket.assigns.current_scope.user) do
        changeset = Chat.change_room(room)

        socket
        |> assign(page_title: "Edit chat room", room: room)
        |> assign_form(changeset)
      else
        socket
        |> assign(form: to_form(Chat.change_room(room)))
        |> assign(page_title: "Edit chat room", room: room)


        |> put_flash(:error, "Permission denied")
        |> push_navigate(to: ~p"/")
      end

    {:ok, socket}
  end

  defp assign_form(socket, %Ecto.Changeset{} = changeset) do
    assign(socket, :form, to_form(changeset))
  end


 def handle_event("save-room", %{"room" => room_params}, socket) do
   case Chat.update_room(socket.assigns.room, room_params) do
     {:ok, room} ->
       {:noreply,
        socket
        |> put_flash(:info, "Room updated successfully")
        |> push_navigate(to: ~p"/rooms/#{room}")}

     {:error, %Ecto.Changeset{} = changeset} ->
       {:noreply, assign_form(socket, changeset)}
   end
 end

def handle_event("validate-room", %{"room" => room_params}, socket) do
    changeset =
      socket.assigns.room
      |> Chat.change_room(room_params)
      |> Map.put(:action, :validate)

    {:noreply, assign_form(socket, changeset)}
  end



end
