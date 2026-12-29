@extends('layouts.app')

@section('title', 'Tickets')

@section('content')
<div class="d-flex justify-content-between align-items-center mb-3">
    <h1 class="h3 mb-0">Tickets</h1>
    <a href="{{ route('tickets.create') }}" class="btn btn-primary">+ Nouveau ticket</a>
</div>

<form method="GET" class="row g-2 mb-3">
    <div class="col-md-5">
        <input type="text" name="q" value="{{ request('q') }}" class="form-control" placeholder="Rechercher par titre">
    </div>
    <div class="col-md-3">
        <select name="status" class="form-select">
            <option value="">Tous les statuts</option>
            @foreach (\App\Models\Ticket::STATUSES as $key => $label)
                <option value="{{ $key }}" @selected(request('status') === $key)>{{ $label }}</option>
            @endforeach
        </select>
    </div>
    <div class="col-md-2">
        <select name="priority" class="form-select">
            <option value="">Toutes priorités</option>
            @foreach (\App\Models\Ticket::PRIORITIES as $key => $label)
                <option value="{{ $key }}" @selected(request('priority') === $key)>{{ $label }}</option>
            @endforeach
        </select>
    </div>
    <div class="col-md-2 d-grid">
        <button class="btn btn-outline-secondary">Filtrer</button>
    </div>
</form>

<table class="table table-striped bg-white align-middle">
    <thead>
        <tr>
            <th>#</th><th>Titre</th><th>Catégorie</th><th>Priorité</th><th>Statut</th>
            @if (auth()->user()->isAgent()) <th>Auteur</th><th>Assigné à</th> @endif
            <th>Créé le</th>
        </tr>
    </thead>
    <tbody>
    @forelse ($tickets as $ticket)
        <tr>
            <td>{{ $ticket->id }}</td>
            <td><a href="{{ route('tickets.show', $ticket) }}">{{ $ticket->title }}</a></td>
            <td>{{ $ticket->category->name }}</td>
            <td><span class="badge bg-{{ $ticket->priorityColor() }}">{{ $ticket->priorityLabel() }}</span></td>
            <td><span class="badge bg-{{ $ticket->statusColor() }}">{{ $ticket->statusLabel() }}</span></td>
            @if (auth()->user()->isAgent())
                <td>{{ $ticket->user->name }}</td>
                <td>{{ $ticket->agent->name ?? '—' }}</td>
            @endif
            <td>{{ $ticket->created_at->format('d/m/Y') }}</td>
        </tr>
    @empty
        <tr><td colspan="8" class="text-center text-muted">Aucun ticket trouvé.</td></tr>
    @endforelse
    </tbody>
</table>

{{ $tickets->links('pagination::bootstrap-5') }}
@endsection