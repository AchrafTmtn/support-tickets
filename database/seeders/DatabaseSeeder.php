<?php

namespace Database\Seeders;

use App\Models\Category;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        foreach (['Réseau', 'Matériel', 'Logiciel', 'Compte & accès'] as $name) {
            Category::firstOrCreate(['name' => $name]);
        }
    }
}