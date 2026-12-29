<?php

namespace App\Policies;

use App\Models\Ticket;
use App\Models\User;

class TicketPolicy
{
    // Voir un ticket : l'agent voit tout, l'utilisateur seulement les siens.
    public function view(User $user, Ticket $ticket): bool
    {
        return $user->isAgent() || $ticket->user_id === $user->id;
    }

    // Changer statut / priorité / assignation et supprimer : agents uniquement.
    public function manage(User $user, Ticket $ticket): bool
    {
        return $user->isAgent();
    }
}