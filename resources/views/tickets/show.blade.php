@extends('layouts.app')

@section('title', 'Ticket #' . $ticket->id)

@section('content')
<div class="row g-4">
    <div class="col-lg-8">
        <div class="card mb-4">
            <div class="card-body">
                <div class="d-flex justify-content-between">
                    <h1 class="h4">#{{ $ticket->id }} — {{ $ticket->title }}</h1>
                    <div>
                        <span class="badge bg-{{ $ticket->priorityColor() }}">{{ $ticket->priorityLabel() }}</span>
                        <span class="badge bg-{{ $ticket->statusColor() }}">{{ $ticket->statusLabel() }}</span>
                    </div>
                </div>
                <p class="text-muted small">
                    Par {{ $ticket->user->name }} le {{ $ticket->created_at->format('d/m/Y H:i') }}
                    · Catégorie : {{ $ticket->category->name }}
                </p>
                <p class="mb-0" style="white-space: pre-line">{{ $ticket->description }}</p>
            </div>
        </div>

        <h2 class="h5">Commentaires ({{ $ticket->comments->count() }})</h2>

        @forelse ($ticket->comments as $comment)
            <div class="card mb-2">
                <div class="card-body py-2">
                    <div class="small text-muted">
                        <strong>{{ $comment->user->name }}</strong>
                        @if ($comment->user->isAgent()) <span class="badge bg-info text-dark">Agent</span> @endif
                        · {{ $comment->created_at->format('d/m/Y H:i') }}
                    </div>
                    <div style="white-space: pre-line">{{ $comment->body }}</div>
                </div>
            </div>
        @empty
            <p class="text-muted">Aucun commentaire.</p>
        @endforelse

        <form method="POST" action="{{ route('comments.store', $ticket) }}" class="mt-3">
            @csrf
            <textarea name="body" rows="3" placeholder="Ajouter un commentaire..."
                      class="form-control @error('body') is-invalid @enderror">{{ old('body') }}</textarea>
            @error('body') <div class="invalid-feedback">{{ $message }}</div> @enderror
            <button class="btn btn-primary mt-2">Commenter</button>
        </form>

        <a href="{{ route('tickets.index') }}" class="d-inline-block mt-3">← Retour à la liste</a>
    </div>

    <div class="col-lg-4">
        <div class="card">
            <div class="card-header">{{ auth()->user()->isAgent() ? 'Gestion du ticket' : 'Informations' }}</div>
            <div class="card-body">
                @can('manage', $ticket)
                    <form method="POST" action="{{ route('tickets.update', $ticket) }}">
                        @csrf
                        @method('PUT')

                        <div class="mb-3">
                            <label class="form-label">Statut</label>
                            <select name="status" class="form-select">
                                @foreach (\App\Models\Ticket::STATUSES as $key => $label)
                                    <option value="{{ $key }}" @selected($ticket->status === $key)>{{ $label }}</option>
                                @endforeach
                            </select>
                        </div>
                        <div class="mb-3">
                            <label class="form-label">Priorité</label>
                            <select name="priority" class="form-select">
                                @foreach (\App\Models\Ticket::PRIORITIES as $key => $label)
                                    <option value="{{ $key }}" @selected($ticket->priority === $key)>{{ $label }}</option>
                                @endforeach
                            </select>
                        </div>
                        <div class="mb-3">
                            <label class="form-label">Assigné à</label>
                            <select name="assigned_to" class="form-select">
                                <option value="">— Non assigné —</option>
                                @foreach ($agents as $agent)
                                    <option value="{{ $agent->id }}" @selected($ticket->assigned_to === $agent->id)>{{ $agent->name }}</option>
                                @endforeach
                            </select>
                        </div>
                        <button class="btn btn-success w-100">Mettre à jour</button>
                    </form>

                    <form method="POST" action="{{ route('tickets.destroy', $ticket) }}" class="mt-2"
                          onsubmit="return confirm('Supprimer ce ticket ?')">
                        @csrf
                        @method('DELETE')
                        <button class="btn btn-outline-danger w-100">Supprimer</button>
                    </form>
                @else
                    <p class="mb-1"><strong>Statut :</strong> {{ $ticket->statusLabel() }}</p>
                    <p class="mb-1"><strong>Priorité :</strong> {{ $ticket->priorityLabel() }}</p>
                    <p class="mb-0"><strong>Pris en charge par :</strong> {{ $ticket->agent->name ?? 'pas encore assigné' }}</p>
                @endcan
            </div>
        </div>
    </div>
</div>
@endsection