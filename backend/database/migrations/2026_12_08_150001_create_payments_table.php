<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('payments', function (Blueprint $table) {
            $table->id();
            $table->foreignId('payment_customer_link_id')->constrained()->cascadeOnDelete();
            $table->string('crm_payment_reference')->nullable();
            $table->string('contract_reference', 100);
            $table->string('contract_label', 180);
            $table->string('payment_type', 24); // classic | installment
            $table->unsignedSmallInteger('installment_number')->nullable();
            $table->unsignedSmallInteger('installment_count')->nullable();
            $table->decimal('amount', 14, 2);
            $table->char('currency', 3)->default('EUR');
            $table->string('status', 24); // paid | pending | failed | overdue | refunded
            $table->timestamp('due_at')->nullable();
            $table->timestamp('paid_at')->nullable();
            // Private-disk relative path only; the API never returns a public storage URL.
            $table->string('receipt_path', 500)->nullable();
            $table->string('stripe_payment_intent_id')->nullable()->index();
            $table->boolean('is_demo')->default(false);
            $table->json('metadata')->nullable();
            $table->timestamps();

            $table->unique(['payment_customer_link_id', 'crm_payment_reference']);
            $table->index(['payment_customer_link_id', 'status', 'due_at']);
            $table->index(['payment_customer_link_id', 'contract_reference']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('payments');
    }
};
