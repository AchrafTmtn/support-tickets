<?php

namespace App\Http\Controllers;

use App\Models\Category;
use App\Models\Ticket;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;
use Illuminate\Validation\Rule;

class TicketController extends Controller
{
    public function index(Request $request)
    {
        $user = $request->user();

        $tickets = Ticket::with(['user', 'category', 'agent'])
            ->when(! $user->isAgent(), fn ($query) => $query->where('user_id', $user->id))
            ->when($request->status, fn ($query, $status) => $query->where('status', $status))
            ->when($request->priority, fn ($query, $priority) => $query->where('priority', $priority))
            ->when($request->q, fn ($query, $search) => $query->where('title', 'like', "%{$search}%"))
            ->latest()
            ->paginate(8)
            ->withQueryString();

        return view('tickets.index', compact('tickets'));
    }

    public function create()
    {
        return view('tickets.create', [
            'categories' => Category::orderBy('name')->get(),
        ]);
    }

    public function store(Request $request)
    {
        $data = $request->validate([
            'title'       => 'required|string|max:255',
            'description' => 'required|string',
            'category_id' => 'required|exists:categories,id',
            'priority'    => ['required', Rule::in(array_keys(Ticket::PRIORITIES))],
        ]);

        $ticket = $request->user()->tickets()->create($data);

        return redirect()->route('tickets.show', $ticket)->with('success', 'Ticket créé avec succès.');
    }

    public function show(Ticket $ticket)
    {
        Gate::authorize('view', $ticket);

        $ticket->load(['user', 'category', 'agent', 'comments.user']);

        return view('tickets.show', [
            'ticket' => $ticket,
            'agents' => User::where('role', 'agent')->orderBy('name')->get(),
        ]);
    }

    public function update(Request $request, Ticket $ticket)
    {
        Gate::authorize('manage', $ticket);

        $data = $request->validate([
            'status'      => ['required', Rule::in(array_keys(Ticket::STATUSES))],
            'priority'    => ['required', Rule::in(array_keys(Ticket::PRIORITIES))],
            'assigned_to' => ['nullable', Rule::exists('users', 'id')->where('role', 'agent')],
        ]);

        $ticket->update($data);

        return back()->with('success', 'Ticket mis à jour.');
    }

    public function destroy(Ticket $ticket)
    {
        Gate::authorize('manage', $ticket);

        $ticket->delete();

        return redirect()->route('tickets.index')->with('success', 'Ticket supprimé.');
    }
}