@extends('layouts.app')

@section('title', 'Tableau de bord')

@section('content')
<h1 class="h3 mb-3">
    Tableau de bord
    <small class="text-muted fs-6">{{ auth()->user()->isAgent() ? '(tous les tickets)' : '(mes tickets)' }}</small>
</h1>

<div class="row g-3 mb-4">
    <div class="col-6 col-md-3">
        <div class="card text-center"><div class="card-body">
            <div class="fs-2 fw-bold">{{ $total }}</div>
            <div class="text-muted">Total</div>
        </div></div>
    </div>
    @foreach (\App\Models\Ticket::STATUSES as $key => $label)
        <div class="col-6 col-md-3">
            <div class="card text-center"><div class="card-body">
                <div class="fs-2 fw-bold">{{ $byStatus->get($key, 0) }}</div>
                <div class="text-muted">{{ $label }}</div>
            </div></div>
        </div>
    @endforeach
</div>

<div class="row g-3">
    <div class="col-md-4">
        <div class="card">
            <div class="card-header">Par priorité</div>
            <ul class="list-group list-group-flush">
                @foreach (\App\Models\Ticket::PRIORITIES as $key => $label)
                    <li class="list-group-item d-flex justify-content-between">
                        {{ $label }} <span class="badge bg-secondary">{{ $byPriority->get($key, 0) }}</span>
                    </li>
                @endforeach
            </ul>
        </div>
    </div>
    <div class="col-md-8">
        <div class="card">
            <div class="card-header">Derniers tickets</div>
            <ul class="list-group list-group-flush">
                @forelse ($latest as $ticket)
                    <li class="list-group-item d-flex justify-content-between align-items-center">
                        <a href="{{ route('tickets.show', $ticket) }}">#{{ $ticket->id }} — {{ $ticket->title }}</a>
                        <span class="badge bg-{{ $ticket->statusColor() }}">{{ $ticket->statusLabel() }}</span>
                    </li>
                @empty
                    <li class="list-group-item text-muted">Aucun ticket pour le moment.</li>
                @endforelse
            </ul>
        </div>
    </div>
</div>
@endsection