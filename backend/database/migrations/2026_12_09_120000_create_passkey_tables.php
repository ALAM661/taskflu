<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('passkey_credentials', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->char('credential_hash', 64)->unique();
            $table->text('credential_data');
            $table->string('name', 80)->default('Passkey');
            $table->timestamp('last_used_at')->nullable();
            $table->timestamps();
            $table->index(['user_id', 'created_at']);
        });

        Schema::create('passkey_ceremonies', function (Blueprint $table) {
            $table->string('id', 64)->primary();
            $table->string('purpose', 24);
            $table->foreignId('user_id')->nullable()->constrained()->cascadeOnDelete();
            $table->longText('options_json');
            $table->timestamp('expires_at')->index();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('passkey_ceremonies');
        Schema::dropIfExists('passkey_credentials');
    }
};
