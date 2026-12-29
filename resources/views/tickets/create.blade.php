@extends('layouts.app')

@section('title', 'Nouveau ticket')

@section('content')
<h1 class="h3 mb-3">Nouveau ticket</h1>

<form method="POST" action="{{ route('tickets.store') }}" class="card card-body">
    @csrf

    <div class="mb-3">
        <label class="form-label">Titre</label>
        <input type="text" name="title" value="{{ old('title') }}"
               class="form-control @error('title') is-invalid @enderror">
        @error('title') <div class="invalid-feedback">{{ $message }}</div> @enderror
    </div>

    <div class="row">
        <div class="col-md-6 mb-3">
            <label class="form-label">Catégorie</label>
            <select name="category_id" class="form-select @error('category_id') is-invalid @enderror">
                <option value="">-- Choisir --</option>
                @foreach ($categories as $category)
                    <option value="{{ $category->id }}" @selected(old('category_id') == $category->id)>{{ $category->name }}</option>
                @endforeach
            </select>
            @error('category_id') <div class="invalid-feedback">{{ $message }}</div> @enderror
        </div>
        <div class="col-md-6 mb-3">
            <label class="form-label">Priorité</label>
            <select name="priority" class="form-select @error('priority') is-invalid @enderror">
                @foreach (\App\Models\Ticket::PRIORITIES as $key => $label)
                    <option value="{{ $key }}" @selected(old('priority', 'medium') === $key)>{{ $label }}</option>
                @endforeach
            </select>
            @error('priority') <div class="invalid-feedback">{{ $message }}</div> @enderror
        </div>
    </div>

    <div class="mb-3">
        <label class="form-label">Description</label>
        <textarea name="description" rows="5"
                  class="form-control @error('description') is-invalid @enderror">{{ old('description') }}</textarea>
        @error('description') <div class="invalid-feedback">{{ $message }}</div> @enderror
    </div>

    <div>
        <button class="btn btn-primary">Créer le ticket</button>
        <a href="{{ route('tickets.index') }}" class="btn btn-secondary">Annuler</a>
    </div>
</form>
@endsection