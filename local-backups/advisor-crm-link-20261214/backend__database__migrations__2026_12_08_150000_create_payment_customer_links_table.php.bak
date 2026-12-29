<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('payment_customer_links', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->unique()->constrained()->cascadeOnDelete();
            // CRM identity is provisioned by a trusted sync/admin process, never by email lookup.
            $table->string('crm_customer_reference')->unique();
            $table->string('source', 24)->default('crm');
            $table->string('stripe_connected_account_id')->nullable()->index();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('payment_customer_links');
    }
};
