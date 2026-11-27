<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('food_logs', function (Blueprint $table) {
            $table->id();

            $table->foreignId('user_id')
                ->constrained()
                ->cascadeOnDelete();

            $table->string('food_name');
            $table->string('place_name')->nullable();
            $table->date('consumed_at');
            $table->decimal('rating', 2, 1);
            $table->text('review')->nullable();
            $table->string('photo_path')->nullable();
            $table->enum('visibility', ['public', 'private'])
                ->default('public');

            $table->timestamps();

            $table->index(['visibility', 'created_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('food_logs');
    }
};
