<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('advisor_assignments', function (Blueprint $table) {
            $table->id();
            // Provisioned only by the trusted CRM sync/admin process.
            $table->foreignId('user_id')->unique()->constrained()->cascadeOnDelete();
            $table->string('full_name');
            $table->string('title')->nullable();
            $table->string('email')->nullable();
            $table->string('phone', 32)->nullable();
            $table->string('whatsapp', 32)->nullable();
            $table->timestamps();
        });

        Schema::create('advisor_callback_requests', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('advisor_assignment_id')
                ->constrained('advisor_assignments')
                ->cascadeOnDelete();
            $table->date('requested_date');
            $table->string('time_slot', 32);
            $table->string('status', 24)->default('pending');
            $table->timestamps();
            $table->index(['advisor_assignment_id', 'status']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('advisor_callback_requests');
        Schema::dropIfExists('advisor_assignments');
    }
};
