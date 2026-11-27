
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Str;

return new class extends Migration
{
    public function up(): void
    {
        // 1. Add username and backfill existing users.
        if (!Schema::hasColumn('users', 'username')) {
            Schema::table('users', function (Blueprint $table) {
                $table->string('username', 30)->nullable()->after('name');
            });

            DB::table('users')
                ->whereNull('username')
                ->orderBy('id')
                ->each(function ($user) {
                    $base = Str::of($user->name)
                        ->lower()
                        ->ascii()
                        ->replaceMatches('/[^a-z0-9]+/', '_')
                        ->trim('_')
                        ->substr(0, 18)
                        ->value();

                    $username = ($base !== '' ? $base : 'user')
                        . '_' . $user->id;

                    DB::table('users')
                        ->where('id', $user->id)
                        ->update(['username' => $username]);
                });

            Schema::table('users', function (Blueprint $table) {
                $table->string('username', 30)->nullable(false)->change();
                $table->unique('username');
            });
        }

        // 2. Rename consumed_at to eaten_at.
        if (
            Schema::hasColumn('food_logs', 'consumed_at') &&
            !Schema::hasColumn('food_logs', 'eaten_at')
        ) {
            Schema::table('food_logs', function (Blueprint $table) {
                $table->renameColumn('consumed_at', 'eaten_at');
            });
        }

        // 3. Rename following_id to followed_id.
        if (
            Schema::hasColumn('follows', 'following_id') &&
            !Schema::hasColumn('follows', 'followed_id')
        ) {
            // Drop foreign keys FIRST.
            Schema::table('follows', function (Blueprint $table) {
                $table->dropForeign(['follower_id']);
                $table->dropForeign(['following_id']);
            });

            // Now the dependent indexes can safely be removed.
            Schema::table('follows', function (Blueprint $table) {
                $table->dropUnique(
                    'follows_follower_id_following_id_unique'
                );

                $table->dropIndex(
                    'follows_following_id_index'
                );
            });

            // Rename the column.
            Schema::table('follows', function (Blueprint $table) {
                $table->renameColumn('following_id', 'followed_id');
            });

            // Recreate indexes and foreign keys.
            Schema::table('follows', function (Blueprint $table) {
                $table->unique(['follower_id', 'followed_id']);
                $table->index('followed_id');

                $table->foreign('follower_id')
                    ->references('id')
                    ->on('users')
                    ->cascadeOnDelete();

                $table->foreign('followed_id')
                    ->references('id')
                    ->on('users')
                    ->cascadeOnDelete();
            });
        }
    }

    public function down(): void
    {
        if (Schema::hasColumn('follows', 'followed_id')) {
            Schema::table('follows', function (Blueprint $table) {
                $table->dropForeign(['follower_id']);
                $table->dropForeign(['followed_id']);
            });

            Schema::table('follows', function (Blueprint $table) {
                $table->dropUnique(
                    'follows_follower_id_followed_id_unique'
                );

                $table->dropIndex('follows_followed_id_index');
            });

            Schema::table('follows', function (Blueprint $table) {
                $table->renameColumn('followed_id', 'following_id');
            });

            Schema::table('follows', function (Blueprint $table) {
                $table->unique(['follower_id', 'following_id']);
                $table->index('following_id');

                $table->foreign('follower_id')
                    ->references('id')
                    ->on('users')
                    ->cascadeOnDelete();

                $table->foreign('following_id')
                    ->references('id')
                    ->on('users')
                    ->cascadeOnDelete();
            });
        }

        if (Schema::hasColumn('food_logs', 'eaten_at')) {
            Schema::table('food_logs', function (Blueprint $table) {
                $table->renameColumn('eaten_at', 'consumed_at');
            });
        }

        if (Schema::hasColumn('users', 'username')) {
            Schema::table('users', function (Blueprint $table) {
                $table->dropUnique(['username']);
                $table->dropColumn('username');
            });
        }
    }
};
