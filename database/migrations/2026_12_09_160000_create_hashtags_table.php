<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('hashtags', function (Blueprint $table) {
            $table->id();
            $table->string('name')->unique();
            $table->string('display_name');
            $table->timestamps();
        });

        Schema::create('food_log_hashtag', function (Blueprint $table) {
            $table->foreignId('food_log_id')
                ->constrained()
                ->cascadeOnDelete();
            $table->foreignId('hashtag_id')
                ->constrained()
                ->cascadeOnDelete();

            $table->primary(['food_log_id', 'hashtag_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('food_log_hashtag');
        Schema::dropIfExists('hashtags');
    }
};
