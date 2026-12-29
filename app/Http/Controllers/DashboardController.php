<?php

namespace App\Http\Controllers;

use App\Models\Ticket;
use Illuminate\Http\Request;

class DashboardController extends Controller
{
    public function index(Request $request)
    {
        $user = $request->user();

        // L'agent voit les statistiques globales, l'utilisateur seulement les siennes.
        $base = Ticket::query()->when(! $user->isAgent(), fn ($query) => $query->where('user_id', $user->id));

        return view('dashboard', [
            'total'      => (clone $base)->count(),
            'byStatus'   => (clone $base)->selectRaw('status, count(*) as total')->groupBy('status')->pluck('total', 'status'),
            'byPriority' => (clone $base)->selectRaw('priority, count(*) as total')->groupBy('priority')->pluck('total', 'priority'),
            'latest'     => (clone $base)->with('category')->latest()->take(5)->get(),
        ]);
    }
}